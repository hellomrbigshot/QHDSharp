#pragma once

#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>

typedef struct CAColorMatrix {
    float m11, m12, m13, m14, m15, m21, m22, m23, m24, m25, m31, m32, m33, m34, m35, m41, m42, m43, m44,
        m45;
} Matrix;
@interface NSValue (QHDSharpMatrix)
+ (instancetype)valueWithCAColorMatrix:(Matrix)m;
@end
@interface NSObject (QHDSharpTypes)
+ (instancetype)filterWithType:(NSString *)name;

@end
static id filter(NSString *name) { return [NSClassFromString(@"CAFilter") filterWithType:name]; }
static id tone(float gain, float bias) {
    Matrix m = {gain, 0, 0, 0, bias, 0, gain, 0, 0, bias, 0, 0, gain, 0, bias, 0, 0, 0, 1, 0};
    id f = filter(@"colorMatrix");
    [f setValue:[NSValue valueWithCAColorMatrix:m] forKey:@"inputColorMatrix"];
    return f;
}
static id soften(double radius) {
    id f = filter(@"gaussianBlur");
    [f setValue:@(radius) forKey:@"inputRadius"];
    [f setValue:@YES forKey:@"inputNormalizeEdges"];
    return f;
}
static CALayer *sampleLayer(CGRect rect, double scale, BOOL cross, NSArray *filters) {
    Class c = NSClassFromString(@"CABackdropLayer");
    CALayer *bg = [c layer];
    bg.frame = rect;
    bg.contentsScale = 2;
    [bg setValue:@(scale) forKey:@"scale"];
    [bg setValue:@(cross) forKey:@"windowServerAware"];
    [bg setValue:@NO forKey:@"reducesCaptureBitDepth"];
    [bg setValue:[NSUUID UUID].UUIDString forKey:@"groupName"];
    bg.filters = filters;
    return bg;
}

// This layer graph is specific to the tested macOS 27 build. There is no
// pixel readback. All compositing uses layers belonging to this panel.
static BOOL supportsEffect(void) {
    NSOperatingSystemVersion os = NSProcessInfo.processInfo.operatingSystemVersion;
    if (os.majorVersion != 27)
        return NO;
    Class back = NSClassFromString(@"CABackdropLayer");
    if (![NSValue respondsToSelector:@selector(valueWithCAColorMatrix:)] ||
        ![NSClassFromString(@"CAFilter") respondsToSelector:@selector(filterWithType:)] ||
        ![back instancesRespondToSelector:NSSelectorFromString(@"setWindowServerAware:")] ||
        ![back instancesRespondToSelector:NSSelectorFromString(@"setScale:")] ||
        ![back instancesRespondToSelector:NSSelectorFromString(@"setReducesCaptureBitDepth:")] ||
        ![back instancesRespondToSelector:NSSelectorFromString(@"setGroupName:")] ||
        ![NSWindow instancesRespondToSelector:@selector(_setShouldAutoFlattenLayerTree:)] ||
        ![NSWindow instancesRespondToSelector:@selector(setCanHostLayersInWindowServer:)])
        return NO;
    // Probe the KVC properties on a detached layer before showing any panel.
    id matrix = tone(1, 0);
    id blur = soften(.30);
    return matrix && blur && sampleLayer(CGRectMake(0, 0, 16, 16), .5, YES, @[ blur, matrix ]) != nil;
}
@interface NSWindow (BackingControl)
- (void)_setShouldAutoFlattenLayerTree:(BOOL)b;
- (void)setCanHostLayersInWindowServer:(BOOL)b;
@end
static void addEdge(CALayer *parent) {
    // First blend (1 - lowpass) over the desktop at reduced reference resolution.
    // A full-resolution second layer normalizes the result. With p=k/(1+2k),
    // (1+2k)*[(1-p)*D + p*(1-B)] - k = D + k*(D-B).
    // Only the auxiliary reference B is reduced. There is no full-size
    // identity copy of D and no filtered offscreen group.
    const double k = .45;
    CALayer *low = sampleLayer(parent.bounds, .5, YES, @[ soften(.30), tone(-1, 1) ]);
    low.opacity = k / (1 + 2 * k);
    CALayer *correct = sampleLayer(parent.bounds, 1, YES, @[ tone(1 + 2 * k, -k) ]);
    [parent addSublayer:low];
    [parent addSublayer:correct];
}
static NSWindow *overlay(NSScreen *screen) {
    NSRect r = NSMakeRect(0, 0, screen.frame.size.width, screen.frame.size.height);
    NSWindow *w = [[NSPanel alloc]
        initWithContentRect:r
                  styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel
                    backing:NSBackingStoreBuffered
                      defer:NO
                     screen:screen];
    [w setFrame:screen.frame display:NO];
    if (!NSEqualRects(w.frame, screen.frame))
        return nil;
    w.hidesOnDeactivate = NO;
    w.canHide = NO;
    w.ignoresMouseEvents = YES;
    w.opaque = NO;
    w.hasShadow = NO;
    w.backgroundColor = [NSColor colorWithWhite:1 alpha:0.001];
    w.releasedWhenClosed = NO;
    w.excludedFromWindowsMenu = YES;
    w.animationBehavior = NSWindowAnimationBehaviorNone;
    if ([w respondsToSelector:@selector(_setShouldAutoFlattenLayerTree:)])
        [w _setShouldAutoFlattenLayerTree:NO];
    if ([w respondsToSelector:@selector(setCanHostLayersInWindowServer:)])
        [w setCanHostLayersInWindowServer:YES];
    w.level = NSFloatingWindowLevel + 1;
    w.collectionBehavior =
        NSWindowCollectionBehaviorIgnoresCycle | NSWindowCollectionBehaviorTransient |
        NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorFullScreenAuxiliary;
    w.contentView.wantsLayer = YES;
    w.contentView.layerUsesCoreImageFilters = NO;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];

    @try {
        addEdge(w.contentView.layer);
    } @finally {
        [CATransaction commit];
    }
    return w;
}
