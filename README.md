# KeyMapper

A standalone **SwiftUI keymapper app for iPadOS**, built on
[Adaptive App Shell](https://github.com/mikonyaa/AdaptiveAppShell). Design
touch-control layouts, bind keyboard keys, build macros, and test the mapping
live with a wired keyboard.

The app is the product. No Teensy, no hub, no second board is required.

## What the app does

- **Profiles** — create, rename, duplicate, delete and switch profiles. Every
  change is saved automatically to the app's Documents folder.
- **Layout editor** — a normalized 0…1 canvas with a draggable control marker,
  optional grid and snapping, and a landscape/portrait toggle.
- **Controls** — tap, hold, joystick, look zone and macro. Each control has its
  own key binding, duration, sensitivity, deadzone, geometry and activation key.
- **Key recording** — press a key on a wired keyboard to bind it, or pick from a
  grid of common keys and modifiers.
- **Macros** — add, reorder, edit and delete timed tap/hold/delay steps.
- **JSON import/export** — profiles round-trip through the v1 format in
  [`protocol/profile.schema.json`](protocol/profile.schema.json).
- **Live test bench** — press keys and watch the active profile react: tap and
  hold controls light up, the joystick knob follows WASD, the look zone shows
  its activation key, and a key log records every press and release.

## Tabs

| Tab | Purpose |
| --- | --- |
| Profiles | Manage profiles and import/export JSON |
| Layout | Drag controls, edit geometry, bind keys |
| Macros | Build timed macro sequences |
| Test | Capture keyboard input and preview the mapping |
| Settings | Editor defaults, data reset, about |

## Build the `.ipa`

Push the repo to GitHub. The **iOS IPA** workflow generates the Xcode project,
resolves the Swift package, builds unsigned for `iphoneos`, and uploads
`KeyMapper.ipa`.

Install it with **Sideloadly** and a free Apple ID:

1. Install Sideloadly and the Apple Devices/iTunes drivers on Windows.
2. Download the `KeyMapper-ipa` artifact.
3. Drag the `.ipa` onto Sideloadly, enter your Apple ID, click Start.
4. For auto-refresh, run **AltStore + AltServer** on the same PC.

A free Apple ID signs for 7 days. AltStore refreshes over Wi-Fi while the PC is
on. See [`docs/INSTALL.md`](docs/INSTALL.md) for the full flow.

## Build locally

```bash
brew install xcodegen
cd app
xcodegen generate
open KeyMapper.xcodeproj
```

Requirements: Xcode 26, iOS 17+ deployment target, iPad only. The generated
`KeyMapper.xcodeproj` is not checked in; `app/project.yml` is the source of
truth.

## Project structure

```
app/
  project.yml                 XcodeGen spec
  KeyMapper/
    KeyMapperApp.swift        @main
    RootView.swift            Adaptive App Shell tabs
    Models.swift              Profile, Control, MacroStep, AppSettings
    ProfileStore.swift        Persistence, CRUD, import/export
    WireProfile.swift         v1 JSON conversion
    KeyNames.swift            HID-style key names and key-press mapping
    ProfileDocument.swift     FileDocument for export
    Haptics.swift             Light feedback
    Views/
      ProfilesView.swift
      LayoutEditorView.swift
      ControlMarker.swift
      ControlInspector.swift
      KeyField.swift          Key field + key recorder sheet
      MacrosView.swift
      TestBenchView.swift
      SettingsView.swift
protocol/                     Profile JSON schema and sample
```

## A note on system-wide touch injection

iOS and iPadOS do not let a normal app inject touches into another app. This app
therefore **designs and tests** mappings; it cannot make a third-party game
respond to them by itself. That requires a separate bridge or host that accepts
the profile. The optional `firmware/` and hardware docs in this repository are
that bridge; they are not needed to build, run or use the app. See
[`docs/IPADOS-TOUCH-LIMITATION.md`](docs/IPADOS-TOUCH-LIMITATION.md) for the
platform details.

## Optional hardware material

- [Plan and architecture](docs/PLAN.md)
- [M0 test plan](docs/M0-TEST-PLAN.md)
- [Protocol](docs/PROTOCOL.md)
- [Bill of materials](docs/BOM.md)
- [Teensy firmware](firmware/teensy/README.md)

## License

MIT
