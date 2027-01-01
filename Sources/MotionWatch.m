#import "Adaptive.h"
#import "DisplayTarget.h"

typedef struct {
    uint32_t scroll, drag, rightDrag, otherDrag;
} ScrollCounts;
static ScrollCounts counts(void) {
    CGEventSourceStateID state = kCGEventSourceStateCombinedSessionState;
    return (ScrollCounts){CGEventSourceCounterForEventType(state, kCGEventScrollWheel),
                          CGEventSourceCounterForEventType(state, kCGEventLeftMouseDragged),
                          CGEventSourceCounterForEventType(state, kCGEventRightMouseDragged),
                          CGEventSourceCounterForEventType(state, kCGEventOtherMouseDragged)};
}
static uint64_t workNs(io_registry_entry_t e) {
    if (!e)
        return 0;
    NSArray *usage = CFBridgingRelease(
        IORegistryEntryCreateCFProperty(e, CFSTR("AppUsage"), kCFAllocatorDefault, 0));
    if (![usage isKindOfClass:NSArray.class])
        return 0;
    uint64_t sum = 0;
    for (id d in usage) {
        if ([d isKindOfClass:NSDictionary.class] && [d[@"API"] isEqual:@"Metal"] &&
            [d[@"accumulatedGPUTime"] isKindOfClass:NSNumber.class])
            sum += [d[@"accumulatedGPUTime"] unsignedLongLongValue];
    }
    return sum;
}
// Most Apple silicon drivers put the relevant clients under IOAccelerator.
// Restrict the search to that subtree first, especially during hot-plug.
static io_registry_entry_t findCompositor(io_registry_entry_t gpu) {
    io_iterator_t it = 0;
    kern_return_t status =
        gpu ? IORegistryEntryCreateIterator(gpu, kIOServicePlane, kIORegistryIterateRecursively, &it)
            : IORegistryCreateIterator(kIOMainPortDefault, kIOServicePlane,
                                       kIORegistryIterateRecursively, &it);
    if (status != KERN_SUCCESS)
        return 0;
    uint64_t best = 0;
    io_registry_entry_t retained = 0, e = 0;
    while ((e = IOIteratorNext(it))) {
        if (IOObjectConformsTo(e, "AGXDeviceUserClient")) {
            NSString *creator = CFBridgingRelease(IORegistryEntryCreateCFProperty(
                e, CFSTR("IOUserClientCreator"), kCFAllocatorDefault, 0));
            if ([creator isKindOfClass:NSString.class] && [creator hasSuffix:@", WindowServer"]) {
                uint64_t t = workNs(e);
                if (t > best) {
                    if (retained)
                        IOObjectRelease(retained);
                    retained = e;
                    best = t;
                    continue;
                }
            }
        }
        IOObjectRelease(e);
    }
    IOObjectRelease(it);
    return retained;
}
static double utilization(io_service_t e) {
    if (!e)
        return -1;
    NSDictionary *p = CFBridgingRelease(
        IORegistryEntryCreateCFProperty(e, CFSTR("PerformanceStatistics"), kCFAllocatorDefault, 0));
    if (![p isKindOfClass:NSDictionary.class])
        return -1;
    NSNumber *n = p[@"Device Utilization %"];
    return [n isKindOfClass:NSNumber.class] ? [n doubleValue] / 100. : -1;
}

@implementation MotionWatch {
    ScrollCounts _counts;
    ActivityGate _gate;
    io_registry_entry_t _ws;
    io_service_t _gpu;
    uint64_t _ns;
    double _stamp;
}
- (instancetype)init {
    if ((self = [super init])) {
        _counts = counts();
        _gpu = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOAccelerator"));
        if (_gpu)
            _ws = findCompositor(_gpu);
        if (!_ws)
            _ws = findCompositor(IO_OBJECT_NULL);
        _ns = workNs(_ws);
        _stamp = CACurrentMediaTime();
    }
    return self;
}
- (void)dealloc {
    if (_ws)
        IOObjectRelease(_ws);
    if (_gpu)
        IOObjectRelease(_gpu);
}
- (BOOL)shouldDisplayIn:(NSRect)frame multiple:(BOOL)multiple {
    double now = CACurrentMediaTime();
    ScrollCounts current = counts();
    BOOL motion = current.scroll != _counts.scroll || current.drag != _counts.drag ||
                  current.rightDrag != _counts.rightDrag || current.otherDrag != _counts.otherDrag;
    _counts = current;
    if (motion && multiple)
        motion = targetMotion(frame, NSEvent.mouseLocation);
    double dt = now - _stamp;
    if (dt >= .22) {
        uint64_t ns = workNs(_ws);
        double ws = (_ns && ns >= _ns && dt < 1.5) ? (ns - _ns) / (1e9 * dt) : -1.;
        _stamp = now;
        _ns = ns;
        observePressure(&_gate, now, ws, utilization(_gpu));
    }
    return allowEffect(&_gate, now, motion);
}
@end
