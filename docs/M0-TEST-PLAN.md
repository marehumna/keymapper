# M0 test plan — does the host accept the Teensy touchscreen?

M0 uses the **Teensy 4.1 alone**. No app, no keyboard/mouse mapping. The goal
is one answer: does the host's OS accept the Teensy's `USB_TOUCHSCREEN`
descriptor as a real touchscreen?

> **iPadOS warning:** iPadOS is expected to ignore it. See
> [IPADOS-TOUCH-LIMITATION.md](IPADOS-TOUCH-LIMITATION.md). Run M0 on Android
> or Windows to validate the bridge; on an iPad it is only a confirmation of
> the platform limitation.

If the answer is no, stop and iterate the descriptor before building anything
else.

## Hardware

- Teensy 4.1.
- Micro-USB **data** cable to the UGREEN hub (or directly to the iPad).
- UGREEN 9-in-1 hub (optional for M0; direct is fine).
- A drawing app on the iPad (Notes, Freeform, or a paint app).
- A PC with PlatformIO for flashing.

## Flash the test firmware

```bash
cd firmware/teensy
pio run -e teensy41_test -t upload
```

`USB_TOUCHSCREEN` uses the Teensy HID serial emulation, not a CDC COM port,
so `pio device monitor` will not find it. Judge M0 from the iPad itself. If you
want the log, open the Arduino IDE / Teensyduino serial monitor (it speaks the
HID serial emulation) or add a temporary USB type with CDC for debugging.

The test loops every second:

1. Tap the center.
2. Sweep a 9-point grid (10 %, 50 %, 90 % on both axes).
3. Hold three contacts (joystick, look, fire) for one second.
4. Release.

## Connect

1. Plug the Teensy's **micro-USB** (device) port into the hub's USB-A port, or
   directly into the iPad with a USB-C adapter.
2. Do not use the 5-pin host header for this test.
3. Open a drawing app.

## Tests

### T1 — enumeration

- [ ] The iPad does not show "accessory not supported".
- [ ] The iPad shows no warning dialog when the Teensy is plugged in.
- [ ] In a text field, the on-screen keyboard hides (the keyboard interface enumerated).

### T2 — single tap

- [ ] A dot appears at the center of the drawing canvas.
- [ ] It is a real touch, not a pointer hover.

### T3 — coordinate mapping

The grid phase taps 10 %, 50 % and 90 % on both axes:

- [ ] The contacts land in the expected quadrants.
- [ ] No axis is inverted.
- [ ] Edges are reachable.

### T4 — two contacts

- [ ] Both dots appear at once.
- [ ] They do not steal each other's identity.

### T5 — three contacts

The test already presses fingers 0, 1 and 2 together for about one second.

- [ ] All three register.
- [ ] No contact jumps or disappears.

### T6 — latency

Use a 240 fps phone slow-mo:

- [ ] Press to visible touch is under ~20 ms (about 5 frames).

## Pass criteria

M0 passes if T2, T3, T4, T5 and T6 pass. T1 must pass for any of them to mean
anything.

## If it fails

The built-in descriptor is in the Teensy core
(`teensy4/usb_desc.c`, `multitouch_report_desc`). Fallbacks, in order:

1. **Nothing enumerates.** Check the cable, the hub port, and that
   `USB_TOUCHSCREEN` is the selected USB type. Try direct to the iPad.
2. **Enumerates but no touches.** Edit `multitouch_report_desc`:
   - add `Usage (Contact Count Maximum)` as a feature report (already present),
   - try `Tip Pressure` instead of `Pressure`,
   - add a `Physical` collection,
   - test a 1-finger descriptor first.
3. **Touches look like a mouse.** Confirm the top-level usage is
   `Touch Screen` (0x04), not `Touch Pad` (0x05), and that `Tip Switch` and
   `In Range` are present.
4. **Still rejected.** Replace the core's multitouch report with the 47-byte
   5-contact layout (single report, all contacts, report ID 1). The layout is
   in the appendix of [docs/PROTOCOL.md](PROTOCOL.md).

Record the working descriptor and iPadOS version in
[docs/M0-RESULTS.md](M0-RESULTS.md). Do not lose it.
