#pragma once

#import <AppKit/AppKit.h>
#import <IOKit/IOKitLib.h>
#import <dlfcn.h>

// A native 4K panel can expose the exact same point and pixel modes as a
// downsampled QHD panel. Resolve the physical device first. Fail closed when
// the driver does not supply the panel dimensions.
typedef enum {
    PanelUnknown,
    PanelOffline,
    PanelBuiltIn,
    PanelOther,
    PanelQHD,
} PanelKind;

static PanelKind classifyPanel(NSDictionary *attrs) {
    if (![attrs isKindOfClass:NSDictionary.class])
        return PanelUnknown;
    NSNumber *width = attrs[@"NativeFormatHorizontalPixels"];
    NSNumber *height = attrs[@"NativeFormatVerticalPixels"];
    if (![width isKindOfClass:NSNumber.class] || ![height isKindOfClass:NSNumber.class] ||
        !(width.doubleValue > 0 && height.doubleValue > 0))
        return PanelUnknown;
    return [width isEqual:@2560] && [height isEqual:@1440] ? PanelQHD : PanelOther;
}

static PanelKind panelKind(CGDirectDisplayID d) {
    if (!d || !CGDisplayIsOnline(d))
        return PanelOffline;
    if (CGDisplayIsBuiltin(d))
        return PanelBuiltIn;
    typedef CFDictionaryRef (*DisplayInfo)(CGDirectDisplayID);
    static DisplayInfo copyInfo;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
      void *h = dlopen("/System/Library/Frameworks/CoreDisplay.framework/CoreDisplay",
                       RTLD_LAZY | RTLD_LOCAL);
      if (h)
          copyInfo = (DisplayInfo)dlsym(h, "CoreDisplay_DisplayCreateInfoDictionary");
    });
    if (!copyInfo)
        return PanelUnknown;
    NSDictionary *entry = CFBridgingRelease(copyInfo(d));
    if (![entry isKindOfClass:NSDictionary.class])
        return PanelUnknown;
    NSString *path = entry[@"IODisplayLocation"];
    if (![path isKindOfClass:NSString.class] || !path.length)
        return PanelUnknown;
    io_registry_entry_t node =
        IORegistryEntryCopyFromPath(kIOMainPortDefault, (__bridge CFStringRef)path);
    if (!node)
        return PanelUnknown;
    NSDictionary *attrs = CFBridgingRelease(
        IORegistryEntryCreateCFProperty(node, CFSTR("DisplayAttributes"), kCFAllocatorDefault, 0));
    IOObjectRelease(node);
    return classifyPanel(attrs);
}

static BOOL hasQHDPanel(CGDirectDisplayID d) { return panelKind(d) == PanelQHD; }

typedef struct {
    CGDirectDisplayID identifier;
    NSRect frame;
    PanelKind panel;
    BOOL active, asleep, mirrored;
    CGFloat rotation, scale;
    size_t width, height, pixelWidth, pixelHeight;
} OutputInfo;

static CGDirectDisplayID screenID(NSScreen *screen) {
    return [screen.deviceDescription[@"NSScreenNumber"] unsignedIntValue];
}

static NSString *displayKey(CGDirectDisplayID display) {
    CFUUIDRef uuid = CGDisplayCreateUUIDFromDisplayID(display);
    if (!uuid)
        return nil;
    NSString *key = CFBridgingRelease(CFUUIDCreateString(NULL, uuid));
    CFRelease(uuid);
    return key;
}

static OutputInfo describeDisplay(NSScreen *screen) {
    CGDirectDisplayID d = screenID(screen);
    OutputInfo item = {.identifier = d,
                       .frame = screen.frame,
                       .scale = screen.backingScaleFactor,
                       .panel = panelKind(d)};
    if (item.panel != PanelQHD)
        return item;
    item.active = CGDisplayIsActive(d);
    item.asleep = CGDisplayIsAsleep(d);
    item.mirrored = CGDisplayIsInMirrorSet(d) || CGDisplayMirrorsDisplay(d) != kCGNullDirectDisplay;
    item.rotation = CGDisplayRotation(d);
    CGDisplayModeRef m = CGDisplayCopyDisplayMode(d);
    if (m) {
        item.width = CGDisplayModeGetWidth(m);
        item.height = CGDisplayModeGetHeight(m);
        item.pixelWidth = CGDisplayModeGetPixelWidth(m);
        item.pixelHeight = CGDisplayModeGetPixelHeight(m);
        CGDisplayModeRelease(m);
    }
    return item;
}

