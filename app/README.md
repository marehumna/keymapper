# KeyMapper app

A standalone SwiftUI keymapper for iPadOS, built on
[Adaptive App Shell](https://github.com/mikonyaa/AdaptiveAppShell).

## Generate the Xcode project

```bash
brew install xcodegen
cd app
xcodegen generate
open KeyMapper.xcodeproj
```

The checked-in `project.yml` is the source of truth; `KeyMapper.xcodeproj` is
generated and git-ignored.

## Requirements

- Xcode 26 (the shell uses guarded iOS 26 Liquid Glass APIs)
- iOS 17+ deployment target
- iPad only

## Structure

```
KeyMapper/
  KeyMapperApp.swift      @main
  RootView.swift          Adaptive App Shell + tabs
  Models.swift            Profile / Control / MacroStep / AppSettings
  ProfileStore.swift      Persistence, CRUD, import/export
  WireProfile.swift       v1 JSON conversion
  KeyNames.swift          HID-style key names
  ProfileDocument.swift   FileDocument for export
  Haptics.swift           Light feedback
  Views/
    ProfilesView.swift    Profile management + import/export
    LayoutEditorView.swift
    ControlMarker.swift
    ControlInspector.swift
    KeyField.swift        Key field + key recorder
    MacrosView.swift
    TestBenchView.swift
    SettingsView.swift
```

## What works

- Five-tab shell: Profiles, Layout, Macros, Test, Settings.
- Profile CRUD with automatic persistence in `Documents/KeyMapper/state.json`.
- Normalized layout canvas with grid, snapping, orientation toggle, draggable
  markers and a live inspector.
- Tap, hold, joystick, look-zone and macro controls.
- Key recording from a wired keyboard, plus a common-key picker.
- Macro step editor with reordering, durations, delays and target points.
- JSON import/export matching `protocol/profile.schema.json`.
- Live test bench that captures hardware key down/up and previews the mapping.

## Not possible in a stock app

System-wide touch injection. iOS and iPadOS do not let an app inject touches
into another app. The app designs and tests profiles; a separate bridge or host
must consume them. See `docs/IPADOS-TOUCH-LIMITATION.md`.

## Build in CI

The repo workflow (`.github/workflows/ios.yml`) generates the project, builds
unsigned for `iphoneos`, packages `KeyMapper.ipa` and uploads it. See
`docs/INSTALL.md` for signing it with a free Apple ID.
