# Building a Mac disk image

`make dmg` runs the tests and creates an ad hoc signed arm64 app inside a compressed, read-only disk image with an Applications link. This is the process used for v0.1.0. It does not authenticate a publisher to Apple. The DMG itself is unsigned, and Gatekeeper may block the downloaded app.

The script verifies the image, mounts it read-only, checks the signature of the enclosed app and compares the binary and license with the staged copies. The DMG and a separate SHA-256 file appear in `build/dist/`. To check a download, put both files in the same directory and run this command there.

```sh
shasum -a 256 -c QHDSharp-0.1.0-macOS-arm64-adhoc.dmg.sha256
```

A checksum detects a different download. It does not establish who signed the app.

## Developer ID builds

This path is prepared for a future release and has not yet been tested with a Developer ID account. You need a [Developer ID Application signing identity](https://developer.apple.com/help/account/certificates/create-developer-id-certificates/) with its private key in the local keychain, plus a [notarytool keychain profile](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow). Use the interactive store-credentials command to create a profile. Keep the credentials out of the repository and shell history.

```sh
xcrun notarytool store-credentials QHDSharp
security find-identity -v -p codesigning
SIGN_IDENTITY='Developer ID Application: YOUR NAME (TEAMID)' NOTARY_PROFILE=QHDSharp make notarized-dmg
```

This command sends the signed app and disk image to Apple. The script requests secure timestamps, enables the hardened runtime and requires an accepted submission before stapling each ticket. It fails if credentials are missing. It never substitutes an ad hoc signature. The release checks include a Gatekeeper assessment of the DMG and a distribution check on the mounted app.

Before publishing, install the exact artifact on a separate Mac. Check first launch, display selection, Pause, sleep and wake, then quit. Record signing status in the release notes and verify the checksum again after downloading from GitHub.
