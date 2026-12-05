# Peugeot 308 Ambient Control

An iPhone app for controlling the verified ambient-light functions of the Peugeot 308 controller `ATW-FWD-89E1` over Bluetooth Low Energy.

## Current scope

- Scans for `ATW-FWD-89E1` and connects over BLE.
- Discovers service `FFE0` and characteristic `FFE1`.
- Checks that `FFE1` advertises write without response before enabling controls.
- Sends the previously confirmed ASCII commands and exposes additional RGB colors and brightness levels for vehicle verification.
- Shows that a command was sent without claiming that the controller acknowledged it.

CarPlay widget support is included as an iOS 26 small interactive widget. Its button actions make a fresh BLE connection. The original controls are verified; the added colors and intermediate brightness levels are awaiting vehicle verification.

## Build and TestFlight on GitHub Actions

The workflow at `.github/workflows/ios-build.yml` builds the app and widget for the iOS Simulator and produces an unsigned iPhone `.ipa` using a GitHub-hosted macOS runner. If Apple signing secrets are configured, you can manually start the same workflow with **Sign the app and upload it to TestFlight** enabled to create a signed archive and upload it to App Store Connect. See [`docs/BUILD-AND-CARPLAY.md`](docs/BUILD-AND-CARPLAY.md) for setup.

## Local build

Open `AmbientControl.xcodeproj` in Xcode on macOS, select the `AmbientControl` scheme and an iOS Simulator destination, then build. A Windows machine can edit the Swift sources, but Xcode and macOS are required to produce Apple platform builds.

## Device installation and signing

The simulator artifact cannot be installed on an iPhone. With the paid Apple Developer Program, use the workflow's optional TestFlight upload and install the processed build from Apple's TestFlight app. The unsigned package can still be used for a separate Windows sideloading route. No Apple credentials or signing keys belong in source files; store the required values only as protected GitHub Actions secrets. The full steps are in [`docs/BUILD-AND-CARPLAY.md`](docs/BUILD-AND-CARPLAY.md).

## Verified command set

| Action | ASCII payload |
| --- | --- |
| On | `<0701>` |
| Off | `<0700>` |
| Red | `<06ff0000>` |
| Blue | `<060000ff>` |
| Brightness off | `<020000>` |
| Medium brightness | `<020005>` |
| Maximum brightness | `<020009>` |

## Additional controls awaiting vehicle verification

The following values are enabled as a proposed RGB encoding based on the confirmed red and blue payloads. Green, purple, pink, and white have not yet been confirmed on this controller. Brightness is exposed as ten steps using `<0200NN>`; only `00`, `05`, and `09` are confirmed, while the intermediate levels remain unverified.

| Control | Proposed ASCII payload |
| --- | --- |
| Green | `<0600ff00>` |
| Purple | `<06800080>` |
| Pink | `<06ff69b4>` |
| White | `<06ffffff>` |
| Brightness steps 0–9 | `<0200NN>` with `NN` as a two-digit hexadecimal level |

More detail about CarPlay, App Intents, Bluetooth write semantics, and signing is in [`docs/BUILD-AND-CARPLAY.md`](docs/BUILD-AND-CARPLAY.md).

