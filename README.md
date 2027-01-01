# QHDSharp

**HiDPI sharpening for external 1440p displays on macOS**

[简体中文](README.zh-CN.md) · [Build](#build-and-try) · [Before and after](docs/comparison/README.md) · [Design](docs/Design.md) · [MITNC-1.0](LICENSE)

**Like the size of 1080p HiDPI on your 1440p monitor, but find the text a little soft?** QHDSharp sharpens text and icons while you read. It keeps the UI the same size and pauses when you scroll, drag a window or put the GPU under sustained load. A second 4K screen keeps its original output.

**Experimental · Apple silicon · macOS 27 only**

Requires an existing scaled HiDPI mode. Uses private compositor APIs that may change with system updates.

<img src="docs/comparison/comparison.png" width="896" alt="Before and after downscaling the same 13 pt and 11 pt Chinese and Latin text on white and black backgrounds.">

The difference is subtle. In this simulated downscale, stationary text gained **2.1% edge contrast** with Lanczos. A separate synthetic replay measured **13% more GPU time than leaving sharpening off**. [See the charts, tradeoffs and test data](docs/comparison/README.md).

## Is my display eligible?

A common setup uses **1920 × 1080 points** on a QHD panel. macOS draws 3840 × 2160 pixels before reducing that image to 2560 × 1440. This app adds a little edge contrast before that reduction. The system still performs the reduction. Native fractional rendering and new HiDPI modes are outside this project.

| Desktop setup | App behavior |
| --- | --- |
| One external QHD in scaled HiDPI | Selects it automatically |
| QHD and 4K in extended desktop mode | Targets only the QHD, even if both draw 3840 × 2160 |
| Several QHD displays | Waits for a choice in **Target Display** |
| Saved display disconnected | Waits for it to return or for another explicit choice |
| Built-in, mirrored, rotated or unrecognized display | Skips that display |
| Native 1× or pixel-aligned 1280 × 720 HiDPI | Skips the effect |

The target must be awake and use a 16∶9 mode with a 2× backing surface and logical width strictly between 1280 and 2560 points. Some adapters omit native panel dimensions or expose duplicate display IDs. A missing or ambiguous match keeps the effect off.

## Build and try

Choose a compatible scaled HiDPI mode first. Use an Apple silicon Mac with the macOS 27 SDK, Clang, Swift, Git and Make. There are no third-party package dependencies. If you already have the source, start with `make check` in its root directory.

```sh
git clone https://github.com/hellomrbigshot/QHDSharp.git
cd QHDSharp
make check
make inspect
```

`make check` builds and locally signs the app, runs policy tests and verifies the signature. `make inspect` checks the current displays and layer APIs without creating a panel. It prints dimensions and eligibility, omitting monitor names, serial numbers and UUIDs.

1. Check the output for `eligible` and a successful layer API probe. The app stays idle without a compatible display.
2. Quit other desktop sharpening overlays to avoid stacking effects.
3. Open the app from Finder or run `open "build/QHDSharp.app"`.
4. Use the menu bar to pick a display, pause and compare, or quit. **Open at Login** is optional. Move the app to its permanent location before enabling it.

To remove the app, first select **Target Display → Automatic** to clear any saved display preference. Turn off **Open at Login**, quit and delete the app. The app installs no drivers, display overrides or background helpers. Local builds use an ad hoc signature and are unnotarized.

## Limits and privacy

- The filter affects pictures as well as text. It can produce halos and adds GPU work. Pause it for color-critical tasks. Performance depends on the desktop content and hardware.
- The underlying prototype ran on one QHD display in 1920 × 1080 HiDPI on macOS 27.3.1. Multi-display behavior is covered by simulated tests. Physical QHD + 4K behavior and other scaling ratios still need hardware validation.
- The app uses a click-through panel. Some full-screen apps, system surfaces and protected content may bypass it.
- No screen recordings, keystrokes, analytics or network requests. The compositor processes pixels. The app reads aggregate input counters and available GPU statistics. To locate WindowServer, it briefly reads GPU client names and discards them. On multi-display systems it checks pointer position during scroll or drag without storing it.
- Manual selection stores a display UUID locally. GPU pressure is system-wide, so activity on another screen can temporarily pause the effect on the QHD display.

## Help test another display

[Share a compatibility result](https://github.com/hellomrbigshot/QHDSharp/issues/new?template=display.yml) if you try another monitor or dock. A report from a physical QHD + 4K setup would be especially useful. If this helps your reading setup, a star makes it easier to find again.

## License

QHDSharp is source-available under the [MIT + NO CLAUDE License (MITNC-1.0)](LICENSE), `LicenseRef-MITNC-1.0`. Section 2 excludes Anthropic and specified related parties and systems. Independent users retain their choice of tools for their own non-Anthropic purposes. See [the upstream text](https://github.com/the-shop/mitnc/blob/ae1b101db4b537710ae8634c95a265a903932d22/versions/MITNC-1.0/LICENSE) and [third-party notices](docs/Design.md#references).
