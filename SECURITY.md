# Security and privacy

[中文说明](#安全与隐私) · [Download and verify](docs/Guide.md#install-v010)

## Report privately

For a suspected security or privacy issue, use **Report a vulnerability** in the repository’s [Security tab](https://github.com/hellomrbigshot/QHDSharp/security) if available. Otherwise email the public contact on the [maintainer’s GitHub profile](https://github.com/hellomrbigshot) with the subject `QHDSharp security`. If neither route is available, open a blank issue asking only for a private contact. Keep reproduction details and attachments out of public issues and PRs.

Include the affected release or commit, macOS version, impact, minimal reproduction with synthetic content and any safe workaround. Omit display UUIDs, serial numbers, credentials, complete system reports and screenshots of personal content. Report against the latest release or `main` if possible. Mention older versions if a regression is suspected. There is no separate long-term maintenance branch.

For a normal display mismatch, use the [compatibility form](https://github.com/hellomrbigshot/QHDSharp/issues/new?template=display.yml). If a download fails verification, stop before launching it. Include the asset filename, source URL and observed checksum in a private report.

## What runs on the Mac

| Component | Data and lifetime |
| --- | --- |
| [Display selection](Sources/DisplayTarget.h) | Reads native panel dimensions and current display configuration. A manual choice stores a display UUID in local user defaults. Choose **Target Display → Automatic** to clear it. |
| [Compositor](Sources/Effect.h) | A transparent, click-through panel uses private system filters. The app never reads back desktop pixels. Quit to remove the effect. |
| [Motion and GPU load](Sources/MotionWatch.m) | Checks aggregate scroll and drag counts. On multi-screen setups it checks pointer position during motion without saving coordinates. It briefly reads GPU client names to locate WindowServer and uses available GPU counters. |
| [Login item](Sources/main.m) | Optional registration with macOS. Disable **Open at Login** before deleting the app. |

The app has no telemetry, network client, keystroke logging or screen recorder. It installs no driver, display override or privileged helper. The optional source tools run separately. `make inspect` omits display names and identifiers. `make replay` renders a fixed chart and reads a GPU counter for its own process.

## Distribution

The [v0.1.0 release](https://github.com/hellomrbigshot/QHDSharp/releases/tag/v0.1.0) contains an ad hoc signed app in an unsigned DMG. It has no Developer ID signature or Apple notarization. A matching SHA-256 checksum only confirms agreement with the published file. Read [Apple’s safety guidance](https://support.apple.com/en-us/102445) before deciding whether to run it. Keep system security protections enabled. Private compositor APIs can change even in system updates within macOS 27.

## 安全与隐私

如怀疑有安全或隐私问题，优先在仓库的 [Security 页面](https://github.com/hellomrbigshot/QHDSharp/security)查找 **Report a vulnerability**。若没有此入口，请通过[维护者 GitHub 主页](https://github.com/hellomrbigshot)公开的邮箱联系，邮件标题写 `QHDSharp security`。若两个渠道都不可用，请只发一个询问私下联系方式的空白 Issue。请勿在公开 Issue 或 PR 中披露细节或附件。

请提供版本号或提交编号、系统版本、影响范围、基于测试内容的最小复现步骤以及可用的临时解决办法。隐去显示器 UUID、序列号、凭据、完整系统日志和私人画面。尽量在最新发布版或 `main` 上确认，若怀疑是回归问题，请注明旧版情况。项目没有单独的长期维护分支。普通兼容性问题请使用[显示器反馈表](https://github.com/hellomrbigshot/QHDSharp/issues/new?template=display.yml)。

应用通过系统合成器处理画面，不读回桌面像素、不录屏、不记录按键、不联网、不上传统计。程序读取屏幕配置、滚动和拖动计数、可用的 GPU 指标，并短暂读取 GPU 客户端名称以定位 WindowServer。多屏下滚动或拖动时会检查指针位置，不保存坐标。手动选屏会在本机存储显示器 UUID，切回自动选择可清除。卸载前请关闭「登录时启动」。程序不会安装显示驱动、显示器配置文件或特权辅助程序。

v0.1.0 使用临时签名，磁盘映像未签名，应用未经 Apple 公证。校验值只用于确认文件一致性。请先阅读[安装与校验说明](docs/Guide.zh-CN.md#安装-v010)，保留系统安全防护。校验失败请停止安装，私下提供文件名、来源网址和实际校验值。系统更新可能影响私有接口。
