# 参与 QHDSharp

[English](CONTRIBUTING.md) · [项目首页](README.zh-CN.md) · [使用指南](docs/Guide.zh-CN.md) · [设计原理](docs/Design.zh-CN.md)

欢迎使用中文或英文交流。项目专注于改善 Apple 芯片 Mac 外接 2560 × 1440 屏、已启用缩放 HiDPI 时小字发虚的问题。改动应保留用户原来的显示模式和界面大小。

## 不写代码也能帮忙

- **试一套实体设备。** 即使一切正常，也欢迎[分享显示器兼容情况](https://github.com/hellomrbigshot/QHDSharp/issues/new?template=display.yml)。目前尤其需要 2K 和 4K 混接、扩展坞、两块同型号 2K 屏的反馈。
- **报告程序或构建问题。** [提交错误报告](https://github.com/hellomrbigshot/QHDSharp/issues/new?template=bug.yml)，附上最短复现步骤、菜单提示、版本号或提交编号。疑似安全问题请走[私下反馈流程](SECURITY.md)。
- **改进说明。** 指出卡在哪一步、预期和实际看到的现象。只改一种语言也欢迎，需要协助翻译时在 PR 里说明即可。
- **提出新功能。** [说明遇到的问题和可以验证的预期结果](https://github.com/hellomrbigshot/QHDSharp/issues/new?template=feature.yml)。涉及新屏幕类型、权限、依赖或私有接口调整的大改动，建议先讨论。

请勿公开序列号、显示器 UUID、账号名、私人桌面内容或完整系统报告。请阅读[社区规范](CODE_OF_CONDUCT.md)。

## 在本地编译

在 macOS 27.x 的 Apple 芯片 Mac 上准备 Git、Make、Clang、Swift、Python 3 和 macOS 27 SDK。Apple 工具可通过 Xcode 或 Command Line Tools 安装。运行 `xcrun --sdk macosx --show-sdk-version` 查看当前 SDK。若输出为旧版，请选择带有 27 SDK 的工具链。应用只依赖系统框架。

先在 GitHub 上 Fork 本项目。把下面的 `YOUR-USERNAME` 换成你的 GitHub 用户名，再克隆自己的仓库。

```sh
git clone https://github.com/YOUR-USERNAME/QHDSharp.git
cd QHDSharp
git remote add upstream https://github.com/hellomrbigshot/QHDSharp.git
git switch -c fix/describe-the-change
make check
```

构建产物为临时签名的 `build/QHDSharp.app`。运行自动检查无需连接 2K 屏，也无需 Developer ID。要实际体验，先退出正在运行的版本和其他桌面锐化工具，运行 `make inspect`，再执行 `open build/QHDSharp.app`。临时构建请保持「登录时启动」关闭。[如何解读检测结果](docs/Guide.zh-CN.md#检测显示器)。

## 根据改动选择测试

| 改动 | 代码入口 | 验证方法 |
| --- | --- | --- |
| 文档、链接、菜单文案 | [英文](Resources/en.lproj/Localizable.strings)、[简体中文](Resources/zh-Hans.lproj/Localizable.strings) | `make lint` 检查本地链接、锚点、翻译键和格式参数，外部链接请单独确认。 |
| 面板识别和选屏 | [DisplayTarget.h](Sources/DisplayTarget.h)、[Inspect.m](Scripts/Inspect.m) | 在 [PolicyTests.m](Tests/PolicyTests.m) 添加模拟输入，运行 `make test`。新增诊断代码时同步更新两份指南。 |
| 滚动与负载阈值 | [Adaptive.h](Sources/Adaptive.h)、[MotionWatch.m](Sources/MotionWatch.m) | 覆盖阈值边界、采样迟到或缺失、恢复过程，运行 `make test`。 |
| 菜单、功耗、休眠和增强层位置 | [main.m](Sources/main.m) | 运行 `make check`，条件允许时按下方步骤验证实体设备。 |
| 滤镜 | [Effect.h](Sources/Effect.h) | 固定内容观察静止效果和亮边，条件允许时运行 [GPU 回放](docs/comparison/README.zh-CN.md#在自己的-mac-上重跑-gpu-测试)。 |
| 分发 | [bundle.sh](Scripts/bundle.sh)、[dmg.sh](Scripts/dmg.sh) | `make dmg` 会检查打包后的副本。详见[打包指南](docs/Distribution.md)。 |

`make scores` 只重新测量**仓库中已有的三张图片**。修改滤镜后，请提供新采集的可比样张并说明采集方法，保留原图以便复核。可选的 `make replay` 会离屏运行当前滤镜。除非在记录新的实验结果，否则请把生成的 CSV 留在 `build/` 里。

## 实机测试清单

用相同缩放比例的测试文字窗口，记下应用版本、Mac 芯片、系统版本、面板原生分辨率、连接方式、刷新率和当前 HiDPI 尺寸。没有对应设备可以跳过，请说明哪些场景仅做过模拟。

1. **静止和滚动。** 对比暂停与恢复。滚动页面、拖动窗口，正常负载下松手约半秒后应恢复增强。
2. **混合双屏。** 让 2K 屏和 4K 屏使用相同的逻辑尺寸并扩展桌面，确认只有 2K 屏发生变化。分别验证 2K 屏位于另一块屏左侧和右侧的情况。
3. **手动选屏。** 连接两块 2K 屏，手动选择一块再拔掉，增强应保持关闭，直到重连或主动换屏。完成后恢复「自动选择」。
4. **重新检测。** 唤醒 Mac，等 5 秒再打开菜单，确认目标、尺寸和鼠标点击穿透正常。退出后增强应消失。恢复测试时更改的显示设置。

## 提交 Pull Request

每个 PR 集中处理一个问题。Objective-C 格式沿用周边代码和 [.clang-format](.clang-format)。修改菜单文案时同步更新中英文。修复错误时增加能在旧逻辑下失败的回归测试。无法确定屏幕身份或窗口位置时应保持增强关闭。

```sh
make check
git diff --check
git status --short
```

检查差异，排除生成文件和个人信息。只提交本次修改的文件，推送到自己的 Fork，向 `main` 发起 PR。说明动机、验证过程和未覆盖的情况。CI 会运行 `make check`，不会打开增强层或采集硬件信息。

请只提交有权按[本项目许可证](LICENSE)提供的内容，保留相应的[第三方声明](docs/Design.zh-CN.md#参考资料)。不要提交凭据、开发者描述文件、应用包或磁盘映像。
