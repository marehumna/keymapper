# Bill of materials

> **Optional / parked.** The KeyMapper app (`../KeyMapper.swiftpm`) needs none of
> this. The list only applies if you revisit the experimental HID bridge.

Prices are approximate. Buy the Teensy from PJRC or an authorized reseller;
counterfeits are common.

## Required

| Part | Qty | Approx. | Notes |
| --- | --- | --- | --- |
| Teensy 4.1 | 1 | $32 | Two independent USB controllers; micro-SD slot |
| USB host cable/adapter for Teensy 4.1 | 1 | $5–8 | PJRC's 5-pin host cable, or a 5-pin header + USB-A female breakout |
| Micro-USB **data** cable | 1 | $5 | Teensy device port to the hub/iPad |
| UGREEN 9-in-1 USB-C hub | 1 | owned | Passive: power/HDMI/Ethernet; not a touchscreen emulator |
| Wired keyboard + mouse | 1 each | owned | Or a combo with one USB receiver |

## Recommended

| Part | Qty | Approx. | Notes |
| --- | --- | --- | --- |
| Powered USB-A hub | 1 | $15 | For two wired devices on the Teensy host port; the Teensy host port is limited to 500 mA |
| microSD card, 8–32 GB | 1 | $8 | Holds `/keymapper/profile.json`; FAT32 |
| USB-C to USB-A adapter | 1 | $10 | For testing the Teensy directly on the iPad |
| 5-pin header | 1 | $1 | Solder to the Teensy host pads if not already fitted |

## Wiring summary

```
Keyboard/mouse -> Teensy host header (5V, D-, D+, GND)
Teensy micro-USB -> UGREEN hub USB-A -> iPad USB-C
```

The Teensy host port's 5 V is switched on by `USBHost.begin()` and limited to
500 mA. A wireless receiver is fine. Two wired devices may need the powered
hub.

## Not needed

- A Raspberry Pi or any second board.
- A Mac. Builds run on GitHub Actions.
- A paid Apple Developer account. A free Apple ID is enough for personal use.
- A jailbreak. The bridge works at the USB layer.

## Cables matter

- The Teensy device port is the **micro-USB** connector, not the 5-pin host
  header.
- Use a data cable, not charge-only.
- If the iPad says "accessory not supported", try a different cable and a
  different hub port before changing firmware.
