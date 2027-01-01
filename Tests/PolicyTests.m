#import "DisplayTarget.h"
#import "Adaptive.h"
#include <math.h>
#include <stdio.h>

// Exercise policy using synthetic display snapshots, pointer positions and
// timestamps. No application, window, input source or GPU service is opened.
static unsigned checks, failures;

// Keep checks active in release builds. Variadic arguments allow Objective-C
// array and dictionary literals in expressions.
#define CHECK(...)                                                                                     \
    do {                                                                                               \
        ++checks;                                                                                      \
        if (!(__VA_ARGS__)) {                                                                          \
            ++failures;                                                                                \
            fprintf(stderr, "%s:%d: %s failed: %s\n", __FILE__, __LINE__, __func__, #__VA_ARGS__);     \
        }                                                                                              \
    } while (0)

static OutputInfo display(CGDirectDisplayID identifier, CGFloat x, CGFloat y, size_t width,
                          size_t height) {
    return (OutputInfo){
        .identifier = identifier,
        .frame = NSMakeRect(x, y, width, height),
        .panel = PanelQHD,
        .active = YES,
        .scale = 2,
        .width = width,
        .height = height,
        .pixelWidth = width * 2,
        .pixelHeight = height * 2,
    };
}

static void testPhysicalDimensions(void) {
    NSString *width = @"NativeFormatHorizontalPixels";
    NSString *height = @"NativeFormatVerticalPixels";
    CHECK(classifyPanel(@{width : @2560, height : @1440}) == PanelQHD);
    CHECK(classifyPanel(nil) == PanelUnknown);
    CHECK(classifyPanel((id)NSNull.null) == PanelUnknown);
    CHECK(classifyPanel(@{}) == PanelUnknown);
    CHECK(classifyPanel(@{width : @2560}) == PanelUnknown);
    CHECK(classifyPanel(@{height : @1440}) == PanelUnknown);
    CHECK(classifyPanel(@{width : @"2560", height : @1440}) == PanelUnknown);
    CHECK(classifyPanel(@{width : @2560, height : NSNull.null}) == PanelUnknown);
    CHECK(classifyPanel(@{width : @0, height : @1440}) == PanelUnknown);
    CHECK(classifyPanel(@{width : @2560, height : @(-1)}) == PanelUnknown);
    CHECK(classifyPanel(@{width : @3840, height : @2160}) == PanelOther);
    CHECK(classifyPanel(@{width : @3440, height : @1440}) == PanelOther);
    CHECK(classifyPanel(@{width : @2560, height : @1600}) == PanelOther);
    CHECK(classifyPanel(@{width : @1440, height : @2560}) == PanelOther);
}

static void testEligibility(void) {
    // The two endpoints use native 2x drawing or native point dimensions.
    CHECK(!eligible(display(1, 0, 0, 1280, 720)));
    CHECK(eligible(display(1, 0, 0, 1296, 729)));
    CHECK(eligible(display(1, 0, 0, 2048, 1152)));
    CHECK(eligible(display(1, 0, 0, 2544, 1431)));
    CHECK(!eligible(display(1, 0, 0, 2560, 1440)));
    CHECK(!eligible(display(1, 0, 0, 2880, 1620)));
    CHECK(!eligible(display(1, 0, 0, 1920, 1200)));
    CHECK(!eligible(display(1, 0, 0, 0, 0)));

    const OutputInfo valid = display(1, -1920, -180, 1920, 1080);
    CHECK(eligible(valid));
    OutputInfo invalid = valid;
    invalid.identifier = 0;
    CHECK(!eligible(invalid));
    invalid = valid;
    invalid.panel = PanelUnknown;
    CHECK(!eligible(invalid));
    invalid.panel = PanelOffline;
    CHECK(!eligible(invalid));
    invalid.panel = PanelBuiltIn;
    CHECK(!eligible(invalid));
    invalid.panel = PanelOther;
    CHECK(!eligible(invalid));
    invalid = valid;
    invalid.active = NO;
    CHECK(!eligible(invalid));
    invalid = valid;
    invalid.asleep = YES;
    CHECK(!eligible(invalid));
    invalid = valid;
    invalid.mirrored = YES;
    CHECK(!eligible(invalid));
    invalid = valid;
    invalid.rotation = 180;
    CHECK(!eligible(invalid));
    invalid = valid;
    invalid.scale = 1;
    CHECK(!eligible(invalid));
    invalid = valid;
    invalid.pixelWidth--;
    CHECK(!eligible(invalid));
    invalid = valid;
    invalid.pixelHeight--;
    CHECK(!eligible(invalid));
    invalid = valid;
    invalid.frame.size.width++;
    CHECK(!eligible(invalid));
    invalid = valid;
    invalid.frame.size.height--;
    CHECK(!eligible(invalid));
}

static void testModeReasons(void) {
    CHECK(modeIssue(display(1, 0, 0, 1280, 720)) == ModeSize);
    CHECK(modeIssue(display(1, 0, 0, 1296, 729)) == ModeOK);
    CHECK(modeIssue(display(1, 0, 0, 2544, 1431)) == ModeOK);
    CHECK(modeIssue(display(1, 0, 0, 2560, 1440)) == ModeSize);
    CHECK(modeIssue(display(1, 0, 0, 1920, 720)) == ModeSize);
    CHECK(modeIssue(display(1, 0, 0, 1920, 1440)) == ModeSize);
    CHECK(modeIssue(display(1, 0, 0, 1920, 1079)) == ModeAspect);
    CHECK(modeIssue(display(1, 0, 0, 0, 0)) == ModeUnavailable);

    // A sleeping or mirrored display may also report missing dimensions.
    // Address the first blocking condition before suggesting a mode change.
    OutputInfo s = display(1, 0, 0, 1920, 1080);
    s.asleep = YES;
    s.mirrored = YES;
    s.rotation = 90;
    s.pixelHeight = 0;
    s.scale = 1;
    CHECK(modeIssue(s) == ModeInactive);
    s.asleep = NO;
    CHECK(modeIssue(s) == ModeMirrored);
    s.mirrored = NO;
    CHECK(modeIssue(s) == ModeRotated);
    s.rotation = 0;
    CHECK(modeIssue(s) == ModeUnavailable);
    s.pixelHeight = 2160;
    CHECK(modeIssue(s) == ModeNot2x);
    s.scale = 2;
    s.pixelWidth--;
    CHECK(modeIssue(s) == ModeNot2x);
    s.pixelWidth++;
    s.frame.size.width++;
    CHECK(modeIssue(s) == ModeFrame);
}

static void testMixedDisplays(void) {
    // Both panels draw at 3840 x 2160. Only the physical QHD panel qualifies.
    OutputInfo main = display(1, 0, 0, 1920, 1080);
    main.panel = PanelOther;
    OutputInfo side = display(2, -1920, -200, 1920, 1080);
    OutputInfo pair[] = {main, side};
    CHECK(chooseTarget(NULL, @[], nil) == NSNotFound);
    CHECK(chooseTarget(&main, @[ @"" ], nil) == NSNotFound);
    CHECK(chooseTarget(pair, @[ @"", @"side" ], nil) == 1);
    CHECK(chooseTarget(pair, @[ @"", @"side" ], @"side") == 1);
    CHECK(chooseTarget(pair, @[ @"", @"side" ], @"missing") == NSNotFound);
    OutputInfo reversed[] = {side, main};
    CHECK(chooseTarget(reversed, @[ @"side", @"" ], @"side") == 0);

    // Touching edges are fine. Even a one-point overlap is unsafe.
    pair[1].frame.origin.x++;
    CHECK(chooseTarget(pair, @[ @"", @"side" ], @"side") == NSNotFound);
    pair[1].frame = main.frame;
    CHECK(chooseTarget(pair, @[ @"", @"side" ], nil) == NSNotFound);
    pair[1].frame.origin.y = -1080;
    CHECK(chooseTarget(pair, @[ @"", @"side" ], nil) == 1);
    pair[1].mirrored = YES;
    CHECK(chooseTarget(pair, @[ @"", @"side" ], @"side") == NSNotFound);
}

static void testDisplayPreferences(void) {
    OutputInfo pair[] = {display(1, 0, 0, 1920, 1080), display(2, 1920, 0, 2240, 1260)};
    NSArray *keys = @[ @"left", @"right" ];
    CHECK(chooseTarget(pair, keys, nil) == NSNotFound);
    CHECK(chooseTarget(pair, keys, @"") == NSNotFound);
    CHECK(chooseTarget(pair, keys, @"left") == 0);
    CHECK(chooseTarget(pair, keys, @"right") == 1);
    CHECK(chooseTarget(pair, keys, @"missing") == NSNotFound);
    CHECK(chooseTarget(pair, @[ @"same", @"same" ], @"same") == NSNotFound);
    CHECK(chooseTarget(pair, @[ @"", @"" ], nil) == NSNotFound);
    CHECK(chooseTarget(pair, @[ @"", @"right" ], @"right") == 1);

    // A lone unkeyed QHD can be selected automatically. A saved key must
    // still match, even when only one physical panel remains.
    CHECK(chooseTarget(&pair[0], @[ @"" ], nil) == 0);
    CHECK(chooseTarget(&pair[0], @[ @"" ], @"left") == NSNotFound);
    CHECK(chooseTarget(&pair[0], @[ @"left" ], @"right") == NSNotFound);
    pair[1].active = NO;
    CHECK(chooseTarget(pair, keys, @"right") == NSNotFound);
    CHECK(chooseTarget(pair, keys, nil) == NSNotFound);
    CHECK(chooseTarget(pair, keys, @"left") == 0);
    CHECK(chooseTarget(pair, @[ @"same", @"same" ], @"same") == NSNotFound);
}

static void testPlacementAndMotion(void) {
    NSRect left = NSMakeRect(-1920, -1080, 1920, 1080);
    NSRect right = NSOffsetRect(left, 1920, 0);
    CHECK(onTarget(2, left, 2, 2, left));
    CHECK(!onTarget(0, left, 2, 0, left));
    CHECK(!onTarget(1, left, 2, 2, left));
    CHECK(!onTarget(2, left, 1, 2, left));
    CHECK(!onTarget(2, right, 2, 2, left));
    CHECK(!onTarget(2, NSInsetRect(left, 1, 1), 2, 2, left));
    CHECK(targetMotion(left, NSMakePoint(-100, -100)));
    CHECK(!targetMotion(left, NSMakePoint(100, -100)));
    CHECK(!targetMotion(left, NSMakePoint(-100, 100)));
    CHECK(!targetMotion(left, NSMakePoint(-100, -1100)));
    NSPoint seam = NSMakePoint(0, -100);
    CHECK(!targetMotion(left, seam));
    CHECK(targetMotion(right, seam));
}

static void testMotionDelay(void) {
    ActivityGate g = {0};
    CHECK(allowEffect(&g, 0, NO));
    CHECK(!allowEffect(&g, 1, YES));
    CHECK(!allowEffect(&g, 1.47, NO));
    CHECK(!allowEffect(&g, 1.47, YES));
    CHECK(!allowEffect(&g, 1.49, NO));
    CHECK(fabs(g.resumeAt - 1.95) < 1e-9);
    CHECK(allowEffect(&g, g.resumeAt, NO));
}

static void testPressureThresholds(void) {
    ActivityGate g = {0};
    observePressure(&g, 1, .225, .20);
    CHECK(allowEffect(&g, 1, NO));
    observePressure(&g, 1.25, .224, .799);
    observePressure(&g, 1.50, .01, .80);
    CHECK(allowEffect(&g, 1.50, NO));
    observePressure(&g, 1.75, .225, .01);
    CHECK(!allowEffect(&g, 1.75, NO));
    CHECK(fabs(g.busyUntil - 2.45) < 1e-9);

    // Recovery requires three consecutive samples below both lower bounds.
    observePressure(&g, 2, .01, .2);
    observePressure(&g, 2.25, .095, .2);
    observePressure(&g, 2.5, .01, .2);
    CHECK(!allowEffect(&g, 2.5, NO));
    observePressure(&g, 2.75, .01, .65);
    observePressure(&g, 3, .094, .649);
    observePressure(&g, 3.25, .094, .649);
    CHECK(!allowEffect(&g, 3.25, NO));
    CHECK(!allowEffect(&g, 3.25, YES));
    observePressure(&g, 3.5, .094, .649);
    CHECK(!g.pressure);
    CHECK(!allowEffect(&g, 3.5, NO));
    CHECK(allowEffect(&g, 3.75, NO));
}

static void testMissingCounters(void) {
    ActivityGate g = {0};
    observePressure(&g, 1, -1, -1);
    CHECK(allowEffect(&g, 1, NO));
    observePressure(&g, 1.25, -1, .9);
    observePressure(&g, 1.5, -1, .9);
    CHECK(!allowEffect(&g, 1.5, NO));
    observePressure(&g, 1.75, -1, .1);
    observePressure(&g, 2, -1, .1);
    observePressure(&g, 2.25, -1, .1);
    CHECK(allowEffect(&g, 2.25, NO));

    observePressure(&g, 5, .3, -1);
    observePressure(&g, 5.25, .3, -1);
    CHECK(!allowEffect(&g, 5.25, NO));
    observePressure(&g, 7.25, -1, -1);
    CHECK(!allowEffect(&g, 7.25, NO));
    observePressure(&g, 7.26, -1, -1);
    CHECK(allowEffect(&g, 7.26, NO));
    observePressure(&g, 8, .3, -1);
    observePressure(&g, 11, -1, -1);
    observePressure(&g, 11.25, .3, -1);
    CHECK(allowEffect(&g, 11.25, NO));
}

static void testInterruptedSamples(void) {
    ActivityGate g = {0};
    // Loss of both counters breaks a busy streak without disabling monitoring.
    observePressure(&g, 1, .3, .9);
    observePressure(&g, 1.25, -1, -1);
    observePressure(&g, 1.5, .3, .9);
    CHECK(allowEffect(&g, 1.5, NO));
    observePressure(&g, 1.75, .3, .9);
    CHECK(!allowEffect(&g, 1.75, NO));

    // A short gap cannot count toward recovery, even after cooldown.
    observePressure(&g, 2, .05, .2);
    observePressure(&g, 2.25, .05, .2);
    observePressure(&g, 2.5, -1, -1);
    observePressure(&g, 2.75, .05, .2);
    CHECK(!allowEffect(&g, 2.75, NO));
    observePressure(&g, 3, .05, .2);
    CHECK(!allowEffect(&g, 3, NO));
    observePressure(&g, 3.25, .05, .2);
    CHECK(allowEffect(&g, 3.25, NO));

    // A delayed timer can still report device utilization. It starts a new streak.
    observePressure(&g, 4, -1, .9);
    observePressure(&g, 5.5, -1, .9);
    CHECK(allowEffect(&g, 5.5, NO));
    observePressure(&g, 5.75, -1, .9);
    CHECK(!allowEffect(&g, 5.75, NO));
    observePressure(&g, 6, -1, .2);
    observePressure(&g, 6.25, -1, .2);
    observePressure(&g, 8, -1, .2);
    CHECK(!allowEffect(&g, 8, NO));
    observePressure(&g, 8.25, -1, .2);
    CHECK(!allowEffect(&g, 8.25, NO));
    observePressure(&g, 8.5, -1, .2);
    CHECK(allowEffect(&g, 8.5, NO));
}

static void testCooldownBackoff(void) {
    ActivityGate g = {0};
    const double delays[] = {.7, 2.5, 5, 10, 12, 12};
    double now = 1;
    for (size_t i = 0; i < sizeof(delays) / sizeof(delays[0]); i++) {
        observePressure(&g, now, .3, 0);
        observePressure(&g, now + .25, .3, 0);
        double end = g.busyUntil;
        CHECK(fabs(end - (now + .25) - delays[i]) < 1e-9);
        observePressure(&g, end - .5, 0, 0);
        observePressure(&g, end - .25, 0, 0);
        observePressure(&g, end - .01, 0, 0);
        CHECK(!allowEffect(&g, end - .01, NO));
        observePressure(&g, end, 0, 0);
        CHECK(allowEffect(&g, end, NO));
        now = end + .25;
    }
    // Sustained calm restores the initial delay for the next spike.
    observePressure(&g, now + 3, 0, .9);
    observePressure(&g, now + 3.25, 0, .9);
    CHECK(fabs(g.cooldown - .7) < 1e-9);
    CHECK(!allowEffect(&g, now + 3.25, NO));
}

int main(void) {
    @autoreleasepool {
        testPhysicalDimensions();
        testEligibility();
        testModeReasons();
        testMixedDisplays();
        testDisplayPreferences();
        testPlacementAndMotion();
        testMotionDelay();
        testPressureThresholds();
        testMissingCounters();
        testInterruptedSamples();
        testCooldownBackoff();
        printf("%u policy checks, %u failures\n", checks, failures);
        return failures ? 1 : 0;
    }
}