typedef enum {
    ModeOK,
    ModeInactive,
    ModeMirrored,
    ModeRotated,
    ModeUnavailable,
    ModeNot2x,
    ModeSize,
    ModeAspect,
    ModeFrame,
} ModeIssue;

// Keep the app and the read-only inspector on the same policy. Return the
// first failed check, starting with issues that can affect mode reporting.
static ModeIssue modeIssue(OutputInfo s) {
    if (!s.identifier || !s.active || s.asleep)
        return ModeInactive;
    if (s.mirrored)
        return ModeMirrored;
    if (s.rotation != 0)
        return ModeRotated;
    if (!s.width || !s.height || !s.pixelWidth || !s.pixelHeight)
        return ModeUnavailable;
    if (s.scale != 2)
        return ModeNot2x;
    if (s.width <= 1280 || s.width >= 2560 || s.height <= 720 || s.height >= 1440)
        return ModeSize;
    if (s.width * 9 != s.height * 16)
        return ModeAspect;
    if (s.pixelWidth != 2 * s.width || s.pixelHeight != 2 * s.height)
        return ModeNot2x;
    if (!NSEqualSizes(s.frame.size, NSMakeSize(s.width, s.height)))
        return ModeFrame;
    return ModeOK;
}

static BOOL eligible(OutputInfo s) { return s.panel == PanelQHD && modeIssue(s) == ModeOK; }

// Keys and frames follow the same NSScreen snapshot. Missing or ambiguous
// preferences must not silently move the effect to a different monitor.
static NSInteger chooseTarget(const OutputInfo *items, NSArray<NSString *> *keys, NSString *preferred) {
    NSInteger index = NSNotFound;
    for (NSUInteger i = 0; i < keys.count; i++) {
        if (items[i].panel != PanelQHD)
            continue;
        if (preferred.length && ![keys[i] isEqualToString:preferred])
            continue;
        if (index != NSNotFound)
            return NSNotFound;
        index = (NSInteger)i;
    }
    if (index == NSNotFound || !eligible(items[index]))
        return NSNotFound;
    for (NSUInteger i = 0; i < keys.count; i++) {
        if (i != (NSUInteger)index && NSIntersectsRect(items[index].frame, items[i].frame))
            return NSNotFound;
    }
    return index;
}

enum { MaxDisplayCount = 32 };

// Use one snapshot for both the decision and the rows printed by Inspect.
static NSInteger resolveScreens(NSArray<NSScreen *> *screens, NSString *preferred,
                                OutputInfo items[MaxDisplayCount]) {
    NSUInteger count = screens.count;
    if (!count || count > MaxDisplayCount)
        return NSNotFound;
    NSMutableArray<NSString *> *keys = [NSMutableArray array];
    for (NSUInteger i = 0; i < count; i++) {
        items[i] = describeDisplay(screens[i]);
        [keys addObject:preferred.length && items[i].panel == PanelQHD
                            ? (displayKey(items[i].identifier) ?: @"")
                            : @""];
    }
    return chooseTarget(items, keys, preferred);
}

static NSScreen *targetScreen(NSString *preferred) {
    NSArray<NSScreen *> *screens = NSScreen.screens;
    OutputInfo items[MaxDisplayCount];
    NSInteger index = resolveScreens(screens, preferred, items);
    return index == NSNotFound ? nil : screens[index];
}

static BOOL onTarget(CGDirectDisplayID owner, NSRect frame, CGFloat scale, CGDirectDisplayID target,
                     NSRect expected) {
    return owner != 0 && owner == target && scale == 2 && NSEqualRects(frame, expected);
}
static BOOL panelFits(NSWindow *panel, CGDirectDisplayID d, NSRect expected) {
    return onTarget(screenID(panel.screen), panel.frame, panel.backingScaleFactor, d, expected) &&
           NSEqualRects(panel.screen.frame, expected) && CGDisplayIsActive(d) &&
           !CGDisplayIsInMirrorSet(d) && !CGDisplayIsAsleep(d);
}
static BOOL targetMotion(NSRect frame, NSPoint point) { return NSMouseInRect(point, frame, NO); }
