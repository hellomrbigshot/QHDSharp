<p align="center">
  <img src="docs/assets/icon.png" width="96" height="96" alt="">
</p>
<h1 align="center">QHDSharp</h1>
<p align="center"><strong>Sharpen small text on a 1440p Mac display without changing the size of your desktop.</strong></p>
<p align="center">
  <a href="README.zh-CN.md">简体中文</a> ·
  <a href="docs/Guide.md">Setup &amp; troubleshooting</a> ·
  <a href="docs/comparison/README.md">Before &amp; after</a> ·
  <a href="CONTRIBUTING.md">Contribute</a>
</p>
<p align="center">
  <a href="https://github.com/hellomrbigshot/QHDSharp/actions/workflows/check.yml"><img src="https://github.com/hellomrbigshot/QHDSharp/actions/workflows/check.yml/badge.svg?branch=main" alt="Build and test on main"></a>
  <a href="https://github.com/hellomrbigshot/QHDSharp/releases/latest"><img src="https://img.shields.io/github/v/release/hellomrbigshot/QHDSharp?label=macOS" alt="Latest macOS release"></a>
</p>

When “looks like 1920 × 1080” makes your external QHD monitor comfortable to read but leaves fine strokes a little soft, QHDSharp adds a touch of edge contrast. It runs in the menu bar, pauses while you scroll or drag, and resumes about half a second after you stop.

**[Download v0.1.0 for Mac · 2.4 MiB](https://github.com/hellomrbigshot/QHDSharp/releases/download/v0.1.0/QHDSharp-0.1.0-macOS-arm64-adhoc.dmg)** · [Checksum and release notes](https://github.com/hellomrbigshot/QHDSharp/releases/tag/v0.1.0) · [Build from source](#build-from-source)

**Requires Apple silicon, macOS 27.x and an external 2560 × 1440 monitor already using scaled HiDPI.** The download has an ad hoc signature and no Apple notarization. [Check the download and read the first-launch caveats](docs/Guide.md#install-v010).

[<img src="docs/comparison/comparison.png" width="896" alt="Simulated HiDPI downscaling of 13 and 11 pt text on white and black. Standard on the left, QHDSharp on the right.">](docs/comparison/README.md)

Look at the gaps in **目** on the second white line. The difference is subtle. This is a downscaling simulation using the [same test chart](docs/comparison/sources/base.png) on both sides. [Zoom in on one character and explore the GPU cost](docs/comparison/README.md).

## Try it in a minute

1. In **System Settings → Displays**, confirm the QHD screen uses scaled HiDPI. A “1920 × 1080” label alone can also mean 1×. QHDSharp never changes your resolution or adds modes.
2. Open the DMG, drag **QHDSharp** into **Applications** and eject the image. Quit other sharpening overlays, then open QHDSharp from Applications.
3. Click the viewfinder or pause circle in the menu bar. There is no Dock icon. Check the status line and choose **Target Display** if asked.
4. Put a text window on the QHD screen. Stop scrolling. Switch between **Pause sharpening** and **Resume sharpening** at the same zoom level. Quit to remove the effect immediately.

**No change?** [Read the menu message](docs/Guide.md#read-the-menu) · [Check your display mode](docs/Guide.md#check-the-display-mode) · [Remove QHDSharp](docs/Guide.md#remove-qhdsharp)

## Which screens work?

| Setup | Expected behavior | Evidence |
| --- | --- | --- |
| One external QHD at 1920 × 1080 HiDPI | Automatic. macOS draws 3840 × 2160, then reduces it to 2560 × 1440. | Prototype tested on one setup running macOS 27.3.1 |
| QHD alongside a 4K display | Only the QHD is eligible, even if both desktops look like 1080p. | Simulated layouts |
| Several detected QHD panels | Choose one. If a saved screen disappears, the app waits. | Simulated layouts |
| Built-in, mirrored, rotated, 1× or 1280 × 720 HiDPI | Skipped. Unknown panel dimensions also keep the filter off. | Selection rules |

The app needs an awake, unrotated panel with a 16∶9 desktop, a 2× drawing surface and a logical width strictly between 1280 and 2560 points. Private system interfaces can change after a macOS update. [See the selection rules and layer design](docs/Design.md).

## Trade-offs and privacy

- **Image quality.** The filter also affects pictures and video. It can add bright outlines. Pause it for color work. Some full-screen or protected surfaces may bypass it.
- **Power.** Sharpening uses extra GPU time. The app pauses under sustained load, in Low Power Mode and during thermal protection. Load on another display can delay recovery. [Reproduce the offscreen benchmark](docs/comparison/README.md#run-a-fresh-gpu-replay).
- **Privacy.** No screen recording, keystroke logging, analytics or network requests. The app checks gesture counters and GPU statistics, briefly reads GPU client names and checks pointer position during motion on multi-screen setups. A manual display choice saves its UUID locally. [Data flow and reporting](SECURITY.md).

## Build from source

Use an Apple silicon Mac with the macOS 27 SDK, Clang, Swift, Git, Make and Python 3. The build uses system frameworks and the Python standard library. No package manager or signing account is required.

```sh
git clone https://github.com/hellomrbigshot/QHDSharp.git
cd QHDSharp
make check
make inspect
```

`make check` builds and signs the local app, compiles the tools and checks policy, links, translations and bundle contents. `make inspect` is read-only. Look for a display marked `eligible` and a passing layer probe. [Interpret the output](docs/Guide.md#check-your-displays). When ready, run `open build/QHDSharp.app`.

Just want to compare the text? Run `make preview` with Make and Python 3, then open `build/QHDSharp-preview.html` in a browser. The offline viewer works without launching the app.

## Help test another setup

The most useful next test is a **physical QHD + 4K desktop**. Put a text window on each screen, toggle sharpening and check both screens after reconnecting the QHD. [Share what you saw](https://github.com/hellomrbigshot/QHDSharp/issues/new?template=display.yml), including setups that work. If this helped you keep a monitor you like, a GitHub star helps others find the project.

[Contribution guide](CONTRIBUTING.md) · [Changelog](CHANGELOG.md) · [Packaging](docs/Distribution.md) · [Community guidelines](CODE_OF_CONDUCT.md) · [Security](SECURITY.md)

## License

QHDSharp is source-available under the [MIT + NO CLAUDE License (MITNC-1.0)](LICENSE), `LicenseRef-MITNC-1.0`. Section 2 excludes Anthropic and specified related parties and systems. Independent users retain their choice of tools for their own non-Anthropic purposes. See the [upstream text](https://github.com/the-shop/mitnc/blob/ae1b101db4b537710ae8634c95a265a903932d22/versions/MITNC-1.0/LICENSE) and [third-party notices](docs/Design.md#references).
