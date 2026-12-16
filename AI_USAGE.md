# AI Usage

## Tools used
- Claude (Anthropic), chat interface, on 15 and 16 December 2026.

## What I used it for

**Understanding assignment concepts**
- Used it to break down and explain parts of the assignment brief, requirements, and technical concepts that were not immediately clear on a first read.
- Helped clarify how specific pieces of the specification fit together—such as authentication/test boundaries, state and timer lifecycles, permission and fallback flows, and what the brief expected in the documentation.

**Debugging and fixing bugs**
- Shared compiler errors, analyzer warnings, and test failures from this Flutter project to help pinpoint root causes and apply fixes cleanly.
- Resolved `wm_ui` API mismatches across screens and components (such as updating `WmStatusKind` to `WmStatusType`, `kind` to `status`, `step`/`total` to `currentStep`/`totalSteps`, `value`/`items` to `selected`/`segments`, `onAddedSuccess()` to `widget.onAddedSuccess()`, and renaming `WmMotion.effectiveDuration` to `WmMotion.resolve`).
- Fixed Poppins font asset and `pubspec.yaml` path configuration, iOS workspace/pod setup, and test issues including the liveness controller filename typo, `_FakeLocalAuth` via `noSuchMethod` after hitting an `AuthMessages` type argument error, golden test setup, and removing the leftover default `widget_test.dart`.

**Code review, design feedback, and workflow help**
- Used it as a second pair of eyes on code structure, UI states, and security boundaries in this project—such as removing the `skipPromptInTest` / `allowTestAuthBypass` bypass in favor of injecting `LocalAuthentication` in tests, and extracting `LivenessSequenceController` to keep timing and state transitions out of the widget tree.
- Got feedback on UI polish and edge cases, including neutral styling for capture tips (`No glare`, `All corners visible`, `In focus`), the `"JPG, PNG or PDF, up to 5 MB"` upload caption, pre-permission camera prompts and settings recovery, clear disabled-button guidance, uppercase cardholder names, conditional `Frozen` status chips, and platform-aware wallet labels (`In Apple Wallet` / `In Google Wallet`).
- Used it to organize `DECISIONS.md` and `README.md`, break work down into git commits, and draft the submission email.

## What I wrote or changed myself
- Built and maintained the core codebase across `packages/wm_ui`, models, validators, formatters, controllers, screens, and unit/widget/liveness tests.
- Applied the bug fixes and refactors in the repository myself, ran all `flutter` and `git` commands locally, and verified the changes in my own environment.
- Reviewed, edited, and finalized `README.md`, `DECISIONS.md`, and this `AI Usage` section so every entry accurately reflects what I actually built and tested.

## What I did not use AI for
- Choosing the overall architecture, splitting out `wm_ui`, using `ChangeNotifier` / controller state, and setting the visual and UX direction for the app.
- Executing builds, tests, and git commits locally, verifying behavior on my machine, and making final calls on what to change, keep, or submit.
