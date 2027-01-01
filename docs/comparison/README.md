# A closer look at one character on a 1440p monitor

[简体中文](README.zh-CN.md) · [Back to QHDSharp](../../README.md)

At 2560 × 1440 I kept leaning toward the screen. Switching to “looks like 1920 × 1080” fixed the size, but the strokes in small Chinese text seemed to run together. I wanted to keep the larger type and get a little of that white space back.

Look for 目 in the second line on white. It looks a bit like a ladder. The change is subtle, and even harder to spot in the word Finder and the digits next to it.

<img src="comparison.png" width="896" alt="The same 13 pt and 11 pt type with sharpening off on the left and on at the right.">

Here’s that 11 pt character enlarged one pixel at a time. The orange square sits in the middle of the first crossbar. The blue square is the pixel just below it.

<img src="glyph.svg" width="792" alt="The crossbar stays at gray level 20 while the pixel below it goes from 231 to 243.">

On a scale from 0 for black to 255 for white, the crossbar stayed at 20. **The gap got brighter**, going from 231 to 243. Across the white part of this chart, edge contrast rose 2.45% for Chinese text and 1.41% for Latin letters and numbers.

There’s a reason to stop there. In a second downsampling test, the filter already overshot a gray step by seven levels. That can look like a faint rim along an edge. For photo work, use Pause in the menu bar.

**Try the comparison offline.** From the current checkout, run `make preview` and open `build/QHDSharp-preview.html` in a browser. Use the arrow keys to switch between the same pixels at the same position. The file works on its own, with no app installation or network connection.

## Why sharpening stops when you scroll

The first prototype sharpened every frame. I switched it on and off and took [28 GPU readings per setting](early-prototype.csv). Average device utilization went from 21.6% to 43.1%. Other apps were running, too. To find out where the time went, I replayed the same scroll and window drag with three different setups.

<img src="gpu.svg" width="792" alt="Mean GPU time in an offscreen replay. Off 219.62 ms, always on 622.44 ms, adaptive 248.13 ms.">

| GPU time in one replay | Off | Original, always on | Adaptive |
| --- | ---: | ---: | ---: |
| Idle with blinking caret | 1.16 ms | 1.88 ms | 1.63 ms |
| Scroll | 144.05 ms | 499.04 ms | 157.93 ms |
| Window drag | 71.73 ms | 117.79 ms | 76.94 ms |
| Two pauses | 2.67 ms | 3.73 ms | 11.64 ms |
| **Total** | **219.62 ms** | **622.44 ms** | **248.13 ms** |

Scrolling alone went from 499 to 158 ms. The tradeoff shows up in the last two pauses. Bringing the filter back takes a redraw, which cost about 9 ms extra over those two pauses compared with leaving it off. Today the text sharpens roughly half a second after you stop scrolling. It can take longer if the GPU is busy.

Over the whole replay, adaptive sharpening used about 60% less GPU time than the original and 13% more than leaving it off. Those milliseconds belong to one process rendering offscreen. **We still don’t know what the new version will cost on your desktop.** The 21.6% and 43.1% readings came from the original prototype only.

<details>
<summary>Test setup, source charts and commands</summary>

The tests ran on one Apple M6 Mac. The [unfiltered](sources/base.png), [original](sources/legacy.png) and [adaptive at rest](sources/final.png) charts are synthetic AppKit text, not photographs of a monitor. The preview uses Lanczos to reduce each 1440 × 960 chart to 960 × 640, matching the ratio from 3840 × 2160 to 2560 × 1440. The two samples in the close-up are at (118, 303) and (118, 304) from the top left.

The [scoring script](score.swift) selects adjacent pixel pairs in the unfiltered image with a difference of at least 40 gray levels. It compares summed contrast along the original direction at those same locations. The overall figures cover 11, 13, 15 and 17 pt text on black and white. These are two simulations. A monitor may use another filter.

| [Text edge contrast gain](scores.csv) | Original | Adaptive at rest | Extra overshoot with adaptive |
| --- | ---: | ---: | ---: |
| Lanczos | 1.44% | 2.10% | 0 levels |
| Area average | 2.28% | 3.48% | 7 levels |

The replay rendered a 3840 × 2160 Metal texture. After 15 warm-up frames, it ran five phases of 120 logical frames each, in the order idle, scroll, rest, drag, rest. Synthetic motion flags triggered the pause. The first 9 frames of each motion segment still had sharpening. Both the filter and the pause policy changed between prototypes. Full replay ranges over three runs each were 211–226, 535–675 and 242–253 ms respectively. The table uses unrounded data for its totals.

From the repository root, the first two commands rebuild the text examples and rescore the charts. The third summarizes [45 recorded scene totals](gpu.csv) without rerunning the workload.

```sh
swift docs/comparison/rebuild.swift
make scores
python3 docs/comparison/summarize.py
```

</details>

## Run a fresh GPU replay

Use the current source on an Apple silicon Mac running macOS 27 with the macOS 27 SDK and Python 3. The [replay tool](../../Scripts/Replay.m) renders the bundled test chart into an offscreen Metal texture. It needs no attached QHD panel. It does use the GPU for about a minute, so let other graphics work finish first.

```sh
make replay
```

The tool runs each configuration three times, rotating the order on each pass. It writes 45 scene totals to `build/replay.csv` after validation. Its only image input is [base.png](sources/base.png). It creates no windows, captures no desktop pixels and generates no input events. The adaptive pass uses the app’s current filter and motion delay with simulated input at a nominal 120 Hz. It leaves system load detection out of the experiment. The legacy pass uses the older filter and keeps it on.

The original experiment sampled a cumulative counter every frame. This version takes the difference at scene boundaries. Both sum Metal time reported by the first GPU driver client matching the benchmark process, including synchronization work. The counter may omit work on other clients. The CSV’s `active_frames` counts logical ticks with sharpening enabled. Actual draw calls can be fewer when nothing changes. The numbers vary with hardware, driver, temperature, scheduling and background work. On a [second run of the published workload](replay-example.csv) on the same Mac, the means were 206.01 ms off, 663.01 ms always on and 247.81 ms adaptive. The overhead relative to off moved from 13% to 20%. Compare configurations **within the same run**.

```sh
python3 docs/comparison/summarize.py                       # original recording
python3 docs/comparison/summarize.py docs/comparison/replay-example.csv
python3 docs/comparison/summarize.py build/replay.csv      # your latest successful run
```

If the tool cannot access Metal, the layer APIs or per-process GPU counters, it stops. A failed run leaves any previous `build/replay.csv` in place. The two checked-in CSVs still work offline. The validator expects 120 active frames per scene for the legacy filter and 120, 9, 61, 9, 61 for the current adaptive schedule. Revisit those expectations if changing the motion policy.
