# QHDSharp

QHDSharp 是一款菜单栏小工具，让 Mac 外接 2K 屏上的小字更清楚，保留原有的 HiDPI 字号。滚动、拖窗时自动暂停，旁边的 4K 屏不受影响。适用于 Apple 芯片的 Mac，系统限 macOS 27。

**[下载 Mac 版 v0.1.0](https://github.com/hellomrbigshot/QHDSharp/releases/download/v0.1.0/QHDSharp-0.1.0-macOS-arm64-adhoc.dmg)** · [校验值与版本说明](https://github.com/hellomrbigshot/QHDSharp/releases/tag/v0.1.0) · [English](README.md) · [从源码编译](#编译和使用)

应用使用本地临时签名，无 Apple Developer ID 签名，未经 Apple 公证。macOS 可能拦截首次打开。[查看 Apple 的安全提示](https://support.apple.com/zh-cn/102445)。

1. 打开 DMG，把 **QHDSharp** 拖到 **Applications（应用程序）**。
2. 推出磁盘映像，先退出其他桌面锐化工具，再从「应用程序」打开 QHDSharp。
3. 在菜单栏找到取景框图标。打开一页小字，点「暂停增强」就能来回比较。程序不会在程序坞里显示图标。

<img src="docs/comparison/comparison.png" width="896" alt="同一段小字，左边关闭锐化，右边开启锐化。">

[放大一个「目」字看区别，顺便算算滚动时的 GPU 开销](docs/comparison/README.zh-CN.md) · [滤镜原理](docs/Design.md)

## 适用场景

需要先选好可用的 HiDPI 模式。程序依赖系统私有接口，更新 macOS 后可能失效。

以 2K 屏上看起来像 **1920 × 1080** 的 HiDPI 模式为例，macOS 会先绘制 3840 × 2160 像素，再缩小到 2560 × 1440。这个工具在缩小前略微提高边缘对比度。系统仍然执行二次缩放，工具无法实现原生分数缩放，也不会新增 HiDPI 模式。

| 桌面配置 | 程序行为 |
| --- | --- |
| 只有一块符合条件的外接 2K 屏 | 自动选择 |
| 2K 和 4K 组成扩展桌面 | 即使两块屏的绘制尺寸都是 3840 × 2160，也只增强 2K |
| 连接了多块 2K 屏 | 在菜单栏的「目标显示器」里指定一块 |
| 手动选择的屏幕断开 | 等待重连或重新选择 |
| 内建屏、镜像屏、旋转屏、无法确认面板规格的屏幕 | 跳过 |
| 原生 1 倍模式或 1280 × 720 的整数倍 HiDPI | 跳过 |

目标屏需要处于唤醒状态，画面比例为 16∶9，绘制尺寸为逻辑尺寸的 2 倍，逻辑宽度大于 1280 点且小于 2560 点。部分转接器可能无法提供面板信息，或让多块屏幕报告相同标识。无法确认目标时，增强保持关闭。

## 编译和使用

先在「显示器」中选好合适的 HiDPI 模式。在 Apple 芯片 Mac 上准备好 macOS 27 SDK、Clang、Swift、Git 和 Make。无需额外安装第三方依赖。已有源码时，可以在仓库根目录从 `make check` 开始。

```sh
git clone https://github.com/hellomrbigshot/QHDSharp.git
cd QHDSharp
make check
make inspect
```

`make check` 编译应用，运行逻辑测试并验证本地签名。`make inspect` 只读检测屏幕和图层接口，不会开启增强。检测结果包含尺寸和适用状态，省略显示器名称、序列号和 UUID。

1. 确认检测结果中出现 `eligible`，且图层接口检查通过。没有合适的显示器时，程序会保持等待。
2. 先退出其他桌面锐化工具，避免效果叠加。
3. 在访达中打开编译好的应用，或运行 `open "build/QHDSharp.app"`。
4. 点击菜单栏图标即可选屏、暂停对比或退出。「登录时启动」默认关闭，建议先把应用移到固定位置再开启。

如需移除，先在「目标显示器」中切回「自动选择」，清除本地保存的显示器选择。然后关闭「登录时启动」，退出并删除应用。程序不会安装驱动、显示器配置文件或后台辅助程序。本地构建使用临时签名，未经 Apple 公证。

## 限制和隐私

- 图片也会受到锐化影响，细节边缘可能出现光晕。对颜色要求严格时建议暂停。增强会额外使用 GPU，实际开销取决于硬件和桌面内容。
- 原型在 macOS 27.3.1 和单块 2K 屏上验证过 1920 × 1080 HiDPI。多屏选择已通过模拟测试，2K 和 4K 实体混接以及其他缩放比例仍需实机验证。
- 增强层允许鼠标点击穿透。部分全屏应用、系统界面或受保护的内容可能不受影响。
- 程序不录屏、不读取按键、不联网、不上传统计信息。像素处理由系统合成器执行。程序读取滚动和拖动的事件计数以及可用的 GPU 统计信息。为了找到 WindowServer，会临时读取 GPU 客户端名称，用完即丢弃。多屏下发生滚动或拖动时，会临时查看指针位置，判断所在屏幕，不保存坐标。
- 手动选屏只在本机保存显示器 UUID。GPU 负载属于整机指标，因此其他屏幕上的高负载也可能让 2K 屏暂时停止增强。

## 分享兼容性结果

欢迎[反馈你的显示器或扩展坞使用情况](https://github.com/hellomrbigshot/QHDSharp/issues/new?template=display.yml)，尤其是 2K 和 4K 实体混接的表现。

## 许可证

QHDSharp 的原创部分采用 [MIT + NO CLAUDE 许可证（MITNC-1.0）](LICENSE)，标识为 `LicenseRef-MITNC-1.0`。第 2 条将 Anthropic 及条款指定的关联方、相关系统排除在授权之外。独立用户为自身且与 Anthropic 无关的目的使用本项目时，仍可自行选择工具。详见[上游文本](https://github.com/the-shop/mitnc/blob/ae1b101db4b537710ae8634c95a265a903932d22/versions/MITNC-1.0/LICENSE)和[第三方声明](docs/Design.md#references)。
