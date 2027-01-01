#pragma once

#import <AppKit/AppKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <IOKit/IOKitLib.h>
#import <QuartzCore/QuartzCore.h>

// No event tap, keypresses or window contents. With multiple screens,
// hit-test the pointer only when scroll/drag counts change. Never retain it.
typedef struct {
    double resumeAt, lastResume, lastPressureAt, cooldown, busyUntil;
    int busySamples, calmSamples;
    BOOL pressure;
} ActivityGate;
static void observePressure(ActivityGate *g, double now, double ws, double device) {
    // Missing readings or a late timer break consecutive samples. Match
    // the 1.5 s validity window for the compositor delta in MotionWatch.
    const BOOL missing = ws < 0 && device < 0;
    const double gap = now - g->lastPressureAt;
    if (missing || gap >= 1.5) {
        g->busySamples = 0;
        g->calmSamples = 0;
    }
    if (missing) {
        if (gap > 2.) {
            g->pressure = NO;
            g->busyUntil = 0;
        }
        return;
    }
    g->lastPressureAt = now;
    if (g->pressure) {
        BOOL calm = (ws < 0 || ws < .095) && (device < 0 || device < .65);
        g->calmSamples = calm ? MIN(4, g->calmSamples + 1) : 0;
        if (g->calmSamples >= 3 && now >= g->busyUntil) {
            g->pressure = NO;
            g->busySamples = 0;
            g->calmSamples = 0;
            g->lastResume = now;
        }
    } else {
        BOOL busy = (ws >= .225 || device >= .80);
        g->busySamples = busy ? g->busySamples + 1 : 0;
        if (g->busySamples >= 2) {
            g->pressure = YES;
            g->busySamples = 0;
            g->calmSamples = 0;
            BOOL bounce = g->lastResume > 0 && now - g->lastResume < 2.2;
            g->cooldown = bounce ? MIN(12., MAX(2.5, g->cooldown * 2.)) : .7;
            g->busyUntil = now + g->cooldown;
        }
    }
}
static BOOL allowEffect(ActivityGate *g, double now, BOOL motion) {
    if (motion)
        g->resumeAt = MAX(g->resumeAt, now + .48);
    return !g->pressure && now >= g->resumeAt;
}
@interface MotionWatch : NSObject
- (BOOL)shouldDisplayIn:(NSRect)frame multiple:(BOOL)multiple;
@end
