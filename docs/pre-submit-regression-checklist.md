# DockDoor Pre-Submit Regression Checklist (App Store Build)

Date: 2026-02-22
Target: `DockDoor` (Release, `APP_STORE`)

## Build + Compliance Gates

- [x] Debug build succeeds
- [x] Release build succeeds
- [x] Rejected private symbols are absent from Release binary (`nm -gU`)

Symbols checked:
- `_CGSCopySpacesForWindows`
- `_CGSCopyWindowProperty`
- `_CGSHWCaptureWindowList`
- `_CoreDockGetAutoHideEnabled`
- `_CoreDockGetOrientationAndPinning`
- `_CoreDockIsMagnificationEnabled`
- `_CoreDockSetAutoHideEnabled`
- `__AXUIElementCreateWithRemoteToken`
- `__AXUIElementGetWindow`

## Feature Regression (8 Items)

1. Dock Previews
- Status: Updated with App Store fallback path.
- Validation: Verify that activating an app from the Dock area still opens DockDoor preview.
- File: `DockDoor/Utilities/DockObserver.swift`

2. Alt+Tab Switching
- Status: Kept enabled; no regression from current implementation.
- Validation: Press configured switcher shortcut and confirm app/window cycling.
- File: `DockDoor/Utilities/KeybindHelper.swift`

3. Cmd+Tab Enhancements
- Status: Added App Store fallback session (custom cycling without AX Dock switcher observation).
- Validation: Hold `Cmd`, press `Tab` repeatedly, confirm DockDoor overlay cycles apps and selects on release.
- Files: `DockDoor/Utilities/DockObserver.swift`, `DockDoor/Utilities/KeybindHelper.swift`

4. Dock Preview Layouts
- Status: Uses existing preview renderer; fallback Dock preview feeds same UI pipeline.
- Validation: Change dock preview layout settings and confirm reflected in preview panel.

5. Window Switcher Layouts
- Status: Existing logic unchanged; build verified.
- Validation: Change switcher rows/layout settings and confirm reflected in Alt+Tab UI.

6. Calendar Integration
- Status: Existing EventKit path unchanged.
- Validation: Open Calendar widget/preview and verify events render with calendar permission granted.

7. Compact List View
- Status: Existing compact threshold logic unchanged.
- Validation: Set threshold and confirm compact list appears for large window sets.

8. Enhanced Previews
- Status: App Store capture path uses public APIs (`CGWindowListCreateImage` + `ScreenCaptureKit`).
- Validation: Confirm image previews render (and fallback behavior when Screen Recording permission is missing).
- File: `DockDoor/Utilities/Window Management/WindowUtil.swift`

## Manual Run Notes

The 8 feature items require interactive desktop input (Dock hover/click, key presses, permission dialogs, layout visual checks). They should be validated on a real user session before upload.
