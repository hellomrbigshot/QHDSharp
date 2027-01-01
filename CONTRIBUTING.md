# Contributing to QHDSharp

[简体中文](CONTRIBUTING.zh-CN.md) · [Project home](README.md) · [User guide](docs/Guide.md) · [Design](docs/Design.md)

English and Chinese reports are both welcome. The project targets one specific problem, soft text on an external 2560 × 1440 monitor already running scaled HiDPI on Apple silicon. Keep the monitor’s mode and the user’s UI size unchanged.

## Help without writing code

- **Try a physical setup.** [Share a display report](https://github.com/hellomrbigshot/QHDSharp/issues/new?template=display.yml) even when it works. A QHD screen next to a 4K screen, a dock and two same-model QHD screens are especially useful.
- **Report an app or build bug.** [File a bug](https://github.com/hellomrbigshot/QHDSharp/issues/new?template=bug.yml) with the smallest repeatable sequence, the menu message and the version or commit tested. Send suspected security issues through the [private reporting process](SECURITY.md).
- **Fix instructions.** Name the step that was unclear, what you expected and what you saw. A one-language correction is welcome. Flag the other translation in the PR if you need help.
- **Suggest a change.** [Describe the problem and an observable outcome](https://github.com/hellomrbigshot/QHDSharp/issues/new?template=feature.yml). Discuss new display families, permissions, dependencies and changes to private interfaces before investing in a large patch.

Never include serial numbers, display UUIDs, account names, private desktop content or complete system reports. Check the [community guidelines](CODE_OF_CONDUCT.md).

## Build a checkout

Use an Apple silicon Mac on macOS 27.x with Git, Make, Clang, Swift, Python 3 and the macOS 27 SDK. Xcode or Command Line Tools can supply the Apple tools. Check the selected SDK with `xcrun --sdk macosx --show-sdk-version`. If it prints an older version, select a toolchain with the 27 SDK. The application uses only system frameworks.

Fork the repository on GitHub. Clone your fork, replacing `YOUR-USERNAME` with your GitHub username.

```sh
git clone https://github.com/YOUR-USERNAME/QHDSharp.git
cd QHDSharp
git remote add upstream https://github.com/hellomrbigshot/QHDSharp.git
git switch -c fix/describe-the-change
make check
```

The build produces `build/QHDSharp.app` with an ad hoc signature. A QHD screen and a Developer ID are optional for these checks. To try the app, quit any existing copy and other sharpening overlays, run `make inspect`, then `open build/QHDSharp.app`. Leave Open at Login off for temporary builds. [Interpret the probe](docs/Guide.md#check-your-displays).

## Choose the right test

| Area | Where to start | What to run |
| --- | --- | --- |
| Documentation, links, app strings | [English](Resources/en.lproj/Localizable.strings) and [Simplified Chinese](Resources/zh-Hans.lproj/Localizable.strings) | `make lint` checks local links, anchors, resource keys and format arguments. Review external links separately. |
| Panel identification and targeting | [DisplayTarget.h](Sources/DisplayTarget.h), [Inspect.m](Scripts/Inspect.m) | Add synthetic inputs to [PolicyTests.m](Tests/PolicyTests.m). Run `make test` and check any new reason label in both guides. |
| Motion or load thresholds | [Adaptive.h](Sources/Adaptive.h), [MotionWatch.m](Sources/MotionWatch.m) | Test exact thresholds, delayed or missing samples, and recovery. Run `make test`. |
| Menu, power, sleep and panel positioning | [main.m](Sources/main.m) | Run `make check` and the physical test below when possible. |
| Filter changes | [Effect.h](Sources/Effect.h) | Compare fixed content at rest, inspect halos and run [the GPU replay](docs/comparison/README.md#run-a-fresh-gpu-replay) where supported. |
| Distribution | [bundle.sh](Scripts/bundle.sh), [dmg.sh](Scripts/dmg.sh) | `make dmg` checks the packaged copy. See [Distribution](docs/Distribution.md). |

`make scores` remeasures the three **checked-in** images. For a filter change, supply fresh controlled samples and explain how you captured them. Keep the originals for comparison. The optional `make replay` exercises the current filter offscreen. Keep the generated CSV in `build/` unless you are documenting a new result.

## Physical test checklist

Use synthetic text windows with identical zoom. Record the app build, Mac chip, macOS version, actual panel resolutions, connection paths, refresh rates and selected HiDPI sizes. Skip unavailable hardware and say which cases were simulated.

1. **Rest and motion.** Compare Pause and Resume. Scroll and drag a window on the target. At normal load the effect should return about half a second after motion stops.
2. **Mixed displays.** Check a QHD and a 4K in extended mode with the same logical size. Only the QHD should change. Test the QHD on either side of the other screen.
3. **Selection.** With two QHD screens, choose one. Unplug it. The effect should stay off until it returns or you select another. Restore Automatic before finishing.
4. **Recovery.** Wake the Mac, allow five seconds and reopen the menu. Check the target, size and click-through behavior. Quit and verify the effect disappears. Restore any display settings you changed.

## Send a pull request

Keep a patch focused. Match the surrounding Objective-C style and [.clang-format](.clang-format). Update both languages when changing menu strings. Add a regression case that fails on the old logic for a bug fix. Preserve the rule that uncertain screen identity or placement leaves the effect off.

```sh
make check
git diff --check
git status --short
```

Review the diff for generated files and personal data. Commit only your intended files, push the branch to your fork and open a PR against `main`. Include the reason for the change, how you tested it, and any gaps. CI runs `make check` without opening a panel or collecting hardware data.

Submit only work you can contribute under the [project license](LICENSE). Retain applicable [third-party notices](docs/Design.md#references). Keep credentials, development profiles, app bundles and disk images out of commits.
