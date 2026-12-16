# Wiremit — Mobile Developer (Flutter) Practical (`README.md`)

## 1. Repository & Decision Log
* Repository: [https://github.com/iwynnstanm/wiremit](https://github.com/iwynnstanm/wiremit)
* Decision Log: [DECISIONS.md](./DECISIONS.md)

## 2. How to Run from a Fresh Clone
* Clone the repository and enter the project folder:
    * `git clone https://github.com/iwynnstanm/wiremit.git`
    * `cd wiremit`
* Fetch dependencies for the app and local `wm_ui` package:
    * `flutter pub get`
* Run on a simulator, emulator, or connected device:
    * `flutter run`
* For iOS builds, install CocoaPods dependencies first (ensure `NSFaceIDUsageDescription` is set in `ios/Runner/Info.plist` when testing Face ID prompts):
    * `cd ios && pod install && cd ..`
    * `flutter run -d ios`

## 3. How to Run the Tests
* Run the full suite (unit, widget, golden chip, and liveness tests):
    * `flutter test`
* Run individual test files when iterating:
    * `flutter test test/unit/wallet_and_liveness_test.dart`
    * `flutter test test/widget/widget_test.dart`

## 4. Debug Switches & Simulation Controls
* **Failure & edge-state simulation toggles (Settings screen):** Exposed toggles in Settings to simulate non-happy-path states on demand (such as card ineligibility during wallet provisioning or liveness verification failure) without hardcoding failures into screen flows.
* **Real device authentication on card reveal:** Removed `skipPromptInTest` and `allowTestAuthBypass` from `CardWalletController.revealWithAuth()` and `CardDetailsScreen` so production code always calls `LocalAuthentication.authenticate(...)`. Unit and widget tests inject a fake `LocalAuthentication` implementation (`_FakeLocalAuth`) to verify both approved (`true`) and denied/cancelled (`false`) outcomes.

## 5. Architecture Notes
* **Local UI package (`packages/wm_ui`):** Separated design tokens (`WmColors`, `WmTypography`, `WmSpacing`, `WmRadius`, `WmMotion`) and reusable widgets (`WmButton`, `WmCardTile`, `WmCameraFrame`, `WmStatusChip`, `WmSegmentedControl`, `WmCodeInput`, `WmListRow`, `WmWalletButton`, `WmStepIndicator`) into a standalone package so styling and primitives stay centralized.
* **Repository & controller separation:** Loaded seeded customer, card, and 1,000 activity items through `AssetSeedRepository` and kept flow state, timers, and auth/storage boundaries inside dedicated controllers (`CardWalletController`, `LivenessSequenceController`, `SecureKycStorage`) using `ChangeNotifier` rather than heavy external state frameworks.
* **Navigation & screens:** Added a bottom navigation bar on the dashboard alongside a `"See all"` entry point for activity history, plus dedicated screens for card details, digital wallet provisioning, identity verification, liveness checks, profile, settings, and the Component Gallery.

## 6. UX Rationale
* **Card privacy & status clarity:** Masked card numbers by default, required authentication before revealing PAN and CVV, auto-hid revealed details after 30 seconds, surfaced error feedback when authentication fails or is cancelled, formatted cardholder names in uppercase, displayed the `Frozen` chip only when frozen, and used platform-aware wallet status labels (`In Apple Wallet` / `In Google Wallet`).
* **Transparent identity capture & upload guidance:** Styled capture tips (`No glare`, `All corners visible`, `In focus`) as neutral outlined pills rather than green pass indicators before evaluation, displayed `"JPG, PNG or PDF, up to 5 MB"` upfront beneath `"Upload a file"`, showed a pre-permission explanation dialog before requesting camera access, and added an `"Open system settings"` action when camera permission is permanently denied.
* **Actionable disabled states & accessibility:** Paired inactive primary buttons with helper copy explaining what is needed next (`"Capture or upload your document to continue"`), used `tabularFigures` on monetary and card numbers, maintained `48x48` minimum touch targets, and added semantic labels and haptic feedback on liveness steps.

## 7. What Was Not Finished
* **Physical device matrix testing:** Not every physical iOS and Android biometric, camera, and OS permission edge case has been verified end-to-end across hardware devices.
* **Cross-platform golden test normalization & extended edge-case coverage:** Golden snapshot rendering can vary across host OS font rasterizers, and additional widget/integration test coverage across all failure toggles can be expanded further.

---

## Packages Used, Why, and Cost to Remove

| Package / Library | What It Does | Why It Was Chosen | What Breaks If Removed |
| :--- | :--- | :--- | :--- |
| `local_auth` | Triggers biometric or device passcode authentication (`authenticate`) | Protects sensitive card details (PAN/CVV) behind device authentication before revealing them | `CardWalletController` loses real device auth calls; card reveal has no biometric/passcode gate unless replaced with another auth plugin or stub |
| `permission_handler` | Checks/requests runtime permissions (such as camera) and opens OS app settings | Supports checking camera permission status, showing pre-permission flow, and opening system settings on permanent denial | Camera permission status checks, `Permission.camera.request()`, and `openAppSettings` in the identity capture flow will not compile |
| `camera` | Queries available device cameras (`availableCameras`) | Checks whether camera hardware is present so devices/simulators without cameras can fall back cleanly | `_hasCameraDevice()` and `availableCameras()` calls in the identity document capture flow break |
| `file_picker` | Opens native file selection (`FilePicker.platform.pickFiles`) | Lets users pick `jpg`, `jpeg`, `png`, or `pdf` identity files from storage for validation | The `"Upload a file"` document upload flow in identity verification cannot pick files from storage |
| `wm_ui` (local package) | Provides design tokens (spacing, radius, typography) and shared UI components (`WmButton`, `WmCardTile`, `WmCameraFrame`, `WmStatusChip`, etc.) | Centralizes design tokens and reusable components across screens and the component showcase | All `wm_ui` imports and `Wm*` widgets/tokens across screens and tests fail to compile |
| `flutter_test` | Provides unit and widget testing APIs (`test`, `testWidgets`, `expect`, `tester`) | Runs automated unit and widget tests to verify controllers, validators, formatters, and UI flows | All files under `test/` fail to compile and `flutter test` cannot run |
