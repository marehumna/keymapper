# KeyMapper

A standalone **SwiftUI keymapper app for iPadOS**, packaged as a **Swift
Playgrounds app project**. Design touch-control layouts, bind keyboard keys,
build macros, and test the mapping live with a wired keyboard.

The app is the product. No Mac, no paid developer account, and no CI are
required.

## Run it on the iPad

1. Install **Swift Playgrounds** from the App Store (free).
2. Get the `KeyMapper.swiftpm` folder onto the iPad:
   - **From GitHub:** open this repository in Safari → **Code → Download ZIP**
     → unzip in **Files**.
   - **From Windows:** copy `KeyMapper.swiftpm` to iCloud Drive, OneDrive, or
     any file provider.
3. Move `KeyMapper.swiftpm` into **iCloud Drive → Playgrounds** (the folder
   Swift Playgrounds uses), or tap it in Files and choose **Open in Swift
   Playgrounds**.
4. Open **Swift Playgrounds → My Playgrounds**, select **KeyMapper**, and press
   **▶ Run**.

The app runs full screen inside Swift Playgrounds. It is not installed as a
separate Home Screen app; that requires signing an `.ipa` with an Apple ID.
See [`docs/INSTALL.md`](docs/INSTALL.md) for details and troubleshooting.

## What the app does

- **Profiles** — create, rename, duplicate, delete and switch profiles. Changes
  save automatically to the app's Documents folder.
- **Layout editor** — a normalized 0…1 canvas with draggable controls, optional
  grid and snapping, and a landscape/portrait toggle.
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

## Project structure

```
KeyMapper.swiftpm/
  Package.swift               Swift Playgrounds app manifest
  Sources/
    KeyMapperApp.swift        @main
    RootView.swift            TabView shell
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
docs/                         Install notes and platform limitation
```

## A note on system-wide touch injection

iOS and iPadOS do not let a normal app inject touches into another app. This app
therefore **designs and tests** mappings; it cannot make a third-party game
respond to them by itself. That requires a separate bridge or host that accepts
the profile. See
[`docs/IPADOS-TOUCH-LIMITATION.md`](docs/IPADOS-TOUCH-LIMITATION.md) for the
platform details.

## Optional hardware material

The `firmware/` folder and the hardware docs (`PLAN.md`, `PROTOCOL.md`,
`BOM.md`, `M0-TEST-PLAN.md`) describe an experimental USB HID bridge. They are
not needed to build or use the app.

## License

MIT
