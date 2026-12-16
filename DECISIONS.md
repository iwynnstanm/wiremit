# Architectural & Design Decisions (`DECISIONS.md`)

## 1. Local UI Package (`packages/wm_ui`)
* Separated design tokens (`WmColors`, `WmTypography`, `WmSpacing`, `WmRadius`, `WmMotion`) and reusable widgets into `packages/wm_ui` so styling is centralized and reusable without external UI kits.
* Built light and dark palettes as `ThemeExtension` tokens with `tabularFigures` on monetary amounts.

## 2. Repository & State Flow
* Loaded seeded customer, card, and activity data through repository/controller layers rather than embedding mock data directly in screens.
* Kept flow controllers (`CardWalletController`, `LivenessSequenceController`, `SecureKycStorage`) separate from widgets so OTP attempt limits, timers, liveness steps, and storage lifecycles stay testable.

## 3. Card & Identity Privacy
* Masked the card PAN by default, required authentication before revealing full card details, auto-hid revealed details after 30 seconds, and surfaced clear error feedback when authentication fails or is cancelled.
* Encrypted captured/uploaded identity files in `SecureKycStorage` and kept capture cues neutral prior to evaluation.

## 4. Scrolling & Accessibility
* Enforced at least `48x48` touch targets, `Semantics` labels/live regions, haptics on liveness steps, and reduced-motion support.

## 5. Wireframe Extensions
* Added explicit `Card added` and `Liveness failed` screens matching the same tokens, plus a Component Gallery and Settings toggles for testing error and failure states.

---

## Decision & Iteration Log

* **2026-12-11 (`88c3ea5`) — Initial commit:** Created the base repository on `main` to establish the project layout.
* **2026-12-15 (`88c3ea5…cc775f6`) — Domain models first:** Built models for customer profile, card details, wallet state, and dashboard data up front so UI screens could work against consistent types.
* **2026-12-15 (`cc775f6…3b88f10`) — Split `wm_ui` into a package:** Put design tokens (spacing, radius, typography) and shared UI components into `packages/wm_ui` instead of mixing them into feature screens, keeping visual primitives reusable across the app and component showcase. Also chose `ChangeNotifier` / controller state over heavy external state libraries like Bloc or Riverpod to keep state logic straightforward for the scope of the task.
* **2026-12-15 (`3b88f10…114eda2`) — Shared validators:** Created centralized validation logic for OTP codes and document uploads instead of scattering checks across UI widgets.
* **2026-12-15 (`114eda2…c48a5a5`) — Explicit dashboard states:** Built loading, error, and refresh states on the dashboard early rather than assuming a happy-path response.
* **2026-12-15 (`c48a5a5…f2b188d`) — Component showcase:** Added a component library view to inspect components across states directly instead of only clicking through full flows.
* **2026-12-15 (`f2b188d…3fdb0b8`) — Failure simulation toggles in settings:** Added settings toggles to simulate failure/edge states so error paths can be triggered and checked on demand.
* **2026-12-16 (`3fdb0b8…791387a`) — Identity capture, file upload & camera permissions:** Built the liveness/identity document flow with storage file upload and camera permission checks.
    * *Change of mind / refinement:* Replaced green/success-styled capture tips (`No glare`, `All corners visible`, `In focus`) with neutral outlined pills so users are not given false pass cues before capture/evaluation. Added a `"JPG, PNG or PDF, up to 5 MB"` limit caption under `"Upload a file"`, added a pre-permission explanation dialog before asking for camera access, and added a settings button when camera permission is permanently denied.
* **2026-12-16 (`791387a…26e868f`) — Poppins font & iOS workspace/pod updates:** Imported Poppins fonts and updated iOS pods/Xcode workspace data.
    * *Dead end & fix:* Font rendering ran into package/asset resolution issues until configured with package qualification, and card text contrast needed dark card surface styling (`#111815` to `#1C2B24`) with light text.
* **2026-12-16 (`26e868f…5237902`) — Dashboard bottom navbar & "See all":** Added a bottom navigation bar on the dashboard and a "See all" link for activity history.
    * *Deviation:* Deviated from a single-screen/minimal layout toward a bottom nav bar and "See all" entry point to make switching sections and viewing full activity quicker.
* **2026-12-16 (`5237902…59dcb69`) — Profile & activity screens, card contrast & auth cleanup:** Added profile and activity screens and adjusted card screen details (uppercase cardholder name, `Frozen` badge using `cancelled` tone only when frozen, and platform wallet label `In Apple Wallet` / `In Google Wallet`).
    * *Dead end & fix:* A `skipPromptInTest` / `allowTestAuthBypass` bypass had been used so tests could reveal card details without a real biometric prompt. Removed the bypass from production `revealWithAuth()` and `CardDetailsScreen` so authentication is always required in app code, and injected a `LocalAuthentication` fake in tests instead.
* **2026-12-16 (`59dcb69…8371c86`) — Extracted `LivenessSequenceController`:** Moved liveness state machine transitions, step/overall progress updates, session timeout, and failure/retry handling out of the widget layer into `LivenessSequenceController` so timing and state logic are decoupled from UI rendering.
* **2026-12-16 (`8371c86…12b3a68`) — Unit, golden chip, widget & liveness tests:** Added tests covering unit checks, golden chips, widgets, and liveness.
    * *Dead end & fix:* Extending or implementing `LocalAuthentication` directly with an `AuthMessages` type argument hit a compile error (`non_type_as_type_argument`) because `AuthMessages` is not a type argument in that signature/export; switched `_FakeLocalAuth` to implement `LocalAuthentication` via `noSuchMethod` returning `true` or `false` for `authenticate`. Also treated golden image tests carefully so environment/platform rendering differences do not cause brittle failures across machines.
* **2026-12-16 — Commit history note:** Most commits were pushed across `2026-12-15` and `2026-12-16` after the initial commit (`88c3ea5`) rather than spread evenly across multiple days, reflecting a compressed build-and-fix sprint.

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
