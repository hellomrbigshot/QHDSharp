// Opt-in offscreen benchmark. Only the bundled test chart is rendered.
// Keep the legacy filter here so the app never links the old implementation.
#import "Adaptive.h"
#import "Effect.h"
#import <ImageIO/ImageIO.h>
#import <Metal/Metal.h>
#import <unistd.h>

typedef NS_ENUM(int, Variant) { Off, Legacy, Adaptive };
static const char *variants[] = {"off", "legacy", "adaptive"};
static const char *scenes[] = {"idle", "scroll", "post_scroll", "drag", "post_drag"};
enum { Warmup = 15, Frames = 120, Scenes = 5 };

static void addLegacy(CALayer *parent) {
    CALayer *group = [CALayer layer];
    group.frame = parent.bounds;
    group.contentsScale = 2;
    CALayer *source = sampleLayer(group.bounds, 1, YES, @[ tone(1, 0) ]);
    CALayer *low = sampleLayer(group.bounds, .5, NO, @[ soften(.40), tone(-1, 1) ]);
    low.opacity = .22 / 1.44;
    [group addSublayer:source];
    [group addSublayer:low];
    group.filters = @[ tone(1.44, -.22) ];
    [parent addSublayer:group];
}

// Only use this process's own Metal client. Never substitute a device-wide
// statistic if these driver-specific counters disappear.
static io_service_t ourClient(void) {
    io_iterator_t it = 0;
    if (IORegistryCreateIterator(kIOMainPortDefault, kIOServicePlane, kIORegistryIterateRecursively,
                                 &it) != KERN_SUCCESS)
        return 0;
    NSString *prefix = [NSString stringWithFormat:@"pid %d, ", getpid()];
    io_service_t node;
    while ((node = IOIteratorNext(it))) {
        if (IOObjectConformsTo(node, "AGXDeviceUserClient")) {
            id owner = CFBridgingRelease(IORegistryEntryCreateCFProperty(
                node, CFSTR("IOUserClientCreator"), kCFAllocatorDefault, 0));
            if ([owner isKindOfClass:NSString.class] && [owner hasPrefix:prefix])
                break;
        }
        IOObjectRelease(node);
    }
    IOObjectRelease(it);
    return node;
}

static int64_t gpuTime(io_service_t client) {
    id usage = CFBridgingRelease(
        IORegistryEntryCreateCFProperty(client, CFSTR("AppUsage"), kCFAllocatorDefault, 0));
    if (![usage isKindOfClass:NSArray.class])
        return -1;
    int64_t total = 0;
    for (id d in usage) {
        if ([d isKindOfClass:NSDictionary.class] && [d[@"API"] isEqual:@"Metal"] &&
            [d[@"accumulatedGPUTime"] isKindOfClass:NSNumber.class])
            total += [d[@"accumulatedGPUTime"] longLongValue];
    }
    return total > 0 ? total : -1;
}

static CALayer *child(CALayer *parent, CGRect frame, CGImageRef image) {
    CALayer *layer = [CALayer layer];
    layer.frame = frame;
    if (image) {
        layer.contents = (__bridge id)image;
        layer.contentsScale = 2;
    }
    [parent addSublayer:layer];
    return layer;
}

// Synchronize with CARenderer on the same Metal queue before sampling.
static BOOL finishFrame(id<MTLCommandQueue> queue, id<MTLBuffer> marker) {
    id<MTLCommandBuffer> command = [queue commandBuffer];
    id<MTLBlitCommandEncoder> blit = [command blitCommandEncoder];
    [blit fillBuffer:marker range:NSMakeRange(0, 256) value:1];
    [blit endEncoding];
    [command commit];
    [command waitUntilCompleted];
    return command.status == MTLCommandBufferStatusCompleted;
}

