# Install the iPad app

The app is built by GitHub Actions and signed on Windows with a free Apple ID.
No Mac and no paid developer account are required.

## 1. Build the IPA

### Push the repo from Windows

Git is not installed by default. In PowerShell:

```powershell
winget install --id Git.Git -e --source winget
```

Close and reopen PowerShell, then from the project folder:

```powershell
git init
git add .
git commit -m "KeyMapper app"
git branch -M main
```

Create an empty repository on GitHub (public is easiest; macOS minutes are
free), then connect and push:

```powershell
git remote add origin https://github.com/YOUR-NAME/YOUR-REPO.git
git push -u origin main
```

### Run the workflow

1. Open **Actions → iOS IPA → Run workflow** (or push to `main`).
2. Wait for the green check, download the `KeyMapper-ipa` artifact, unzip it.
   You get `KeyMapper.ipa`.

If the workflow fails on `runs-on: macos-26`, change it to `macos-15` and add a
step that selects Xcode 26. Adaptive App Shell needs the iOS 26 SDK.

## 2. Prepare Windows

Install, in this order:

1. **Apple Devices** (or iTunes) from apple.com — gives the USB drivers.
   Do **not** use the Microsoft Store version.
2. **Sideloadly** from sideloadly.io.
3. **AltServer** from altstore.io (optional, for auto-refresh).

Connect the iPad by cable and trust the computer when prompted.

## 3. Sign and install with Sideloadly

1. Drag `KeyMapper.ipa` into Sideloadly.
2. Enter your Apple ID. A free account works.
3. Click **Start**.
4. On the iPad: **Settings → General → VPN & Device Management** → trust your
   Apple ID certificate.
5. If prompted, enable **Settings → Privacy & Security → Developer Mode** and
   reboot.

The app runs for **7 days**.

## 4. Keep it alive with AltStore

A free Apple ID provisioning profile expires after 7 days. AltStore refreshes
it automatically:

1. Install **AltServer** on the same Windows PC.
2. Install **AltStore** on the iPad through AltServer.
3. Keep AltServer running; AltStore refreshes over Wi-Fi.

Free Apple ID limits: 3 sideloaded apps, 10 new App IDs per week, 7-day
expiry. That is fine for one personal app.

## 5. First run

1. Open **KeyMapper**. The app starts on the **Layout** tab with the sample
   profile.
2. Connect a wired USB keyboard (a hub is fine).
3. Open the **Test** tab, tap the canvas once, and press keys. Controls bound
   to those keys light up and the key log records every press and release.
4. Edit controls on the **Layout** tab, manage profiles on **Profiles**, and
   build timed sequences on **Macros**. Everything saves automatically.

## If installation fails

| Symptom | Fix |
| --- | --- |
| App: `integrity could not be verified` | Trust the certificate in VPN & Device Management |
| App: device not detected | Install Apple Devices/iTunes from apple.com; try another cable/port |
| App: `maximum number of apps reached` | Delete another sideloaded app |
| App: provisioning profile expired | Re-sign with Sideloadly or let AltStore refresh |
| Test tab does not react | Tap the canvas to focus capture; make sure the keyboard is wired |

## Optional hardware material

The `firmware/` folder and the hardware docs (`PLAN.md`, `PROTOCOL.md`,
`BOM.md`, `M0-TEST-PLAN.md`) describe an experimental USB HID bridge. They are
not needed to build, install or use the app.
