<p align="center">
  <img src="docs/assets/icon.png" width="96" height="96" alt="">
</p>
<h1 align="center">QHDSharp</h1>
<p align="center"><strong>让 Mac 外接 2K 屏上的小字更清楚，保留你习惯的字号和桌面大小。</strong></p>
<p align="center">
  <a href="README.md">English</a> ·
  <a href="docs/Guide.zh-CN.md">安装与排查</a> ·
  <a href="docs/comparison/README.zh-CN.md">画质与 GPU 实测</a> ·
  <a href="CONTRIBUTING.zh-CN.md">参与贡献</a>
</p>
<p align="center">
  <a href="https://github.com/hellomrbigshot/QHDSharp/actions/workflows/check.yml"><img src="https://github.com/hellomrbigshot/QHDSharp/actions/workflows/check.yml/badge.svg?branch=main" alt="主分支编译与测试"></a>
  <a href="https://github.com/hellomrbigshot/QHDSharp/releases/latest"><img src="https://img.shields.io/github/v/release/hellomrbigshot/QHDSharp?label=macOS" alt="最新 macOS 版本"></a>
</p>

把外接 2K 屏调到「看起来像 1920 × 1080」，字号终于合适了，细小的笔画却有点发虚。QHDSharp 是一款菜单栏工具，能在你停下来阅读时略微增加边缘反差。滚动、拖动窗口时自动暂停，松手约半秒后恢复。

