# How QHDSharp works

[Project home](../README.md) · [简体中文](Design.zh-CN.md) · [User guide](Guide.md) · [Measurements](comparison/README.md) · [Contributing](../CONTRIBUTING.md)

## Choosing a display

Two displays can share a 1920 × 1080 point desktop and a 3840 × 2160 drawing surface while using different physical panels. [DisplayTarget.h](../Sources/DisplayTarget.h) resolves the external panel through CoreDisplay and the I/O Registry. It requires native dimensions of exactly 2560 × 1440, then checks scale, mode, rotation, mirror state, frame and availability. If the driver omits the native dimensions, the display is skipped.

Automatic mode requires a single detected QHD panel. A manual choice uses the UUID supplied by Core Graphics. Duplicate IDs cannot be selected together. A dock or port change can affect the identity reported by the system. Recheck the menu after changing connections.

The app and [read-only inspector](../Scripts/Inspect.m) share a snapshot of the screen list and the same eligibility checks. A mode must be awake, active, unrotated and unmirrored. It needs a 16∶9 frame, logical dimensions strictly between 1280 × 720 and 2560 × 1440, a 2× backing scale and exactly twice as many drawing pixels along each axis. The target must not overlap any other screen. A second detected QHD panel stops automatic selection even if its mode is ineligible.

The inspector shows the first failing check for each display and ignores saved choices. For example, `[unknown-panel]` means native dimensions were unavailable. An `eligible` row may still lack `[automatic target]` due to a second QHD or overlapping frames. [Read the reason codes](Guide.md#check-your-displays).

The panel uses AppKit coordinates, including negative screen origins. It starts transparent. Before showing it, [main.m](../Sources/main.m) validates the display ID, frame and backing dimensions again. A screen reconfiguration hides it and schedules fresh checks after 0.35, 1.8 and 5 seconds. Opening the menu retries if a driver populated its data later.

## Edge contrast

[Effect.h](../Sources/Effect.h) creates a non-activating, click-through panel with two compositor backdrop layers. Let `D` be the desktop color and `B` a softened reference sampled at half scale. With gain `k = 0.45`, the idealized target is

```text
D + k × (D − B)
```

The first layer mixes an inverted reference with opacity `p = k / (1 + 2k)`. The second layer applies a full-resolution color matrix with gain `1 + 2k` and bias `−k`. Actual output depends on sampling, rounding, clipping and the system color pipeline. The app never reads back the desktop pixels.

This relies on undocumented behavior in CoreDisplay, AppKit and QuartzCore, including `CABackdropLayer` and `CAFilter`. Startup checks cover the OS major version and selected methods. They cannot guarantee a visible effect, correct colors or compositor stability. Quit if artifacts appear.

## When processing stops

[MotionWatch.m](../Sources/MotionWatch.m) checks aggregate scroll and drag counters about every 80 ms. During multi-display use the pointer location approximates the display receiving the gesture. The panel is ordered out for about 480 ms after the last detected motion on the target.

[Adaptive.h](../Sources/Adaptive.h) tracks sustained load. About every 240 ms the app samples available WindowServer Metal time and device utilization counters. Two busy samples pause the effect. Three calm samples and a cooldown are required to resume it. Repeated bursts extend the cooldown to at most 12 seconds. Missing GPU counters leave motion detection available. Low Power Mode, serious thermal pressure, sleep and inactive sessions also pause the effect.

| Signal | Rule |
| --- | --- |
| Busy | WindowServer Metal time divided by elapsed time ≥ 22.5% or device utilization ≥ 80%, twice in a row |
| Calm | Each available metric is below its threshold (9.5% and 65% respectively), three times in a row, and the cooldown has elapsed |
| Cooldown | Starts at 0.7 s. A new pause within 2.2 s of recovery increases it to at least 2.5 s, then doubles it up to 12 s. |
| Missing readings | A missing pair or a gap of at least 1.5 s breaks a streak. More than 2 s without either counter clears the load pause. |

These heuristics do not identify every animation or video. The filter can still add work while a video plays. Measuring the app process alone misses work in WindowServer.

## Checking changes

| Command | Scope |
| --- | --- |
| `make lint` | Local documentation links, headings, metadata and translations |
| `make test` | Resource syntax and deterministic policy tests |
| `make check` | Build app and tools, run tests and validate docs, recorded GPU data, resources and signature |
| `make inspect` | Read-only hardware and layer API checks on the current Mac |
| `make preview` | Package a standalone before/after viewer at `build/QHDSharp-preview.html` |
| `make scores` | Offline edge measurements on [three fixed charts](comparison/README.md) |
| `make replay` | [Optional Metal benchmark](comparison/README.md#run-a-fresh-gpu-replay), saving a validated `build/replay.csv` |
| `make package` | Locally signed app ZIP in the ignored build directory |
| `make dmg` | [Ad hoc disk image and SHA-256 checksum](Distribution.md) |
| `make notarized-dmg` | Developer ID build, requires signing and notarization credentials |

The GitHub workflow runs `make check` without opening a desktop panel. The [policy tests](../Tests/PolicyTests.m) use synthetic screen layouts, event positions and GPU samples. They cover matching QHD and 4K drawing sizes, screen order, layout changes, missing or duplicate identities, motion and pressure recovery. They cannot verify optical sharpness or hardware behavior.

For a physical test, keep a fixed text window on each of two extended displays. Compare Pause and Resume, move the QHD to either side of the 4K in the desktop layout, then test unplug, reconnect and sleep. Confirm which screen changes, check the menu after each transition, and compare idle and scrolling GPU load using the same content and refresh rate. For issue reports, include the macOS version, mode, connection type and anonymized output from `make inspect`. Omit serial numbers, UUIDs and full system reports.

## References

- [m1ddc](https://github.com/waydabber/m1ddc/tree/13d3c78010cf0d6e04cbfd5875cf55c2eaa2d5c7) informed the CoreDisplay to I/O Registry lookup. The [upstream MIT notice](m1ddc-LICENSE.txt) applies to that project.
- [WebKit's Cocoa filter implementation](https://github.com/WebKit/WebKit/blob/main/Source/WebCore/platform/graphics/ca/cocoa/PlatformCAFiltersCocoa.mm) and [MaterialView](https://github.com/OskarGroth/MaterialView) provide context for Core Animation filters and backdrop layers.

The build links system frameworks and fetches no third-party dependencies.
