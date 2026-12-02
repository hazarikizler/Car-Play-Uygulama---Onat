# Build and CarPlay notes

## BLE behavior

The app looks for the peripheral named `ATW-FWD-89E1`, connects, discovers `FFE0` / `FFE1`, and verifies the characteristic has the `writeWithoutResponse` property before allowing a command. It sends the command as UTF-8 ASCII including the angle brackets, for example `<0701>`. Core Bluetooth documents this write type as best-effort. A successful local call does not prove the controller received or applied the command, so the app reports it as sent and waits for the person to observe the light.

The app does not scan continuously in the background. CarPlay widget actions start a short BLE scan, connect, write one command, and disconnect. The car and phone must be in range, Bluetooth must be enabled, and iOS must allow the widget action to run.

## CarPlay widget feasibility

Apple documents interactive widgets in CarPlay on iOS 26. The widget uses the small system widget family and provides simple, one-tap on, off, red, and blue actions. It does not add a CarPlay app category or touch vehicle safety functions. The driver must add the widget for the vehicle in iPhone Settings under General and CarPlay.

The App Intent runs from the widget extension and allows execution while the iPhone is locked. Apple still notes that widget interactions on a locked device normally require authentication unless the intent's authentication policy allows them. The locked-screen policy does not guarantee that Bluetooth will be available to an extension or that a short-lived BLE connection will finish. Real behavior needs verification with the target iPhone, iOS version, car display, and controller.

Only touchscreen CarPlay systems support widget interaction. CarPlay placement and availability depend on vehicle and iOS support. The widget is limited to small, glanceable controls.

## Build and install path

The GitHub Actions workflow runs on a GitHub-hosted macOS 26 runner. It builds the iOS Simulator app and also creates an unsigned iPhone `.ipa`. The iPhone package must be signed before iOS will install it.

### Free Windows test install

1. Open the successful `iOS build` run in the repository's Actions tab and download the `AmbientControl-iPhone-Unsigned` artifact.
2. Install Sideloadly from its official Windows download page. Its Windows setup requires Apple's web versions of iTunes and iCloud.
3. Connect the iPhone to the Windows PC over USB, unlock it, and approve the Trust This Computer prompt if it appears.
4. Open the `.ipa` in Sideloadly, enter your Apple Account in Sideloadly, and start the install. Credentials stay out of GitHub and this project.
5. A free Apple account signature expires after seven days. Re-sign and refresh the app from Sideloadly before it expires.
6. Add the widget for the car under iPhone Settings > General > CarPlay > [your vehicle] > Widgets. If iOS requests Developer Mode for the development-signed app, enable it under Settings > Privacy & Security > Developer Mode and restart the iPhone.

Sideloadly is a third-party sideloading tool, not an Apple distribution service. The unsigned iPhone package and its widget have not yet been installed on the target phone. Widget execution over CarPlay still requires in-car testing.

For an iPhone install, Xcode must sign the app with an Apple development identity and a provisioning profile that includes the iPhone. TestFlight distribution requires Apple Developer Program membership. A GitHub Actions device build would need signing assets stored as protected repository secrets. This repository intentionally contains no signing material. First establish the simulator build, then choose a device installation route without purchasing a membership as part of this work.

## Verification status

- The BLE command payloads come from the user's physical tests.
- Core Bluetooth checks the characteristic's declared `writeWithoutResponse` capability at runtime. That declaration alone does not confirm delivery.
- The widget and background BLE route have not yet been tested in a vehicle.
- The GitHub Actions build has not run until the workflow is committed and triggered.
- No `bluetoothd-hci-latest.pklg` file was present in the assigned local folder when this project was started.

