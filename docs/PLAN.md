# KeyMapper — architecture and plan

> **Historical / parked.** The shipped product is the standalone SwiftUI app in
> [`../KeyMapper.swiftpm`](../KeyMapper.swiftpm), which runs in Swift
> Playgrounds on the iPad and needs no hardware. This document describes the
> earlier HID-bridge plan and is kept for reference only.

> **Status: blocked on iPadOS.** iPadOS does not accept external USB HID
> touchscreens, so the HID bridge described below does **not** produce touches
> on an iPad. See [IPADOS-TOUCH-LIMITATION.md](IPADOS-TOUCH-LIMITATION.md).
> The design remains valid for Android, Windows, Linux and macOS. Do not buy
> the Teensy for the iPad until the host decision is made.

## Problem

A stock iPadOS app cannot inject touches into another app. The public APIs
(`UIEvent`, `UIPointerInteraction`, accessibility, `IOHIDEventSystem`) do not
expose touch injection. Private APIs need entitlements a free Apple ID cannot
sign, and M1/M2 iPadOS 26 has no jailbreak.

A USB HID digitizer is the obvious bridge, but iPadOS ignores standard HID
touch devices at the platform level (Elo, Apple Community, Kiosk Pro and MIMICS
all document this). On an iPad, the only free no-jailbreak path found so far is
Apple's private CoreDevice/UniversalHID service, driven from a Windows PC by
[`iPhoneMirror`](https://github.com/RayrenSX/iPhoneMirror). That is a PC-in-the-
loop design, not this standalone bridge.

On hosts that do accept HID touch (Android, Windows, Linux), the bridge below
works as designed.

A passive USB-C hub cannot do this. The UGREEN 9-in-1 hub is a pass-through:
it forwards the keyboard/mouse you plug into it, and carries HDMI/Ethernet/
power, but it has no CPU or firmware and no HID identity of its own.

## Architecture

```
 wired keyboard ─┐
                 ├─ Teensy 4.1 USB host port
 wired mouse ────┘        |
                    profile engine
                          |
        Teensy 4.1 USB device port (Keyboard/Touchscreen)
                          |
                 UGREEN 9-in-1 hub (passive)
                          |
             Android / Windows / Linux host
             (iPadOS ignores HID touch)
```

### Why the Teensy 4.1

- Two **independent** USB controllers: one device port for the iPad, one host
  port for the keyboard/mouse. Most cheap boards have a single controller and
  cannot be host and device simultaneously.
- Teensyduino ships a `USB_TOUCHSCREEN` type: keyboard + 10-finger multitouch
  + serial emulation, with a `TouchscreenUSB` API. No core patching.
- `USBHost_t36` handles keyboards, mice and hubs on the host port.
- The micro-SD slot can hold the profile JSON.

### iPad app

- SwiftUI, Adaptive App Shell from
  [Apple-Design-Templates](https://github.com/mikonyaa/Apple-Design-Templates)
  (MIT).
- Editor only: profiles, layout, macros, calibration, diagnostics.
- Does not emit input. It will later export the profile JSON (SD card first,
  Wi-Fi/WebSocket later).

## Input semantics

| Control | Behavior |
| --- | --- |
| Tap | On key down, press a contact at the point for `durationMs`, then lift. |
| Hold | Press while the key is down; lift on release. |
| Joystick | First direction key presses at center; contact moves to direction × radius; on release it returns to center, then lifts ~20 ms later. |
| Look | Inactive until the activation key/button is held. On activation, touch down at zone center. Mouse delta moves the contact. At the zone edge, lift and re-touch at center after 15 ms. Lift on deactivation. |
| Macro | Runs tap/hold/delay steps on the free tap fingers. |

- 5 simultaneous contacts: joystick (0), look (1), taps/holds/macros (2–4).
- Coordinates normalized 0…1, landscape by default.
- Kill switch: hold Esc 2 s → lift every contact and disable mapping. Release
  Esc to re-enable.
- The Teensy core assigns a new contact ID on every 0→pressure transition, so
  the engine waits 15 ms after a release before reusing that finger.

## Milestones

| Milestone | Deliverable | Gate |
| --- | --- | --- |
| **M0** | Teensy `teensy41_test` as a generic digitizer | iPadOS 26 accepts it; taps land; 3 contacts; < ~20 ms perceived latency |
| **M1** | Full engine + keyboard/mouse host | Joystick, look, taps, holds and macros work in a real game |
| **M2** | App profile export + SD sync | Edit on iPad, copy JSON to the Teensy SD card, play |
| **M3** | Calibration | 9-point calibration corrects offset/scale per orientation |
| **M4** | Reliability | Kill switch, reconnect, watchdog, boot without a PC |
| **M5** | Enclosure | Case, strain relief, one cable to the iPad |

M0 is the go/no-go gate. Do not build the final enclosure before it passes.

> **iPadOS note:** M0 is expected to fail on an iPad for the platform reason
> above. Run it only if you want to confirm the limitation on your device, or
> run it against an Android/Windows host where the bridge is supported.

## Decisions

- **HID bridge over private APIs.** True touches, no jailbreak, no
  entitlements, works with any app or game on hosts that accept HID touch.
  **Not iPadOS:** iPadOS ignores external HID digitizers.
- **Single Teensy 4.1.** The UGREEN hub stays for power/HDMI/Ethernet but is
  not part of the input path. No Pi, no second board.
- **Landscape only.** Matches the target games; portrait can come later.
- **Profile on SD.** The app cannot write the Teensy's SD card directly, so
  M2 uses the Files app + a card reader, or a future Wi-Fi link.
- **Free install path.** GitHub Actions macOS runner builds an unsigned
  `.ipa`; Sideloadly installs it; AltStore refreshes the 7-day provisioning.
- **No anti-cheat evasion.** The bridge emits standard HID reports. Some games
  may treat synthetic touchscreens as unusual; that is a compatibility
  question, not something the project tries to hide.

## Risks

| Risk | Mitigation |
| --- | --- |
| iPadOS ignores external HID touch entirely (confirmed platform limitation) | Use Android/Windows/Linux, or the iPhoneMirror PC bridge for the iPad |
| Host port power (500 mA) browns out | Use a powered hub on the host port |
| USB device + host interference | They are separate controllers; keep the host wiring short |
| Input latency | 1 kHz host polling + 1 kHz device SOF; no Wi-Fi in the path |
| Free provisioning expiry | AltStore + AltServer auto-refresh |
| Contact leaks | Kill switch, `panic()` on disable, release-all on boot |

## Repository layout

```
app/              SwiftUI editor (XcodeGen)
firmware/teensy/  single-board firmware + M0 touch test
protocol/         profile schema + sample
docs/             plan, BOM, install, test plan
```
