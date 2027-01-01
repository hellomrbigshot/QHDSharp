# HiDPI Edge

**HiDPI sharpening for external 1440p displays on macOS**

[简体中文](README.zh-CN.md) · [How the comparison works](docs/comparison/README.md) · [Implementation notes](docs/Design.md)

A small macOS menu bar app that gently sharpens stationary text and icons on one external **2560 × 1440** display. It keeps the current UI size and pauses during scrolling, dragging and sustained GPU load.

**Experimental · Apple silicon · macOS 27 only**
Uses private compositor APIs. A system update can change the effect or disable it. The app requires a working scaled HiDPI mode. It leaves the display mode, refresh rate, arrangement and cursor size alone.

<img src="docs/comparison/comparison.png" width="896" alt="Before and after downscaling the same 13 pt and 11 pt Chinese and Latin text on white and black backgrounds.">

The example uses a synthetic test chart and simulated downsampling. The difference is subtle. [Rebuild the comparison and inspect the measurements](docs/comparison/README.md).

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

Use an Apple silicon Mac with the macOS 27 SDK, Clang, Swift and Make. Run the following in the repository root. There are no package dependencies.

```sh
make check
make inspect
```

The first command builds and locally signs the app, runs policy tests and verifies the signature. The second checks the current displays and layer APIs without creating a panel. It prints dimensions and eligibility, omitting monitor names, serial numbers and UUIDs.

1. Choose a supported scaled HiDPI mode in Displays. If none is available, the app will stay idle.
2. Quit other desktop sharpening overlays to avoid stacking effects.
3. Open the app from Finder or run `open "build/HiDPI Edge.app"`.
4. Use the menu bar to pick a display, pause and compare, or quit. **Open at Login** is optional. Move the app to its permanent location before enabling it.

To remove the app, turn off **Open at Login**, quit and delete the app. Selecting **Automatic** clears the saved display preference. The app installs no drivers, display overrides or background helpers. Local builds use an ad hoc signature and are unnotarized.

## Limits and privacy

- The filter affects pictures as well as text. It can produce halos and adds GPU work. Pause it for color-critical tasks. Performance depends on the desktop content and hardware.
- The underlying prototype ran on one QHD display in 1920 × 1080 HiDPI on macOS 27.3.1. Multi-display behavior is covered by simulated tests. Physical QHD + 4K behavior and other scaling ratios still need hardware validation.
- The app uses a click-through panel. Some full-screen apps, system surfaces and protected content may bypass it.
- No screen recordings, keystrokes, analytics or network requests. The compositor processes pixels. The app reads aggregate input counters and available GPU statistics. On multi-display systems it checks pointer position during scroll or drag without storing it.
- Manual selection stores a display UUID locally. GPU pressure is system-wide, so activity on another screen can temporarily pause the effect on the QHD display.

See [design, testing and credits](docs/Design.md). No license has been selected for the original project code. Third-party notices apply only to the referenced material.
