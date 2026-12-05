# iOS build (not in the team plan; Android stays the target)

Added on `demo/ios_build` (2026-11-19, PM agreed) so the app can be installed on an iPhone for testing.
Checked on an iPhone with iOS 26 (setup, camera, pose detection). Updated 2026-12-06 to `main` 930ca3a and checked again on an iPhone 17 Pro: setup and a push-up battle with reps counted. Google sign-in on iOS is not confirmed yet.

## What iOS needs that Android does not

- `Runner/AppDelegate.swift`: the iOS side of the `gymrats/device` (beep, keep screen on, files folder) and `gymrats/gravity` (gravity + gyro, sent in Android's units and axes) channels that `MainActivity.kt` answers on Android.
- `lib/services/pose/camera_service.dart`: BGRA frames on iOS, a fixed quarter turn, and `iosFramesMirrored` for the front camera.
- `lib/services/pose/pose_estimator.dart`: the iOS ML Kit plugin ignores the rotation, so iOS frames are turned upright (and the front camera un-mirrored) before detection.
- `lib/widgets/pose_camera_view.dart`: the iOS preview arrives lying down and is turned upright.
- `Runner/Info.plist`: display name GymMouse, camera usage text, portrait only, and Google sign-in: `GIDClientID` plus its reversed URL scheme (iOS OAuth client in the GymMouse Google Cloud project, created for bundle ID `com.ishlove77.gymmouse`).
- `pubspec.yaml`: `dependency_overrides` pins `camera_avfoundation` to 0.11.1, the version the camera code above was checked on. `main` resolves 0.10.3+1, whose preview is already upright, so the preview would end up sideways.
- `Runner/Assets.xcassets/AppIcon.appiconset`: the GymMouse icon (same art as the Android launcher icon). `Podfile` / project: iOS 15.5 minimum (ML Kit), `PERMISSION_CAMERA=1` for permission_handler.

## Build and install (Mac only)

1. Xcode that supports the iPhone's iOS (iOS 26 needs Xcode 26 or later), `xcodebuild -downloadPlatform iOS`, `brew install cocoapods`.
2. Xcode > Settings > Accounts: add an Apple ID. In `Runner.xcworkspace` > Runner > Signing & Capabilities pick your team and, with a free Apple ID, a bundle ID of your own (the repo keeps `com.gymrats.gymratsApp` and no team).
3. Pair the iPhone (cable, or Wi-Fi: `xcrun devicectl manage pair --device <id>`), turn on Developer Mode.
4. `flutter run --release -d <iPhone>` from `gymrats_app/`. On the phone, trust the developer profile once (Settings > General > VPN & Device Management).

Google sign-in: the iOS OAuth client only accepts the bundle ID it was made for (`com.ishlove77.gymmouse`), and the team server lists it in `GOOGLE_CLIENT_IDS` because iOS ID tokens carry the iOS client ID as their audience. With another bundle ID, make another iOS client in the same project, put it in `Info.plist`, and add it to the server. ID/password login works without this.

A free Apple ID's install expires after 7 days. Other people without a Mac need TestFlight (paid Apple Developer account).