static BOOL replay(Variant variant, int repetition, CGImageRef chart, id<MTLTexture> texture,
                   id<MTLCommandQueue> queue, id<MTLBuffer> marker, io_service_t client) {
    CARenderer *renderer = [CARenderer rendererWithMTLTexture:texture
                                                      options:@{kCARendererMetalCommandQueue : queue}];
    if (!renderer)
        return NO;
    renderer.bounds = CGRectMake(0, 0, 3840, 2160);
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    CALayer *canvas = [CALayer layer];
    canvas.frame = renderer.bounds;
    canvas.sublayerTransform = CATransform3DMakeScale(2, 2, 1);
    CALayer *root = child(canvas, CGRectMake(960, 540, 1920, 1080), NULL);
    root.contentsScale = 2;
    root.masksToBounds = YES;
    CALayer *page = child(root, root.bounds, NULL);
    for (int x = 0; x < 3; x++)
        for (int y = -1; y < 4; y++)
            child(page, CGRectMake(720 * x, 480 * y, 720, 480), chart);
    CALayer *moving = child(root, CGRectMake(900, 370, 490, 320), chart);
    CALayer *caret = child(root, CGRectMake(1522, 150, 1, 18), NULL);
    caret.backgroundColor = NSColor.redColor.CGColor;
    CALayer *fx = nil;
    if (variant != Off) {
        fx = child(root, root.bounds, NULL);
        fx.contentsScale = 2;
        if (variant == Legacy)
            addLegacy(fx);
        else
            addEdge(fx);
    }
    renderer.layer = canvas;
    [CATransaction commit];
    [CATransaction flush];

    ActivityGate gate = {0};
    int64_t last = 0;
    int active = 0;
    for (int i = -Warmup; i < Scenes * Frames; i++) {
        @autoreleasepool {
            int scene = i < 0 ? -1 : i / Frames, index = i % Frames;
            if (i == 0) {
                last = gpuTime(client);
                if (last < 0)
                    return NO;
            }
            double start = CACurrentMediaTime();
            if (i >= 0) {
                [CATransaction begin];
                [CATransaction setDisableActions:YES];
                if (scene == 1)
                    page.position = CGPointMake(960, 540 + index * 2);
                if (scene == 3)
                    moving.position = CGPointMake(1145 + index * 2, 530);
                if (scene % 2 == 0 && index % 60 == 0)
                    caret.hidden = !caret.hidden;
                // Nominal 120 Hz. Poll every ten ticks, without input events
                // or system-wide pressure signals in the synthetic workload.
                if (variant == Adaptive && i % 10 == 9) {
                    BOOL show = allowEffect(&gate, i / 120., scene == 1 || scene == 3);
                    if (show == fx.hidden)
                        fx.hidden = !show;
                }
                [CATransaction commit];
                [CATransaction flush];
                active += fx && !fx.hidden;
            }
            [renderer beginFrameAtTime:CACurrentMediaTime() timeStamp:NULL];
            if (i < 0 || scene == 1)
                [renderer addUpdateRect:renderer.bounds];
            BOOL redraw = !CGRectIsEmpty(renderer.updateBounds);
            if (redraw)
                [renderer render];
            [renderer endFrame];
            if (redraw && !finishFrame(queue, marker))
                return NO;
            // Sum successive differences by sampling at scene boundaries.
            if (index == Frames - 1) {
                int64_t value = gpuTime(client);
                if (value <= last)
                    return NO;
                printf("%s,%d,%s,%lld,%d\n", variants[variant], repetition, scenes[scene],
                       (long long)(value - last), active);
                last = value;
                active = 0;
            }
            double delay = 1. / 120. - (CACurrentMediaTime() - start);
            if (delay > 0)
                usleep((unsigned)(delay * 1e6));
        }
    }
    renderer.layer = nil;
    return YES;
}

static BOOL run(CGImageRef chart) {
    if (!supportsEffect())
        return NO;
    id<MTLDevice> device = MTLCreateSystemDefaultDevice();
    id<MTLCommandQueue> queue = [device newCommandQueue];
    id<MTLBuffer> marker = [device newBufferWithLength:256 options:MTLResourceStorageModeShared];
    MTLTextureDescriptor *desc =
        [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatBGRA8Unorm
                                                           width:3840
                                                          height:2160
                                                       mipmapped:NO];
    desc.usage = MTLTextureUsageShaderRead | MTLTextureUsageShaderWrite | MTLTextureUsageRenderTarget;
    desc.storageMode = MTLStorageModeShared;
    id<MTLTexture> texture = [device newTextureWithDescriptor:desc];
    if (!queue || !texture || !marker)
        return NO;
    io_service_t client = ourClient();
    if (!client)
        return NO;
    // Rotate the order on each repetition, as in the published experiment.
    const Variant order[] = {Adaptive, Legacy, Off};
    @try {
        puts("variant,repetition,scene,gpu_ns,active_frames");
        for (int i = 0; i < 9; i++) {
            @autoreleasepool {
                Variant v = order[(i + i / 3) % 3];
                fprintf(stderr, "Replay %d/9 · %s\n", i + 1, variants[v]);
                if (!replay(v, i / 3 + 1, chart, texture, queue, marker, client))
                    return NO;
            }
        }
    } @finally {
        IOObjectRelease(client);
    }
    return YES;
}

int main(void) {
    @autoreleasepool {
        NSURL *url = [NSURL fileURLWithPath:@"docs/comparison/sources/base.png"];
        CGImageSourceRef source = CGImageSourceCreateWithURL((__bridge CFURLRef)url, NULL);
        CGImageRef chart = source ? CGImageSourceCreateImageAtIndex(source, 0, NULL) : NULL;
        if (source)
            CFRelease(source);
        if (!chart || CGImageGetWidth(chart) != 1440 || CGImageGetHeight(chart) != 960) {
            if (chart)
                CGImageRelease(chart);
            fputs("Expected the 1440 × 960 test chart. Run make replay at the repository root.\n",
                  stderr);
            return 2;
        }
        BOOL ok = NO;
        @try {
            ok = run(chart);
        } @catch (NSException *exception) {
            fputs("Offscreen layer setup or rendering failed.\n", stderr);
        }
        CGImageRelease(chart);
        if (!ok)
            fputs("Replay incomplete. Requires macOS 27, Metal and per-process GPU time counters.\n",
                  stderr);
        return ok ? 0 : 1;
    }
}
