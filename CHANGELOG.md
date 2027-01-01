# Changelog

[Releases and downloads](https://github.com/hellomrbigshot/QHDSharp/releases) · [Compare main with v0.1.0](https://github.com/hellomrbigshot/QHDSharp/compare/v0.1.0...main)

## Unreleased

These changes are in the source tree. The v0.1.0 download is unchanged.

- `make inspect` explains why a display was skipped and suggests a next step. The tool and the app share the same selection rules.
- `make preview` creates a portable bilingual HTML comparison from the same chart used in the README.
- `make replay` runs the offscreen GPU comparison on compatible hardware. The [report](docs/comparison/README.md) includes a second recording and its limitations.
- `make lint` checks documentation and translations. `make check` also builds the tools and verifies packaged resources, recorded benchmark data and app signatures.
- Added bilingual setup, troubleshooting, design and contribution guides, plus issue forms and private reporting instructions.

当前源码新增只读选屏诊断、离线画质对比页、离屏 GPU 回放、文档和本地化检查。补全中英文安装、排查、原理与贡献指南。已发布的 v0.1.0 安装包保持不变。

## [0.1.0](https://github.com/hellomrbigshot/QHDSharp/releases/tag/v0.1.0) · 2027-01-01

- First public DMG for Apple silicon Macs on macOS 27. Ad hoc app signature, no Developer ID or Apple notarization.
- Menu bar control for a scaled HiDPI external 2560 × 1440 display, manual selection, pause, resume and optional launch at login.
- Adaptive pauses during scroll, drag, GPU pressure, sleep, Low Power Mode and thermal protection.
- [Text samples and GPU measurements](docs/comparison/README.md) with source data and synthetic display tests.

首个公开 DMG 版本，面向 macOS 27 和 Apple 芯片 Mac。支持外接 2K 屏缩放 HiDPI 锐化、手动选屏、暂停恢复、登录时启动和自动负载保护。应用使用临时签名，未经 Apple 公证。
