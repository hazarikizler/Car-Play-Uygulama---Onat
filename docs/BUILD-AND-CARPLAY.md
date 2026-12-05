# Build and CarPlay notes

## BLE behavior

The app looks for the peripheral named `ATW-FWD-89E1`, connects, discovers `FFE0` / `FFE1`, and verifies the characteristic has the `writeWithoutResponse` property before allowing a command. It sends the command as UTF-8 ASCII including the angle brackets, for example `<0701>`. Core Bluetooth documents this write type as best-effort. A successful local call does not prove the controller received or applied the command, so the app reports it as sent and waits for the person to observe the light.

The app does not scan continuously in the background. Widget App Intents support background execution and start a short BLE scan, connect, write one command, and disconnect. The widget scan matches the app's unfiltered scan and then checks the peripheral name `ATW-FWD-89E1`; this lets the code find controllers that don't advertise `FFE0`. The app uses the `bluetooth-central` background mode. The car and phone must be in range, Bluetooth must be enabled, and iOS must allow the widget action to run.

## CarPlay widget feasibility

Apple documents interactive widgets in CarPlay on iOS 26. The widget uses the small system widget family and provides one-tap on, off, six color choices, and brightness controls. It does not add a CarPlay app category or touch vehicle safety functions. The driver must add the widget for the vehicle in iPhone Settings under General and CarPlay.

The App Intent code is included in both targets and supports background execution. The app and widget share last-requested state through an App Group. Explicit App Intent execution-target selection is not available with the current iOS 26 SDK; iOS selects an available process. The locked-screen policy does not guarantee that Bluetooth will be available or that a short-lived BLE connection will finish. Real behavior needs verification with the target iPhone, iOS version, car display, and controller.

## Command verification status

The verified set is on `<0701>`, off `<0700>`, red `<06ff0000>`, blue `<060000ff>`, and brightness values `<020000>`, `<020005>`, and `<020009>`. The added RGB values for green, purple, pink, and white follow the apparent `<06RRGGBB>` pattern; brightness steps assume `<0200NN>` where `NN` is the hexadecimal level from 00 to 09. Those additional values are proposed and must not be treated as confirmed until the lights are observed in the vehicle.

Only touchscreen CarPlay systems support widget interaction. CarPlay placement and availability depend on vehicle and iOS support. The widget is limited to small, glanceable controls.

## Build and install path

The GitHub Actions workflow runs on a GitHub-hosted macOS 26 runner. It builds the iOS Simulator app and also creates an unsigned iPhone `.ipa`. The iPhone package must be signed before iOS will install it.

### TestFlight with Apple Developer Program

The `testflight` job in `.github/workflows/ios-build.yml` is manual and does not upload on ordinary pushes. Before using it:

1. In App Store Connect, create an app record using bundle ID `com.hazarikizler.AmbientControl`. The widget extension uses `com.hazarikizler.AmbientControl.Widget` and is embedded in the app.
2. In Apple Developer > Certificates, Identifiers & Profiles > Identifiers, enable **App Groups** for the app ID and widget extension ID, then create `group.com.hazarikizler.AmbientControl` and attach it to both IDs.
3. Create a **team** App Store Connect API key with access to the app and provisioning/signing. Save its Key ID, Issuer ID, and downloaded `.p8` file. Apple lets you download the private key only once; keep it private.
4. In this repository's GitHub page, open **Settings > Secrets and variables > Actions** and add these repository secrets:
   - `APPLE_TEAM_ID`: your 10-character Apple Developer team ID.
   - `APP_STORE_CONNECT_KEY_ID`: the API key's Key ID.
   - `APP_STORE_CONNECT_ISSUER_ID`: the API key's Issuer ID.
   - `APP_STORE_CONNECT_KEY_P8`: the complete contents of the downloaded `.p8` file.
5. In **Actions**, select **iOS build**, choose **Run workflow**, enable **Sign the app and upload it to TestFlight**, and start it. The upload job uses Xcode automatic signing with the API key; it does not store a certificate or profile in the repository.
6. Wait for Apple's processing to finish in App Store Connect > the app > TestFlight. Add yourself as an internal tester, install Apple's TestFlight app on the iPhone, and accept the invitation to install the build.

Do not put the `.p8` file or its contents in the project, an issue, or chat. The upload may fail until the app record and signing access are available to the API key. The TestFlight build and widget still need physical iPhone and vehicle testing.

### Free Windows test install

1. Open the successful `iOS build` run in the repository's Actions tab and download the `AmbientControl-iPhone-Unsigned` artifact.
2. Install Sideloadly from its official Windows download page. Its Windows setup requires Apple's web versions of iTunes and iCloud.
3. Connect the iPhone to the Windows PC over USB, unlock it, and approve the Trust This Computer prompt if it appears.
4. Open the `.ipa` in Sideloadly, enter your Apple Account in Sideloadly, and start the install. Credentials stay out of GitHub and this project.
5. A free Apple account signature expires after seven days. Re-sign and refresh the app from Sideloadly before it expires.
6. Add the widget for the car under iPhone Settings > General > CarPlay > [your vehicle] > Widgets. If iOS requests Developer Mode for the development-signed app, enable it under Settings > Privacy & Security > Developer Mode and restart the iPhone.

Sideloadly is a third-party sideloading tool, not an Apple distribution service. The unsigned iPhone package and its widget have not yet been installed on the target phone. Widget execution over CarPlay still requires in-car testing.

This repository intentionally contains no signing material. The optional TestFlight job signs and uploads only when manually selected and when its protected repository secrets are configured.

## Verification status

- The BLE command payloads come from the user's physical tests.
- Core Bluetooth checks the characteristic's declared `writeWithoutResponse` capability at runtime. That declaration alone does not confirm delivery.
- The widget and background BLE route have not yet been tested in a vehicle.
- The GitHub Actions build has not run until the workflow is committed and triggered.
- No `bluetoothd-hci-latest.pklg` file was present in the assigned local folder when this project was started.

