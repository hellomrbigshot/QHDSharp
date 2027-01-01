# How much sharper, at what GPU cost?

[简体中文](README.zh-CN.md) · [Back to QHDSharp](../../README.md) · [Filter design](../Design.md)

The adaptive prototype added a little contrast to stationary text. In a separate GPU test, it cost about **13% more than leaving sharpening off** and used **60% less GPU time than the earlier always-on prototype**. This is a small controlled comparison on one Apple M6 Mac. It does not predict desktop GPU utilization, battery life or frame rate.

## What changed on screen?

<img src="comparison.png" width="896" alt="Simulated downscaling of the same 13 pt and 11 pt text with sharpening off and on.">

Read the small Latin digits and the gaps in the Chinese characters. Browser zoom changes the appearance. Compare the [original](sources/base.png), [older filter](sources/legacy.png) and [adaptive filter at rest](sources/final.png) at their original dimensions.

| Measured on the test chart | Off | Legacy always-on | Adaptive at rest |
| --- | ---: | ---: | ---: |
| Text edge contrast gain · Lanczos | baseline | +1.435% | +2.097% |
| Text edge contrast gain · area average | baseline | +2.278% | +3.476% |
| Extra gray step overshoot · Lanczos | 0 | 0 | 0 |
| Extra gray step overshoot · area average | 0 | 4 | 7 |
| Largest flat patch shift · either simulation | 0 | 1 | 1 |

The last three rows use 8-bit gray levels. The stronger filter can add halos. The real display may use another resampling kernel. These measurements describe digital edge contrast on this pattern. They cannot tell us how much sharper text looks to a person.

The three synthetic AppKit charts were captured at 1440 × 960 with 2× backing. We reduced them to 960 × 640 in sRGB to simulate the ratio from 3840 × 2160 to 2560 × 1440. The preview uses Lanczos and repeats each sample in a 2 × 2 block. The script measures Chinese and Latin text at 11, 13, 15 and 17 pt on dark and light backgrounds. It selects adjacent pixel pairs with baseline differences of at least 40/255, then compares summed contrast in the original direction. The same pairs are used for every variant of a given filter.

## Where the GPU time went

<img src="gpu.svg" width="896" alt="Mean offscreen GPU time in milliseconds. Off 219.62, legacy 622.44, adaptive 248.13.">

| Scene · mean GPU time in ms | Off | Legacy always-on | Adaptive |
| --- | ---: | ---: | ---: |
| Idle with blinking caret | 1.16 | 1.88 | 1.63 |
| Scrolling | 144.05 | 499.04 | 157.93 |
| Dragging a window | 71.73 | 117.79 | 76.94 |
| Two rests including filter recovery | 2.67 | 3.73 | 11.64 |
| **Full replay** | **219.62** | **622.44** | **248.13** |
| Range over three runs | 211.05–225.71 | 534.50–674.69 | 241.75–252.53 |

The adaptive version uses a different two-layer filter and hides it during motion. Both changes contribute to the result. The effect remained active for the first 9 of 120 frames in each motion segment. Turning it back on required extra rendering during the rests.

Each configuration ran three times. After 15 warm-up frames, an offscreen Core Animation renderer drew a 3840 × 2160 Metal texture for five phases of 120 logical frames each. The sequence was idle, scroll, rest, drag, rest. Synthetic motion flags drove the pause policy. Unchanged frames skipped drawing. We summed Metal GPU time for the test process, including counter updates on unchanged frames. Totals use unrounded values. No real desktop gestures were generated.

The results come from the single-display prototypes that informed QHDSharp. They omit other WindowServer work and the overhead of monitoring a live desktop. Multi-display performance remains unmeasured.

## Check the numbers

From the repository root on macOS, run the following commands.

```sh
swift docs/comparison/rebuild.swift
make scores
python3 docs/comparison/summarize.py
```

The first two commands rebuild the preview and recompute [chart scores](scores.csv) from the bundled images. System fonts and Core Image versions can affect the results. The last command validates and summarizes [45 recorded scene totals](gpu.csv) with Python 3. It does not rerun the original GPU workload.
