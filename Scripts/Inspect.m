// Read-only local compatibility report. Omit names, UUIDs, ports and serial numbers.
#import "DisplayTarget.h"
#import "Effect.h"

int main(void) {
    @autoreleasepool {
        NSArray<NSScreen *> *screens = NSScreen.screens;
        NSScreen *chosen = targetScreen(nil);
        for (NSUInteger i = 0; i < screens.count; ++i) {
            OutputInfo s = describeDisplay(screens[i]);
            printf("Display %lu  ", (unsigned long)(i + 1));
            if (!s.qhd) {
                puts("skipped (built-in, other panel size or missing driver data)");
                continue;
            }
            printf("QHD  frame=%.0fx%.0f  scale=%g  active=%d  asleep=%d  mirrored=%d  rotation=%g  ",
                   s.frame.size.width, s.frame.size.height, s.scale, s.active,
                   CGDisplayIsAsleep(s.identifier), s.mirrored, s.rotation);
            printf("%zux%zu points  %zux%zu pixels  %s%s\n", s.width, s.height, s.pixelWidth,
                   s.pixelHeight, eligible(s) ? "eligible" : "ineligible",
                   s.identifier == screenID(chosen) ? "  [automatic target]" : "");
        }
        if (!chosen)
            puts("No automatic target");
        @try {
            printf("Layer API probe  %s\n", supportsEffect() ? "passed" : "unavailable");
        } @catch (NSException *exception) {
            puts("Layer API probe  unavailable");
        }
        return 0;
    }
}
