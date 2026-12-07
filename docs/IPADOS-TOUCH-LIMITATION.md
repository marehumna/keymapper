# iPadOS and external touch input

## Finding

iPadOS does **not** accept standard USB HID touchscreens. A device that
enumerates as a HID digitizer (Usage Page 0x0D, Usage 0x04, the same descriptor
Windows and Android accept) is ignored as a touch source. The iPad may still
enumerate its keyboard or other interfaces, but contacts never reach apps.

This is a platform restriction, not a descriptor bug. Changing `In Range`,
pressure, report layout, or contact count will not fix it.

Sources:

- Elo Touch Support: "Apple iOS does not support external USB HID touch devices
  on its mobile operating system platform."
  <https://elosupport.elotouch.com/hc/en-us/articles/31650178284951>
- Apple Community (iPadOS 26, Aug 2025): "iPadOS does not support external
  touch-screen monitors."
  <https://discussions.apple.com/thread/256126537>
- Kiosk Pro: "There is currently no way for an iPad to respond to touch
  gestures on a secondary external display."
  <https://support.kioskgroup.com/article/1152-external-screen-overview>
- MIMICS G5: "iPadOS does not accept external HID touch as a valid input
  source" and external touch "requires specialized intermediary hardware that
  translates touch into a form iPadOS accepts."
  <https://mimics-systems.com/how-it-works/why-touchscreens-dont-work-with-ipad/>

## Consequence for this project

The Teensy 4.1 `USB_TOUCHSCREEN` bridge is a standard HID digitizer. On iPadOS
it will enumerate but will not produce app-visible touches. **M0 is expected to
fail, and no firmware change is likely to rescue it.**

The same firmware remains valid for hosts that do accept HID touch:

- Android (phones, tablets, handhelds)
- Windows
- Linux
- macOS (needs a driver; macOS has no built-in HID touchscreen class driver)

## Viable paths for the iPad

### 1. iPhoneMirror on Windows (recommended for keeping the iPad)

[`RayrenSX/iPhoneMirror`](https://github.com/RayrenSX/iPhoneMirror) mirrors and
controls iPhone/iPad over USB. Its documentation states:

- USB touch control requires iPadOS 17.4+, Developer Mode, a matching DDI, and
  Trust This Computer.
- USB/wireless touch control supports key mapping.
- It uses Apple's private CoreDevice/UniversalHID services. No jailbreak, no
  app, no paid developer account.

Trade-offs:

- A Windows PC stays in the loop; the iPad is tethered by USB.
- Private protocol: an iPadOS update can break it.
- Compatibility is device- and OS-specific; verify before relying on it.
- Latency is PC + USB tunnel, not a dedicated HID bridge.

### 2. Retarget the Teensy to Android or Windows

The existing firmware, profile format, joystick, look zone, macros and kill
switch carry over. Only the USB device descriptor and the host OS matter. This
is the most reliable option technically, but it is not an iPad.

### 3. Hardware touch injection

A capacitive stylus on a 2-axis mechanism (or several) physically touches the
iPad. This produces genuine touches in any app, but it is slow, bulky, and
unsuitable for fast games. It is a robotics project, not a keymapper.

### 4. Pointer or controller input instead of touch

iPadOS supports mice, trackpads and MFi/Xbox controllers. Games that accept a
pointer or controller can be played this way, but touch-only games cannot. This
is the only fully supported input path, and it is not a touch keymapper.

## Not available

- Jailbreak: no public iPadOS 26 jailbreak for M-series iPads.
- Private app APIs: require entitlements a free Apple ID cannot sign.
- Smart Connector / Apple Pencil spoofing: position comes from the iPad's own
  digitizer, so it cannot be injected externally.

## Decision

Do not buy the Teensy for the iPad until one of the paths above is chosen and
verified. The current repository is a complete, buildable keymapper for hosts
that accept HID touch.
