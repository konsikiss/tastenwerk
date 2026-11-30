# Tastenwerk

English · [Deutsch](README.de.md)

Tastenwerk is a macOS menu bar app for global keyboard shortcuts. Use it to adjust the Spotify desktop app’s volume or send another shortcut to the active app.

## Download

Get the app ZIP from [GitHub Releases](https://github.com/konsikiss/tastenwerk/releases/latest). Unzip it, move `Tastenwerk.app` to **Applications**, and open it. If you are updating, quit the previous version before replacing it.

The universal download includes Apple Silicon and Intel builds and requires macOS 13 or later.

The ZIP contains an ad-hoc signed app without Apple notarization. If macOS blocks the first launch, Apple’s guide explains how to approve the app individually in **Privacy & Security**. [Apple Support](https://support.apple.com/en-us/102445)

Tastenwerk supports English and German. To select a language for Tastenwerk, go to **System Settings → General → Language & Region → Applications**.

## Set up shortcuts

1. Click the keyboard icon in the menu bar and select **Open Shortcuts**.
2. Click **New Shortcut**, record a trigger, and choose an action. Use a function key or a combination that includes Control, Option, or Command.
3. For Spotify actions, choose the volume step and keep the Spotify desktop app running while using the shortcuts.

When the list is empty, **Add Spotify Examples** creates two editable shortcuts. To start Tastenwerk automatically, turn on **Settings… → Launch at Login** from the menu bar.

## Build from source

You need macOS 13 or later and the Xcode Command Line Tools. Install the tools with `xcode-select --install` if needed.

```sh
git clone https://github.com/konsikiss/tastenwerk.git
cd tastenwerk
build_dir="$(mktemp -d /private/tmp/tastenwerk-build.XXXXXXXX)"
bash build.sh "$build_dir"
open "$build_dir"
```

Move `Tastenwerk.app` from the opened folder into **Applications**. The script builds for your Mac’s architecture by default and signs the bundle locally. An Apple Developer account is not required.

## Permissions and data

macOS asks for **Automation** permission the first time Tastenwerk controls Spotify. **Send keyboard shortcut** uses **Accessibility** permission. Tastenwerk stores shortcuts locally and uses no account or telemetry.

## License

Tastenwerk is an independent project distributed under the [MIT License](LICENSE). The software is provided without warranty to the extent permitted by applicable law. Mandatory statutory liability rules apply.
