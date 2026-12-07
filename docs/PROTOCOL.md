# Protocol

Three things are defined here:

1. The **profile JSON** the app edits and the Teensy reads.
2. The **USB HID reports** the Teensy sends to the iPad.
3. The future **app ↔ bridge** link.

## Profile JSON

Schema: `protocol/profile.schema.json`. Sample: `protocol/profile.sample.json`.
On the Teensy it lives at `/keymapper/profile.json` on the micro-SD card.

```json
{
  "version": 1,
  "name": "Sample Shooter",
  "orientation": "landscape",
  "screen": {"width": 2732, "height": 2048},
  "controls": [
    {"id":"joy","type":"joystick","name":"Move","keys":["W","A","S","D"],
     "center":{"x":0.16,"y":0.75},"radius":0.08},
    {"id":"look","type":"look","name":"Look","activation":"AltLeft",
     "zone":{"x":0.52,"y":0.28,"w":0.40,"h":0.44},"sensitivity":1.0},
    {"id":"fire","type":"tap","name":"Fire","key":"Space",
     "point":{"x":0.90,"y":0.82},"durationMs":40}
  ]
}
```

Rules:

- All coordinates are normalized `0…1`, relative to the screen in the
  profile's orientation.
- `look.zone` is `{x, y, w, h}`; the contact starts at its center.
- `joystick.keys` are direction keys. WASD and the arrow keys are recognized;
  diagonals combine.
- `macro.steps` are `tap`, `hold` or `delay`; `tap`/`hold` use `point` and
  `durationMs`, `delay` uses `ms`.
- `activation` can be a key name or `LeftMouse` / `RightMouse` / `MiddleMouse`.
- Unknown fields are ignored by the firmware.

## USB device: Keyboard/Touchscreen

The Teensy uses the Teensyduino `USB_TOUCHSCREEN` type. It presents:

- a boot keyboard,
- a 10-finger multitouch digitizer,
- serial emulation and media keys (unused).

### Touch report — 9 bytes, one finger per report

| Offset | Size | Field |
| --- | --- | --- |
| 0 | 1 | Contact identifier (bit 0 = Tip Switch) |
| 1 | 1 | Pressure (0 = lift) |
| 2 | 2 | X, little-endian, 0–32767 |
| 4 | 2 | Y, little-endian, 0–32767 |
| 6 | 2 | Scan time, little-endian |
| 8 | 1 | Contact count (first contact of a scan only) |

The core sends one finger per USB frame and cycles through the 10 fingers.
The engine uses five:

| Finger | Owner |
| --- | --- |
| 0 | Joystick |
| 1 | Look |
| 2–4 | Taps, holds, macros |

The core assigns a new contact identifier on every 0→pressure transition. It
recommends at least 12 ms between a release and a new press on the same
finger; the engine uses 15 ms.

### Keyboard report — 8 bytes

| Offset | Size | Field |
| --- | --- | --- |
| 0 | 1 | Modifier bitmask (LCtrl=1, LShift=2, LAlt=4, LGUI=8, RCtrl=16, RShift=32, RAlt=64, RGUI=128) |
| 1 | 1 | Reserved (`0`) |
| 2–7 | 6 | Pressed key usages, `0` padded |

Mapped keys are consumed by the engine. Unmapped keys are forwarded so the
iPad still sees normal typing.

## App ↔ bridge

The app is an editor and dashboard only. It never sends input events.

Current path: the app exports the profile JSON, the user copies it to the
Teensy SD card as `/keymapper/profile.json`, and reboots the Teensy.

Planned path: WebSocket on port 8765, Bonjour service `_keymapper._tcp`:

```json
{"op":"hello","proto":1}
{"op":"profile","profile":{...}}
{"op":"calibration","points":[[x,y], ...]}
{"op":"status","contacts":2,"keys":["W"],"fps":120}
```

A Wi-Fi link is not part of the input path.

## Appendix: alternative 47-byte descriptor

If iPadOS rejects the Teensy core descriptor, this is the fallback layout from
the earlier prototype: one report with all five contacts, report ID 1, 47
bytes.

| Offset | Size | Field |
| --- | --- | --- |
| 0 | 1 | Report ID (`0x01`) |
| 1 | 1 | Contact count (0–5) |
| 2 + 9·n | 1 | Contact ID (0–4) |
| 3 + 9·n | 1 | Flags: bit 0 Tip Switch, bit 1 In Range |
| 4 + 9·n | 2 | X, little-endian, 0–32767 |
| 6 + 9·n | 2 | Y, little-endian, 0–32767 |
| 8 + 9·n | 1 | Tip pressure |
| 9 + 9·n | 1 | Width |
| 10 + 9·n | 1 | Height |

Inactive contacts are still present with flags `0x00`. This requires editing
the Teensy core's `usb_desc.c` and `usb_touch.c`, so only do it if M0 fails.
