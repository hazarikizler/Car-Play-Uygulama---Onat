# Peugeot 308 Ambient Control

An iPhone app for controlling the verified ambient-light functions of the Peugeot 308 controller `ATW-FWD-89E1` over Bluetooth Low Energy.

## Current scope

- Scans for `ATW-FWD-89E1` and connects over BLE.
- Discovers service `FFE0` and characteristic `FFE1`.
- Checks that `FFE1` advertises write without response before enabling controls.
- Sends only the ASCII commands already confirmed in the car.
- Shows that a command was sent without claiming that the controller acknowledged it.

CarPlay widget support is included as an iOS 26 small interactive widget. Its button actions make a fresh BLE connection and use the same verified commands. CarPlay and locked-phone behavior still require testing in the target vehicle and iPhone.

## Build on GitHub Actions

The workflow at `.github/workflows/ios-build.yml` builds the app and widget for the iOS Simulator and produces an unsigned iPhone `.ipa` using a GitHub-hosted macOS runner. The iPhone package needs to be signed on Windows before installation.

## Local build

Open `AmbientControl.xcodeproj` in Xcode on macOS, select the `AmbientControl` scheme and an iOS Simulator destination, then build. A Windows machine can edit the Swift sources, but Xcode and macOS are required to produce Apple platform builds.

## Device installation and signing

The simulator artifact cannot be installed on an iPhone. Use the `AmbientControl-iPhone-Unsigned` workflow artifact with a Windows sideloading tool such as [Sideloadly](https://sideloadly.io/), which signs the package with your Apple account while installing it over USB. Free Apple accounts have a seven-day signing period, so the app needs periodic refreshing. No Apple account details are stored in this repository. The full steps and limitations are in [`docs/BUILD-AND-CARPLAY.md`](docs/BUILD-AND-CARPLAY.md).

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

More detail about CarPlay, App Intents, Bluetooth write semantics, and signing is in [`docs/BUILD-AND-CARPLAY.md`](docs/BUILD-AND-CARPLAY.md).

