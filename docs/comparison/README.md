# A closer look at one character on a 1440p monitor

[简体中文](README.zh-CN.md) · [Back to QHDSharp](../../README.md)

At 2560 × 1440 I kept leaning toward the screen. Switching to “looks like 1920 × 1080” fixed the size, but the strokes in small Chinese text seemed to run together. I wanted to keep the larger type and get a little of that white space back.

Look for 目 in the second line on white. It looks a bit like a ladder. The change is subtle, and even harder to spot in the word Finder and the digits next to it.

<img src="comparison.png" width="896" alt="The same 13 pt and 11 pt type with sharpening off on the left and on at the right.">

Here’s that 11 pt character enlarged one pixel at a time. The orange square sits in the middle of the first crossbar. The blue square is the pixel just below it.

<img src="glyph.svg" width="792" alt="The crossbar stays at gray level 20 while the pixel below it goes from 231 to 243.">

On a scale from 0 for black to 255 for white, the crossbar stayed at 20. **The gap got brighter**, going from 231 to 243. Across the white part of this chart, edge contrast rose 2.45% for Chinese text and 1.41% for Latin letters and numbers.

There’s a reason to stop there. In a second downsampling test, the filter already overshot a gray step by seven levels. That can look like a faint rim along an edge. For photo work, use Pause in the menu bar.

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
