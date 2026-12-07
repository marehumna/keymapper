# Run KeyMapper on the iPad

KeyMapper is a **Swift Playgrounds app project**. You do not need a Mac, a paid
developer account, or GitHub Actions.

## Requirements

- iPad with iPadOS 17 or later (iPadOS 26 recommended)
- **Swift Playgrounds** from the App Store (free)
- A wired USB keyboard for the **Test** tab (a USB-C hub is fine)

## 1. Get the project onto the iPad

### Option A — from GitHub (recommended)

1. Push this repository to GitHub (see the last section if you have not).
2. On the iPad, open the repository in Safari.
3. Tap **Code → Download ZIP**.
4. Open **Files**, find the downloaded `keymapper-main.zip`, and tap it to
   unzip.
5. Inside `keymapper-main` you will find **`KeyMapper.swiftpm`**.

### Option B — from Windows

Copy the `KeyMapper.swiftpm` folder to iCloud Drive, OneDrive, Google Drive, or
email it as a ZIP. On the iPad, unzip it in **Files**.

## 2. Open it in Swift Playgrounds

The most reliable way:

1. Open **Files → iCloud Drive**.
2. If there is no **Playgrounds** folder, open Swift Playgrounds once; it
   creates the folder.
3. Move **`KeyMapper.swiftpm`** into **iCloud Drive → Playgrounds**.
4. Open **Swift Playgrounds**. KeyMapper appears in **My Playgrounds**.
5. Tap it, then press **▶ Run**.

You can also tap `KeyMapper.swiftpm` directly in Files. If Files opens it as a
folder instead, long-press it and choose **Share → Swift Playgrounds**, or move
it into `iCloud Drive/Playgrounds`.

## 3. First run

1. The app opens on the **Layout** tab with the sample profile.
2. Connect a wired USB keyboard.
3. Open **Test**, tap the canvas once, and press keys. Bound controls light up
   and the key log records presses and releases.
4. Edit controls in **Layout**, manage profiles in **Profiles**, and build
   sequences in **Macros**. Changes save automatically.

## 4. Update the app

Replace the `KeyMapper.swiftpm` folder on the iPad with the newer copy. Your
profiles live in the app's Documents container, so keep the same project name to
keep them.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| "Unsupported file format" | Make sure the folder ends in `.swiftpm` and `Package.swift` is directly inside it. Update Swift Playgrounds. Move the folder into `iCloud Drive/Playgrounds`. |
| Project does not appear in Playgrounds | Open Playgrounds once, then move the project into `iCloud Drive/Playgrounds`. |
| Build error about `AppleProductTypes` | You opened the folder in the wrong tool. Open it in Swift Playgrounds (or Xcode 15+), not a plain text editor. |
| Test tab does not react | Tap the canvas to focus capture. Check the keyboard under **Settings → General → Keyboard → Hardware Keyboard**. |
| App data disappeared | The app saves to its own Documents container. Keep the same `.swiftpm` project; do not create a new project with the same name. |

## What Swift Playgrounds does not do

- It does **not** install a separate Home Screen app. KeyMapper runs full screen
  from inside Swift Playgrounds.
- It does **not** let the app inject touches into other apps. See
  [`IPADOS-TOUCH-LIMITATION.md`](IPADOS-TOUCH-LIMITATION.md).

## If you want a standalone app icon later

Build an unsigned `.ipa` and sign it with Sideloadly or AltStore using a free
Apple ID. That path needs a Mac or a macOS CI runner. The earlier XcodeGen
project is in the git history if you want to revisit it.

## Push the repository (Windows)

If the repo is not on GitHub yet:

```powershell
cd /d "C:\Users\user\Documents\Standardprojekt"
git add .
git commit -m "Convert to Swift Playgrounds app"
git push
```

Then follow **Option A** above.
