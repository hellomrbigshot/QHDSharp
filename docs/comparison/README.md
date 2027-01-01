# Reading the comparison

[English overview](../../README.md) · [简体中文](../../README.zh-CN.md)

<img src="comparison.png" width="896" alt="Standard HiDPI and HiDPI Edge on identical light and dark text charts.">

The two 1440 × 960 inputs are [unfiltered](sources/base.png) and [filtered](sources/final.png) captures of the same synthetic AppKit chart at 2×. They came from a prototype using the same filter settings. They contain no personal desktop content.

Run these commands at the repository root on macOS.

```sh
swift docs/comparison/rebuild.swift
make scores
```

The preview applies the same Core Image Lanczos filter in sRGB to both inputs, giving 960 × 640 images. This simulates the 3840 × 2160 to 2560 × 1440 reduction. Each cropped sample is copied into a 2 × 2 block for comparison. The preview shows 13 pt and 11 pt text. Browser scaling can soften the difference.

## Measuring the charts

The scoring script checks 11, 13, 15 and 17 pt text on dark and light backgrounds. For adjacent horizontal and vertical pixels whose baseline difference is at least 40 out of 255, it compares the summed contrast in the original direction. It also checks gray step overshoot and shifts in flat patches. The two simulations use different reduction filters.

| Reduction | Baseline edge pairs | Change in edge contrast | Extra overshoot on gray steps (8-bit levels) | Max flat patch shift (8-bit levels) |
| --- | ---: | ---: | ---: | ---: |
| Lanczos | 42,239 | +2.097% | 0 | 1 |
| Area average | 41,986 | +3.476% | 7 | 1 |

These numbers describe these charts only. The area average result illustrates a tradeoff between contrast and halos. The real display pipeline can use another kernel. The numbers do not measure perceived sharpness, panel output or GPU utilization. System fonts and Core Image versions can also affect the results.

## 中文说明

两张输入图只包含合成图案，来自使用同一套滤镜参数的原型。脚本用相同的 Lanczos 算法把两张图缩小至原来的三分之二，再截取相同区域，逐像素放大展示。运行上面的两条命令可以重新生成对照图并计算指标，全程无需录屏。

表格统计 11、13、15 和 17 磅中英文文字在黑白背景上的边缘对比度变化。两种模拟分别得到约 2.1% 和 3.5% 的增幅。面积平均算法下，灰阶边缘的额外过冲达到 7 个灰度级，意味着可能出现光晕。这些数字仅描述测试图，无法换算成肉眼清晰度或实际屏幕的提升百分比。
