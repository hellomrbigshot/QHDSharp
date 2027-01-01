# Set up QHDSharp and check the result

[Project home](../README.md) · [简体中文](Guide.zh-CN.md) · [Install](#install-v010) · [Menu messages](#read-the-menu) · [Diagnostics](#check-your-displays) · [Uninstall](#remove-qhdsharp)

**If text is too small**, choose a comfortable size in macOS first. **If the size feels right but fine strokes look soft**, try QHDSharp. It adds a little edge contrast to the existing picture. The size of windows, icons and text stays the same.

## Check the display mode

The v0.1.0 download requires **Apple silicon, macOS 27.x and an external 2560 × 1440 panel**. The app uses private system interfaces that can change with a macOS update.

1. Open **System Settings → Displays**. Select the external screen. If the options appear as thumbnails, hover over one to see its size. See [Apple’s display resolution guide](https://support.apple.com/guide/mac-help/mchl86d72b76/mac).
2. Keep your current setting if you already use scaled HiDPI. Otherwise, note your original setting before trying an available HiDPI mode such as **1920 × 1080**. Use an unrotated, awake display. With multiple displays, use an extended desktop.
3. Check the menu after launch. A resolution label alone cannot confirm HiDPI. If you only have 1× modes, QHDSharp will stay idle. It cannot add display modes.

| What the Mac draws on a QHD panel | What happens |
| --- | --- |
| 1920 × 1080 points at 2× → 3840 × 2160 pixels | A candidate for sharpening. macOS reduces the image to the panel’s 2560 × 1440 pixels. |
| 1920 × 1080 points at 1× → 1920 × 1080 pixels | Skipped. The 2× drawing surface is missing. |
| 1280 × 720 points at 2× → 2560 × 1440 pixels | Skipped. The drawing surface already matches the panel. |
| Native 2560 × 1440 at 1× | Skipped. The display runs at native resolution. |

The app accepts exact 16∶9 modes at 2× with a logical width **greater than 1280 and less than 2560**. The prototype ran on one QHD display at 1920 × 1080 HiDPI on macOS 27.3.1. The [published comparison](comparison/README.md) uses synthetic text and simulated downsampling. Other scales and physical multi-monitor setups still need independent testing.

## Install v0.1.0

**The app has an ad hoc signature, no Developer ID signature and no Apple notarization.** macOS may block it. If you prefer to review the source first, see the [v0.1.0 source](https://github.com/hellomrbigshot/QHDSharp/tree/v0.1.0) and [build instructions](../README.md#build-from-source).

1. From the [v0.1.0 release](https://github.com/hellomrbigshot/QHDSharp/releases/tag/v0.1.0), download the [DMG](https://github.com/hellomrbigshot/QHDSharp/releases/download/v0.1.0/QHDSharp-0.1.0-macOS-arm64-adhoc.dmg) and [SHA-256 file](https://github.com/hellomrbigshot/QHDSharp/releases/download/v0.1.0/QHDSharp-0.1.0-macOS-arm64-adhoc.dmg.sha256) to the same folder. Keep the original filenames.
2. To verify the download in Terminal, run the following if you saved both files to Downloads.

   ```sh
   cd "$HOME/Downloads" && shasum -a 256 -c QHDSharp-0.1.0-macOS-arm64-adhoc.dmg.sha256
   ```

   Expect `QHDSharp-0.1.0-macOS-arm64-adhoc.dmg: OK`. A match confirms that the file agrees with the published checksum. It cannot verify the publisher’s identity. For a missing file, check the folder and filenames. If the checksum fails, discard both files and download them again before continuing.
3. Open the DMG and drag **QHDSharp** to **Applications**. Eject the disk image. Quit any other desktop sharpening overlay to avoid applying two filters. Open QHDSharp from Applications.
4. If macOS cannot verify the developer, read [Apple’s guidance on downloaded apps](https://support.apple.com/en-us/102445). Only if you trust the source and are confident the app is intact, you can look for **System Settings → Privacy & Security → Open Anyway** after trying to open it. This creates an exception for the app. Leave system protections enabled. **Stop if macOS warns of damage or malware.**

## Compare the same text

QHDSharp runs in the menu bar with no Dock icon or main window. Look for a **text viewfinder** or a **pause circle**. Click it and read the line below the app name. The text can show a temporary pause even while the viewfinder remains visible.

1. Move a regular text window onto the QHD display. Keep the zoom and window position fixed. Try this line at your usual reading size.

   > Minimum 11 · Illusion 01 · 目 日 田 · [] {} ()

2. Stop scrolling. Wait until the menu reads **Sharpening** with the expected display and size. Select **Pause sharpening**, then **Resume sharpening**. Look at thin lines and the gaps between them at your normal viewing distance.
3. If you see no difference, try a window outside full screen. Some system surfaces and protected content can bypass the effect. The filter also affects photos and video. Pause it for color work or if bright outlines appear. Quit if you see persistent artifacts.

## Read the menu

| Menu message | What to do |
| --- | --- |
| **Checking displays…** or **Waiting for display layout to settle** | After connecting a dock, waking or changing resolution, allow about five seconds. Reopen the menu to retry detection. |
| **Select a QHD display in scaled HiDPI mode** | [Check the mode](#check-the-display-mode). If the monitor is absent from **Target Display**, try connecting it directly to the Mac. Some adapters omit the native panel dimensions. |
| **Choose one QHD display under Target Display** | Select the intended screen. Automatic selection stops when two QHD panels are detected, even if only one has a suitable mode. |
| **Saved display disconnected** | Reconnect it or choose a new target. Switching ports can change the ID. Select **Automatic (one QHD display)** to forget the saved ID. |
| **Displays with duplicate IDs cannot be selected** | The affected entries are disabled. Test with one QHD connected and use automatic selection. |
| **Paused** | Select **Resume sharpening**. Manual pause lasts for this session. |
| **Paused during motion or high GPU load** | Wait about half a second after your last scroll or drag. GPU load on either screen can prolong a pause. Try again with video and animation stopped. |
| **Paused for low power or thermal protection** | Let the Mac cool down or wait until Low Power Mode ends. |
| **Waiting for display to wake** | Wake the display and return to your active Mac session. |
| **Effect unavailable on this system** or **Incompatible system. Sharpening paused.** | Check the macOS version. On 27.x, quit the app and [report the system version and message](#share-a-result). Private interfaces may have changed. |

**With two displays**, the target list shows detected QHD panels and their desktop coordinates. If two have the same name, a smaller x coordinate identifies the one farther left. A listed screen can still be in an unsuitable mode. A 4K panel should stay outside the list even if both desktops look like 1920 × 1080. Check each screen with a stationary text window. A saved choice never falls back to a different panel.

**Open at Login** is optional. Enable it after moving the app to its permanent location. If the menu says **Allow in System Settings…**, selecting it opens the login item settings.

## Check your displays

This optional command comes with the **source**, so you can skip it when using the DMG. From a checkout of the [current source](https://github.com/hellomrbigshot/QHDSharp) with the macOS 27 SDK, Clang and Make, run the following in the project root.

```sh
make inspect
```

The command builds a read-only probe. It leaves the app, display settings and saved choice alone. A working single-screen example looks like this.

```text
Display 1  QHD  frame=1920x1080  scale=2  active=1  asleep=0  mirrored=0  rotation=0  1920x1080 points  3840x2160 pixels  eligible  [automatic target]
Layer API probe  passed
```

Read the three results separately.

- **`eligible`** means the panel and mode pass. For **`skipped`** or **`ineligible`**, check the reason alongside the display. For example, `[unknown-panel]` points to missing hardware information, while `[not-2x]` points to the selected mode. Reason labels are available in the current source.
- **`[automatic target]`** predicts automatic selection. **`No automatic target`** can appear even with an eligible screen when there are multiple QHD panels or overlapping display frames. The probe ignores manual choices. Check **Target Display** in the app.
- **`Layer API probe  passed`** means the required system interfaces responded. The probe never displays a panel. Use the [text comparison](#compare-the-same-text) to judge the actual result.

<details>
<summary>Look up a reason code from the current source</summary>

| Code | Next step |
| --- | --- |
| `[offline]`, `[inactive]` | Wake or reconnect the screen. |
| `[built-in]`, `[other-panel]`, `[no-qhd]` | Check for an external 2560 × 1440 panel in the display list. Other panels are expected to be skipped. |
| `[unknown-panel]` | Try a direct connection to see whether the native dimensions become available. |
| `[mirrored]`, `[rotated]` | Use an extended desktop with rotation set to 0°. |
| `[mode-unavailable]`, `[frame]` | Wait for the connection and desktop layout to settle, then run the command again. |
| `[not-2x]`, `[size]`, `[aspect]` | Check the 2× scale, point range and exact 16∶9 aspect ratio. |
| `[mode]` | Find the specific reason in the QHD row above the summary. |
| `[multiple]`, `[overlap]` | Choose one QHD in the app and make sure the displays occupy separate desktop areas. |
| `[no-screens]`, `[too-many]` | Run the probe from an active desktop session with 1–32 screens. |

</details>

## Share a result

[Submit a display report](https://github.com/hellomrbigshot/QHDSharp/issues/new?template=display.yml) for a working setup or a problem. Include the app version, macOS version, Mac chip, panel resolution, connection path, selected mode and the menu message. For two screens, mention which screen changed after Pause and Resume and what happened after reconnecting. A short description is enough. Omit serial numbers, UUIDs, personal screenshots and full system logs. Review any Terminal output before posting.

QHDSharp leaves pixel processing to the system compositor. It does not record the screen, read keystrokes, collect analytics or make network requests. It checks scroll and drag counts, available GPU statistics and, briefly, GPU client names to locate WindowServer. With several screens it checks pointer position during motion without storing it. Manual selection saves a display UUID locally. See the [implementation notes](Design.md).

## Remove QHDSharp

Choose **Target Display → Automatic (one QHD display)** to clear a saved selection. Turn off **Open at Login** if enabled. Choose **Quit QHDSharp** and move the app to the Trash. The effect disappears on quit. The app installs no drivers, display overrides or background helpers. If you changed the resolution yourself, restore your original choice under **System Settings → Displays**.
