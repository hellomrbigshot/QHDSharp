#import "DisplayTarget.h"
#import "Effect.h"
#import "Adaptive.h"
#import <ServiceManagement/ServiceManagement.h>

#define Tr(key) NSLocalizedString(key, nil)
static NSString *const preferredDisplay = @"PreferredDisplay";

@interface AppDelegate : NSObject <NSApplicationDelegate, NSMenuDelegate>
@property (strong) NSStatusItem *item;
@property (strong) NSMenuItem *statusLine, *toggle, *login;
@property (strong) NSWindow *panel;
@property (copy) NSString *preferredKey;
@property (strong) NSMenuItem *displays;
@property (copy) NSString *activeTitle;
@property BOOL paused, asleep, away, suspended, multiple, placing, watchingTopology;
@property CGDirectDisplayID targetID;
@property NSRect targetFrame;
@property (strong) NSTimer *timer;
@property (strong) MotionWatch *watch;
@property NSUInteger sequence;
- (void)changed:(NSNotification *)n;
@end
static void layoutChanged(CGDirectDisplayID display, CGDisplayChangeSummaryFlags flags, void *ctx) {
    // No AppKit calls on the display configuration callback thread.
    dispatch_async(dispatch_get_main_queue(), ^{
      if ([NSApp.delegate isKindOfClass:AppDelegate.class])
          [(AppDelegate *)NSApp.delegate changed:nil];
    });
}
@implementation AppDelegate
- (NSMenuItem *)entry:(NSString *)text action:(SEL)selector {
    NSMenuItem *m = [[NSMenuItem alloc] initWithTitle:text action:selector keyEquivalent:@""];
    m.target = self;
    m.enabled = selector != nil;
    [self.item.menu addItem:m];
    return m;
}
- (void)updateText:(NSString *)status {
    BOOL on = self.panel != nil;
    NSString *tip = [NSString stringWithFormat:@"QHDSharp · %@", status];
    self.item.button.toolTip = tip;
    NSImage *glyph = [NSImage imageWithSystemSymbolName:(on ? @"text.viewfinder" : @"pause.circle")
                               accessibilityDescription:tip];
    glyph.template = YES;
    self.item.button.image = glyph;
    self.item.button.title = glyph ? @"" : @"QHDSharp";
    self.statusLine.title = status;
    self.toggle.title = self.paused ? Tr(@"resume") : Tr(@"pause");
}
- (BOOL)reveal {
    NSScreen *screen = targetScreen(self.preferredKey);
    NSWindow *panel = self.panel;
    if (!screen || !panel ||
        !onTarget(screenID(screen), screen.frame, screen.backingScaleFactor, self.targetID,
                  self.targetFrame) ||
        !NSEqualRects(panel.frame, self.targetFrame))
        return NO;
    self.placing = YES;
    @try {
        panel.alphaValue = 0;
        [panel orderFrontRegardless];
        [panel display];
        NSRect px = [panel.contentView convertRectToBacking:panel.contentView.bounds];
        if (panel != self.panel || !panel.visible ||
            !panelFits(panel, self.targetID, self.targetFrame) ||
            !NSEqualSizes(px.size, NSMakeSize(2 * self.targetFrame.size.width,
                                              2 * self.targetFrame.size.height))) {
            [panel orderOut:nil];
            return NO;
        }
        panel.alphaValue = 1;
        [CATransaction flush];
        return YES;
    } @finally {
        self.placing = NO;
    }
}
- (void)checkPlacement:(NSNotification *)n {
    if (self.placing || !self.panel || self.suspended || n.object != self.panel)
        return;
    if (!panelFits(self.panel, self.targetID, self.targetFrame))
        [self changed:nil];
}
- (void)setMotionPause:(BOOL)pause {
    if (!self.panel)
        return;
    if (!pause && !self.suspended && !self.panel.visible) {
        [self changed:nil];
        return;
    }
    if (self.suspended == pause)
        return;
    self.suspended = pause;
    if (pause) {
        self.panel.alphaValue = 0;
        [self.panel orderOut:nil];
        self.statusLine.title = Tr(@"suspended");
    } else {
        if (![self reveal]) {
            [self changed:nil];
            return;
        }
        self.statusLine.title = self.activeTitle;
    }
    self.item.button.toolTip = [@"QHDSharp · " stringByAppendingString:self.statusLine.title];
}
- (void)hide {
    [self.timer invalidate];
    self.timer = nil;
    self.watch = nil;
    self.suspended = NO;
    NSWindow *p = self.panel;
    self.panel = nil;
    if (p) {
        [NSNotificationCenter.defaultCenter removeObserver:self name:nil object:p];
        p.alphaValue = 0;
        [p orderOut:nil];
    }
    self.targetID = 0;
    self.targetFrame = NSZeroRect;
    self.multiple = NO;
}
- (void)refresh {
    [self hide];
    if (self.paused) {
        [self updateText:Tr(@"paused")];
        return;
    }
    if (self.asleep || self.away) {
        [self updateText:Tr(@"sleep")];
        return;
    }
    if (NSProcessInfo.processInfo.lowPowerModeEnabled ||
        NSProcessInfo.processInfo.thermalState >= NSProcessInfoThermalStateSerious) {
        [self updateText:Tr(@"power")];
        return;
    }
    NSScreen *screen = targetScreen(self.preferredKey);
    if (!screen) {
        NSUInteger detected = 0;
        BOOL matched = NO;
        for (NSScreen *candidate in NSScreen.screens) {
            CGDirectDisplayID d = screenID(candidate);
            if (!hasQHDPanel(d))
                continue;
            ++detected;
            if (self.preferredKey.length && [displayKey(d) isEqualToString:self.preferredKey])
                matched = YES;
        }
        if (self.preferredKey.length && !matched)
            [self updateText:Tr(@"missing")];
        else if (!self.preferredKey.length && detected > 1)
            [self updateText:Tr(@"choose")];
        else
            [self updateText:Tr(@"waiting")];
        return;
    }
    @try {
        if (!supportsEffect()) {
            [self updateText:Tr(@"unsupported")];
            return;
        }
        self.targetID = screenID(screen);
        self.targetFrame = screen.frame;
        self.multiple = NSScreen.screens.count > 1;
        self.activeTitle =
            [NSString stringWithFormat:Tr(@"active"), screen.localizedName,
                                       (int)screen.frame.size.width, (int)screen.frame.size.height];
        self.panel = overlay(screen);
        if (![self reveal]) {
            [self hide];
            [self updateText:Tr(@"layout")];
            return;
        }
        for (NSString *name in @[
                 NSWindowDidChangeScreenNotification, NSWindowDidMoveNotification,
                 NSWindowDidResizeNotification, NSWindowDidChangeBackingPropertiesNotification
             ])
            [NSNotificationCenter.defaultCenter addObserver:self
                                                   selector:@selector(checkPlacement:)
                                                       name:name
                                                     object:self.panel];
        [self updateText:self.activeTitle];
        self.watch = [MotionWatch new];
        __weak AppDelegate *owner = self;
        self.timer =
            [NSTimer timerWithTimeInterval:.08
                                   repeats:YES
                                     block:^(NSTimer *t) {
                                       AppDelegate *d = owner;
                                       if (d && d.timer == t && d.panel)
                                           [d setMotionPause:![d.watch shouldDisplayIn:d.targetFrame
                                                                              multiple:d.multiple]];
                                     }];
        self.timer.tolerance = .012;
        [NSRunLoop.mainRunLoop addTimer:self.timer forMode:NSRunLoopCommonModes];
    } @catch (NSException *exception) {
        [self hide];
        [self updateText:Tr(@"incompatible")];
    }
}
- (void)changed:(NSNotification *)n {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{
          [self changed:n];
        });
        return;
    }
    if ([n.name isEqual:NSWorkspaceScreensDidSleepNotification])
        self.asleep = YES;
    if ([n.name isEqual:NSWorkspaceScreensDidWakeNotification] ||
        [n.name isEqual:NSWorkspaceDidWakeNotification])
        self.asleep = NO;
    if ([n.name isEqual:NSWorkspaceSessionDidResignActiveNotification])
        self.away = YES;
    if ([n.name isEqual:NSWorkspaceSessionDidBecomeActiveNotification])
        self.away = NO;
    if ([n.name isEqual:NSProcessInfoThermalStateDidChangeNotification] && self.panel &&
        NSProcessInfo.processInfo.thermalState < NSProcessInfoThermalStateSerious)
        return;
    [self hide];
    NSUInteger token = ++self.sequence;
    for (NSNumber *delay in @[ @.35, @1.8, @5.0 ]) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay.doubleValue * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
                         if (token == self.sequence && !self.panel)
                             [self refresh];
                       });
    }
}
- (void)toggleEffect:(id)sender {
    self.paused = !self.paused;
    [self refresh];
}
- (void)quit:(id)sender {
    [self hide];
    [NSApp terminate:nil];
}
- (void)selectDisplay:(NSMenuItem *)item {
    self.preferredKey = item.representedObject;
    if (self.preferredKey.length)
        [NSUserDefaults.standardUserDefaults setObject:self.preferredKey forKey:preferredDisplay];
    else
        [NSUserDefaults.standardUserDefaults removeObjectForKey:preferredDisplay];
    [self refresh];
}
- (void)updateDisplayMenu {
    NSMenu *list = [[NSMenu alloc] initWithTitle:self.displays.title];
    list.autoenablesItems = NO;
    NSMenuItem *automatic = [list addItemWithTitle:Tr(@"automatic")
                                            action:@selector(selectDisplay:)
                                     keyEquivalent:@""];
    automatic.target = self;
    automatic.state = self.preferredKey.length ? NSControlStateValueOff : NSControlStateValueOn;
    BOOL found = NO;
    BOOL ambiguous = NO;
    NSMutableDictionary<NSString *, NSMenuItem *> *items = [NSMutableDictionary dictionary];
    NSArray<NSScreen *> *screens = NSScreen.screens;
    for (NSUInteger i = 0; i < screens.count; ++i) {
        NSScreen *screen = screens[i];
        CGDirectDisplayID display = screenID(screen);
        if (!hasQHDPanel(display))
            continue;
        NSString *key = displayKey(display);
        NSString *name =
            [NSString stringWithFormat:Tr(@"displayName"), (unsigned long)(i + 1), screen.localizedName,
                                       (int)screen.frame.origin.x, (int)screen.frame.origin.y];
        NSMenuItem *entry = [list addItemWithTitle:name
                                            action:@selector(selectDisplay:)
                                     keyEquivalent:@""];
        entry.target = self;
        entry.representedObject = key;
        entry.enabled = key.length > 0;
        if (key.length) {
            // Some adapters report identical IDs. Do not offer a choice
            // that would fail the uniqueness check in chooseTarget().
            if (items[key]) {
                ambiguous = YES;
                items[key].state = NSControlStateValueOff;
                items[key].enabled = NO;
                entry.enabled = NO;
            } else {
                items[key] = entry;
            }
        }
        if ([key isEqualToString:self.preferredKey]) {
            found = YES;
            if (entry.enabled)
                entry.state = NSControlStateValueOn;
        }
    }
    if (ambiguous) {
        NSMenuItem *warning = [list addItemWithTitle:Tr(@"duplicate") action:nil keyEquivalent:@""];
        warning.enabled = NO;
    }
    if (self.preferredKey.length && !found) {
        NSMenuItem *missing = [list addItemWithTitle:Tr(@"missing") action:nil keyEquivalent:@""];
        missing.enabled = NO;
    }
    self.displays.submenu = list;
}
- (void)menuNeedsUpdate:(NSMenu *)menu {
    if (menu != self.item.menu)
        return;
    // Drivers may report native dimensions after the last hot-plug
    // notification. Opening the menu provides another chance to recover.
    if (!self.panel && !self.paused && !self.asleep && !self.away)
        [self refresh];
    [self updateDisplayMenu];
    SMAppServiceStatus s = SMAppService.mainAppService.status;
    self.login.state = s == SMAppServiceStatusEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    self.login.title = s == SMAppServiceStatusRequiresApproval ? Tr(@"approval") : Tr(@"login");
}
- (void)toggleLogin:(id)sender {
    SMAppService *service = SMAppService.mainAppService;
    if (service.status == SMAppServiceStatusRequiresApproval) {
        [SMAppService openSystemSettingsLoginItems];
        return;
    }
    NSError *e = nil;
    BOOL ok = service.status == SMAppServiceStatusEnabled ? [service unregisterAndReturnError:&e]
                                                          : [service registerAndReturnError:&e];
    if (!ok && e) {
        [[NSAlert alertWithError:e] runModal];
        return;
    }
    if (service.status == SMAppServiceStatusRequiresApproval)
        [SMAppService openSystemSettingsLoginItems];
}
- (void)applicationDidFinishLaunching:(NSNotification *)n {
    self.preferredKey = [NSUserDefaults.standardUserDefaults stringForKey:preferredDisplay];
    self.item = [NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"QHDSharp"];
    menu.autoenablesItems = NO;
    menu.delegate = self;
    self.item.menu = menu;
    [self entry:@"QHDSharp" action:nil];
    self.statusLine = [self entry:Tr(@"checking") action:nil];
    [menu addItem:NSMenuItem.separatorItem];
    self.displays = [self entry:Tr(@"displays") action:nil];
    self.displays.enabled = YES;
    [self updateDisplayMenu];
    self.toggle = [self entry:Tr(@"pause") action:@selector(toggleEffect:)];
    self.login = [self entry:Tr(@"login") action:@selector(toggleLogin:)];
    [menu addItem:NSMenuItem.separatorItem];
    [self entry:Tr(@"quit") action:@selector(quit:)];
    for (NSString *name in @[
             NSApplicationDidChangeScreenParametersNotification,
             NSProcessInfoThermalStateDidChangeNotification,
             NSProcessInfoPowerStateDidChangeNotification
         ]) {
        [NSNotificationCenter.defaultCenter addObserver:self
                                               selector:@selector(changed:)
                                                   name:name
                                                 object:nil];
    }
    for (NSString *name in @[
             NSWorkspaceScreensDidSleepNotification, NSWorkspaceScreensDidWakeNotification,
             NSWorkspaceDidWakeNotification, NSWorkspaceSessionDidBecomeActiveNotification,
             NSWorkspaceSessionDidResignActiveNotification
         ]) {
        [NSWorkspace.sharedWorkspace.notificationCenter addObserver:self
                                                           selector:@selector(changed:)
                                                               name:name
                                                             object:nil];
    }
    self.watchingTopology =
        CGDisplayRegisterReconfigurationCallback(layoutChanged, NULL) == kCGErrorSuccess;
    [self refresh];
    if (!self.panel)
        [self changed:nil];
}
- (void)applicationWillTerminate:(NSNotification *)n {
    if (self.watchingTopology)
        CGDisplayRemoveReconfigurationCallback(layoutChanged, NULL);
    [self hide];
}
@end
int main(int argc, char **argv) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
        if ([NSRunningApplication
                runningApplicationsWithBundleIdentifier:NSBundle.mainBundle.bundleIdentifier]
                .count > 1)
            return 0;
        __attribute__((objc_precise_lifetime)) AppDelegate *delegate = [AppDelegate new];
        NSApp.delegate = delegate;
        [NSApp run];
        return 0;
    }
}