**[下载 Mac 版 v0.1.0 · 2.4 MiB](https://github.com/hellomrbigshot/QHDSharp/releases/download/v0.1.0/QHDSharp-0.1.0-macOS-arm64-adhoc.dmg)** · [校验值与版本说明](https://github.com/hellomrbigshot/QHDSharp/releases/tag/v0.1.0) · [从源码编译](#从源码编译)

**需要 Apple 芯片的 Mac、macOS 27.x，以及已启用缩放 HiDPI 的外接 2560 × 1440 屏幕。** 安装包内的应用使用临时签名，未经 Apple 公证。[查看校验方法和首次启动注意事项](docs/Guide.zh-CN.md#安装-v010)。

[<img src="docs/comparison/comparison.png" width="896" alt="同一段 13 磅和 11 磅文字的缩放模拟，上方白底，下方黑底，左边关闭锐化，右边开启锐化。">](docs/comparison/README.zh-CN.md)

看白底第二行**「目」字的间隙**。变化很细微，两边都用[同一张测试图](docs/comparison/sources/base.png)模拟缩小过程。[放大一个字看区别，再看 GPU 开销](docs/comparison/README.zh-CN.md)。

## 一分钟上手

1. 在「系统设置 → 显示器」里确认 2K 屏使用的是缩放 HiDPI。同样写着 1920 × 1080，也可能是 1 倍模式。QHDSharp 不会更改分辨率或新增显示模式。
2. 打开 DMG，把 **QHDSharp** 拖入「应用程序」，推出磁盘映像。先退出其他桌面锐化工具，再从「应用程序」打开 QHDSharp。
3. 点击菜单栏的取景框或圆形暂停图标。应用没有程序坞图标。看一下菜单顶部的状态，按提示在「目标显示器」里选屏。
4. 把文字窗口放在 2K 屏上，停止滚动。保持窗口位置和缩放比例不变，在「暂停增强」和「恢复增强」之间切换。退出应用即可撤掉效果。

**没看出变化？** [按菜单提示排查](docs/Guide.zh-CN.md#看懂菜单状态) · [检查显示模式](docs/Guide.zh-CN.md#先看显示模式) · [卸载方法](docs/Guide.zh-CN.md#卸载-qhdsharp)

## 哪些屏幕能用

| 屏幕配置 | 预期行为 | 验证情况 |
| --- | --- | --- |
| 一块外接 2K 屏，1920 × 1080 HiDPI | 自动选择。系统先绘制 3840 × 2160，再缩至 2560 × 1440。 | 原型在 macOS 27.3.1 上用一块实体屏测过 |
| 2K 和 4K 扩展桌面 | 即使两块屏都显示为 1080p，也只选择 2K 屏。 | 模拟布局测试 |
| 检测到多块 2K 屏 | 手动指定一块。断开已选屏幕后等待重连。 | 模拟布局测试 |
| 内建、镜像、旋转、1 倍模式或 1280 × 720 HiDPI | 跳过。面板尺寸无法确认时也保持关闭。 | 选屏规则 |

目标屏需要处于唤醒状态，未旋转，桌面比例为 16∶9，按 2 倍绘制，逻辑宽度大于 1280 点且小于 2560 点。程序用到系统私有接口，macOS 更新后可能失效。[了解选屏规则和滤镜原理](docs/Design.zh-CN.md)。

## 使用取舍和隐私

- **画面**　锐化也会影响图片和视频，细节边缘可能出现亮圈。修图和校色时建议暂停。部分全屏应用或受保护内容可能不受影响。
- **功耗**　锐化会增加 GPU 开销。持续高负载、低电量模式或散热保护期间，程序会暂停增强。另一块屏幕的高负载也可能让恢复时间变长。[在自己的 Mac 上重跑离屏测试](docs/comparison/README.zh-CN.md#在自己的-mac-上重跑-gpu-测试)。
- **隐私**　应用不录屏、不记录按键、不收集使用统计、不联网。它检查滚动和拖动计数、GPU 统计，短暂读取 GPU 客户端名称，多屏时在滚动或拖动期间判断指针位置。手动选屏会在本机保存显示器 UUID。[数据使用和安全反馈](SECURITY.md)。

## 从源码编译

在 Apple 芯片 Mac 上准备 macOS 27 SDK、Clang、Swift、Git、Make 和 Python 3。构建只用系统框架和 Python 标准库，无需安装第三方包或购买签名证书。

```sh
git clone https://github.com/hellomrbigshot/QHDSharp.git
cd QHDSharp
make check
make inspect
```

`make check` 会编译并临时签名，构建辅助工具，检查选屏和暂停逻辑、文档链接、翻译与应用资源。`make inspect` 是只读检测。留意屏幕行是否标有 `eligible`，图层接口是否检查通过。[如何解读结果](docs/Guide.zh-CN.md#检测显示器)。准备好后运行 `open build/QHDSharp.app`。

只想先看效果？有 Make 和 Python 3 就可以运行 `make preview`，用浏览器打开 `build/QHDSharp-preview.html`，在同一个位置切换前后画面，无需启动应用。

## 帮忙验证一套新配置

目前最需要的是**一块实体 2K 屏和一块实体 4K 屏混接**的反馈。两块屏各放一个文字窗口，切换增强开关，再拔插一次 2K 屏，观察两边的变化。无论能否正常使用，都欢迎[分享结果](https://github.com/hellomrbigshot/QHDSharp/issues/new?template=display.yml)。如果这个小工具让你继续用上了喜欢的显示器，欢迎点一个 Star，让更多遇到同样问题的人找到它。

[贡献指南](CONTRIBUTING.zh-CN.md) · [更新日志](CHANGELOG.md) · [打包发布](docs/Distribution.md) · [社区规范](CODE_OF_CONDUCT.md) · [安全反馈](SECURITY.md)

## 许可证

QHDSharp 的原创部分采用 [MIT + NO CLAUDE 许可证（MITNC-1.0）](LICENSE)，标识为 `LicenseRef-MITNC-1.0`。第 2 条将 Anthropic 及条款指定的关联方、相关系统排除在授权之外。独立用户为自身且与 Anthropic 无关的目的使用本项目时，仍可自行选择工具。详见[上游文本](https://github.com/the-shop/mitnc/blob/ae1b101db4b537710ae8634c95a265a903932d22/versions/MITNC-1.0/LICENSE)和[第三方声明](docs/Design.zh-CN.md#参考资料)。
