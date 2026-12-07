# Teensy 4.1 firmware

One board, two USB roles:

| Port | Role |
| --- | --- |
| Micro-USB (device) | Enumerates to the iPad as **Keyboard/Touchscreen** |
| 5-pin host header | Reads the wired keyboard and mouse |

The Teensy 4.1 is one of the few boards with two independent USB controllers,
so it can be host and device at the same time.

## Build and flash

Install [PlatformIO](https://platformio.org/) (VS Code extension or CLI), then:

```bash
cd firmware/teensy

pio run -e teensy41_test -t upload   # M0: touch test only
pio run -e teensy41 -t upload        # full keymapper
```

`USB_TOUCHSCREEN` exposes the Teensy HID serial emulation, not a CDC COM port.
Use the Arduino IDE / Teensyduino serial monitor if you want the log;
`pio device monitor` will not see it.

The build selects the Teensyduino **USB_TOUCHSCREEN** type:
keyboard + 10-finger multitouch + serial emulation. No core files are edited.

## Wiring

```
Teensy 4.1 host header (5V, D-, D+, GND, GND)
        |
        +-- USB-A female adapter / PJRC USB host cable
                |
                +-- keyboard
                +-- mouse (or a small powered hub)

Teensy 4.1 micro-USB (device)
        |
        +-- USB-A port on the UGREEN hub
                |
                +-- USB-C to iPad
```

- The host port's 5 V is current-limited to 500 mA and is enabled by
  `USBHost.begin()`. A wireless receiver is fine; two wired devices may need a
  powered hub.
- Do **not** plug the keyboard/mouse into the UGREEN hub's USB-A ports. The
  iPad would see them directly and the Teensy would never read them.
- The Teensy is powered through its device port by the hub/iPad.

## Profile

At boot the firmware tries `/keymapper/profile.json` on the Teensy 4.1
micro-SD card. If that fails, it uses the built-in *Sample Shooter* profile.

The JSON format is [protocol/profile.sample.json](../../protocol/profile.sample.json)
(see [docs/PROTOCOL.md](../../docs/PROTOCOL.md)). The app does not export it
yet; for now, copy the sample and edit it on a PC.

## Controls in the built-in profile

| Input | Action |
| --- | --- |
| W/A/S/D | Virtual joystick at (0.16, 0.75) |
| Left Alt (hold) | Look zone at (0.72, 0.50); mouse moves the contact |
| Space | Tap Fire at (0.90, 0.82) |
| R | Tap Reload at (0.80, 0.82) |
| F | Macro: tap Reload, delay, tap Fire |
| Hold Esc 2 s | Lift all contacts and disable mapping |

Release Esc to re-enable mapping.

## Engine behavior

- 5 contacts: joystick (finger 0), look (finger 1), taps/holds/macros (2–4).
- Joystick: press at center, move to direction × radius, return to center, then
  lift 20 ms after release.
- Look: touch down at zone center only while the activation key/button is held.
  Mouse delta moves the contact. At the zone edge it lifts and re-touches at
  center after 15 ms.
- Taps/holds/macros use the three remaining fingers; a release always waits
  15 ms before the same finger is pressed again, because the Teensy core
  assigns a new contact ID on each press.
- Unmapped keys are forwarded to the iPad as a normal 6-key-rollover keyboard.

## M0 test

`teensy41_test` runs a 3-phase loop: tap center, two contacts, release. Open a
drawing app on the iPad and confirm the dots appear. If the iPad ignores the
device, see the fallback notes in
[docs/M0-TEST-PLAN.md](../../docs/M0-TEST-PLAN.md).

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| iPad shows "accessory not supported" | Try a different cable/hub port; confirm `USB_TOUCHSCREEN` is the selected type |
| No touches | Check the device port is the micro-USB (not the host header) and that the firmware is the test build |
| Keyboard/mouse not found | `USBHost.begin()` must run; check host wiring and 5 V |
| Stuck contact | Hold Esc 2 s; the engine lifts all fingers |
| Profile ignored | Path must be `/keymapper/profile.json`; the log needs the Teensyduino serial monitor |
