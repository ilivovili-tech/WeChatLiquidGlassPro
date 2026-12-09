# WeChat Liquid Glass Pro

A native SwiftUI diagnostic and backup companion for investigating Liquid Glass compatibility with WeChat on iOS.

## Phase 1

- Report iOS version and kernel build identifier where available.
- Check whether WeChat's URL scheme responds (presence only; iOS does not expose its installed version to ordinary apps).
- Let the user explicitly select a folder or files in the Files picker.
- Inspect selected folder contents for expected experiment-cache filenames.
- Create a local copy of user-selected files in this app's Documents/Backups folder.
- Export a plain-text diagnostic report.

## Important platform limits

This app does **not** bypass the iOS sandbox, read another app's private container, obtain another app's entitlements, or modify WeChat's private data. App Groups configured for this app do not grant access to WeChat's containers. A user-selected folder is accessible only through the document-picker permission granted by the user.

The app does not claim to enable Liquid Glass inside WeChat. Actual integration requires a supported, authorized mechanism and separate validation on the target iOS and WeChat builds.

## Build on iPhone with GitHub Actions

The workflow in `.github/workflows/build.yml` uses macOS and XcodeGen to create an unsigned device build and package an IPA. Install only after reviewing the build and signing it with your own trusted signing method.

## Build locally

1. Install XcodeGen.
2. Run `xcodegen generate --spec project.yml`.
3. Build the `WeChatLiquidGlassPro` scheme for a generic iOS device with code signing disabled.

## Privacy

Diagnostic reports contain only device OS/build information, app-scheme presence, and filenames explicitly selected by the user. Do not share reports containing personal file names unless you intend to.
