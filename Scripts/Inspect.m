// Read-only local compatibility report. Omit names, UUIDs, ports and serial numbers.
#import "DisplayTarget.h"
#import "Effect.h"

static const char *panelHint(PanelKind kind) {
    switch (kind) {
    case PanelOffline:
        return "[offline] Reconnect the display and retry.";
    case PanelBuiltIn:
        return "[built-in] Only external displays are supported.";
    case PanelOther:
        return "[other-panel] The reported native size is not 2560x1440.";
    case PanelUnknown:
        return "[unknown-panel] Native size unavailable. Try a direct connection without a dock.";
    case PanelQHD:
        return "";
    }
}

static const char *modeHint(ModeIssue issue) {
    switch (issue) {
    case ModeInactive:
        return "[inactive] Wake or reconnect the display and retry.";
    case ModeMirrored:
        return "[mirrored] Use an extended desktop.";
    case ModeRotated:
        return "[rotated] Set display rotation to 0 degrees.";
    case ModeUnavailable:
        return "[mode-unavailable] Wait for the display to finish connecting and retry.";
    case ModeNot2x:
        return "[not-2x] Choose a 2x HiDPI mode such as 1920x1080 HiDPI if available.";
    case ModeSize:
        return "[size] Choose a 16:9 HiDPI mode above 1280x720 and below 2560x1440 points.";
    case ModeAspect:
        return "[aspect] Choose a 16:9 HiDPI mode.";
    case ModeFrame:
        return "[frame] Desktop and mode sizes disagree. Wait for the layout to settle and retry.";
    case ModeOK:
        return "";
    }
}

static void inspectDisplays(NSArray<NSScreen *> *screens) {
    if (!screens.count) {
        puts("No automatic target [no-screens] Run in an active desktop session.");
        return;
    }
    if (screens.count > MaxDisplayCount) {
        printf("No automatic target [too-many] At most %d screens are supported.\n", MaxDisplayCount);
        return;
    }

    OutputInfo items[MaxDisplayCount];
    NSInteger chosen = resolveScreens(screens, nil, items);
    NSUInteger qhdCount = 0;
    BOOL anyEligible = NO;
    for (NSUInteger i = 0; i < screens.count; ++i) {
        OutputInfo s = items[i];
        printf("Display %lu  ", (unsigned long)(i + 1));
        if (s.panel != PanelQHD) {
            printf("skipped %s\n", panelHint(s.panel));
            continue;
        }
        ++qhdCount;
        printf("QHD  frame=%.0fx%.0f  scale=%g  active=%d  asleep=%d  mirrored=%d  rotation=%g  ",
               s.frame.size.width, s.frame.size.height, s.scale, s.active, s.asleep, s.mirrored,
               s.rotation);
        printf("%zux%zu points  %zux%zu pixels  ", s.width, s.height, s.pixelWidth, s.pixelHeight);
        ModeIssue issue = modeIssue(s);
        if (issue != ModeOK) {
            printf("ineligible %s\n", modeHint(issue));
            continue;
        }
        anyEligible = YES;
        puts((NSInteger)i == chosen ? "eligible  [automatic target]" : "eligible");
    }

    if (!qhdCount)
        puts("No automatic target [no-qhd] No external 2560x1440 panel identified.");
    else if (qhdCount > 1)
        puts("No automatic target [multiple] Once a display is eligible, pick it in Target Display.");
    else if (!anyEligible)
        puts("No automatic target [mode] Check the QHD row above.");
    else if (chosen == NSNotFound)
        puts("No automatic target [overlap] Check that display frames do not overlap.");
}

int main(void) {
    @autoreleasepool {
        inspectDisplays(NSScreen.screens);
        @try {
            printf("Layer API probe  %s\n", supportsEffect() ? "passed" : "unavailable");
        } @catch (NSException *exception) {
            puts("Layer API probe  unavailable");
        }
        return 0;
    }
}
