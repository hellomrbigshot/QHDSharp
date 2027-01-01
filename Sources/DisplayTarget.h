#pragma once

#import <AppKit/AppKit.h>
#import <IOKit/IOKitLib.h>
#import <dlfcn.h>

// A native 4K panel can expose the exact same point and pixel modes as a
// downsampled QHD panel. Resolve the physical device first. Fail closed when
// the driver does not supply the panel dimensions.
static BOOL isQHD(NSDictionary *a) {
    return [a isKindOfClass:NSDictionary.class] && [a[@"NativeFormatHorizontalPixels"] isEqual:@2560] &&
           [a[@"NativeFormatVerticalPixels"] isEqual:@1440];
}

static BOOL hasQHDPanel(CGDirectDisplayID d) {
    if (!d || !CGDisplayIsOnline(d) || CGDisplayIsBuiltin(d))
        return NO;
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
        return NO;
    NSDictionary *entry = CFBridgingRelease(copyInfo(d));
    if (![entry isKindOfClass:NSDictionary.class])
        return NO;
    NSString *path = entry[@"IODisplayLocation"];
    if (![path isKindOfClass:NSString.class] || !path.length)
        return NO;
    io_registry_entry_t node =
        IORegistryEntryCopyFromPath(kIOMainPortDefault, (__bridge CFStringRef)path);
    if (!node)
        return NO;
    NSDictionary *attrs = CFBridgingRelease(
        IORegistryEntryCreateCFProperty(node, CFSTR("DisplayAttributes"), kCFAllocatorDefault, 0));
    IOObjectRelease(node);
    return isQHD(attrs);
}

typedef struct {
    CGDirectDisplayID identifier;
    NSRect frame;
    BOOL qhd, active, mirrored;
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
                       .qhd = hasQHDPanel(d)};
    if (!item.qhd)
        return item;
    item.active = CGDisplayIsActive(d) && !CGDisplayIsAsleep(d);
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

static BOOL eligible(OutputInfo s) {
    // Require downsampling from a 2x 16:9 drawing surface. Other modes may
    // already map pixels directly, or use an untested resampling ratio.
    return s.qhd && s.identifier && s.active && !s.mirrored && s.rotation == 0 && s.scale == 2 &&
           s.width > 1280 && s.width < 2560 && s.height > 720 && s.height < 1440 &&
           s.width * 9 == s.height * 16 && s.pixelWidth == 2 * s.width &&
           s.pixelHeight == 2 * s.height && NSEqualSizes(s.frame.size, NSMakeSize(s.width, s.height));
}

// Keys and frames follow the same NSScreen snapshot. Missing or ambiguous
// preferences must not silently move the effect to a different monitor.
static NSInteger chooseTarget(const OutputInfo *items, NSArray<NSString *> *keys, NSString *preferred) {
    NSInteger index = NSNotFound;
    for (NSUInteger i = 0; i < keys.count; i++) {
        if (!items[i].qhd)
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

static NSScreen *targetScreen(NSString *preferred) {
    NSArray<NSScreen *> *screens = NSScreen.screens;
    NSUInteger count = screens.count;
    OutputInfo items[32];
    if (!count || count > sizeof(items) / sizeof(*items))
        return nil;
    NSMutableArray<NSString *> *keys = [NSMutableArray array];
    for (NSUInteger i = 0; i < count; i++) {
        items[i] = describeDisplay(screens[i]);
        [keys addObject:preferred.length && items[i].qhd ? (displayKey(items[i].identifier) ?: @"")
                                                         : @""];
    }
    NSInteger index = chooseTarget(items, keys, preferred);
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
