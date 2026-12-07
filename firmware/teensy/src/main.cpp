// KeyMapper — single-board Teensy 4.1 bridge.
//
// Host side:  wired keyboard/mouse on the Teensy 4.1 USB host port.
// Device side: the Teensy enumerates as "Keyboard/Touchscreen" on the iPad.
//
// The UGREEN hub stays between the Teensy device port and the iPad for
// charging/HDMI/Ethernet. It is not part of the input path.

#include <Arduino.h>
#include <USBHost_t36.h>
#include <usb_touch.h>

#include "engine.h"
#include "profile.h"

USBHost usb;
USBHub hub(usb);
KeyboardController keyboard(usb);
MouseController mouse(usb);

Profile profile;
Engine engine;

// USBHost_t36 reports modifier keys to the raw callbacks as 103..110
// (LeftCtrl..RightGUI). The engine, the profile format and the Teensy
// keyboard API all use the HID usage range 224..231, so translate here.
uint8_t translateKey(uint8_t code) {
  if (code >= 103 && code <= 110) {
    return static_cast<uint8_t>(224 + (code - 103));
  }
  return code;
}

void onRawPress(uint8_t code) {
  engine.onKey(translateKey(code), true);
}

void onRawRelease(uint8_t code) {
  engine.onKey(translateKey(code), false);
}

void setup() {
  Serial.begin(115200);
  delay(200);

  Serial.println();
  Serial.println("KeyMapper Teensy 4.1");

  if (loadProfileFromSD(profile)) {
    Serial.printf("Profile from SD: %s (%u controls)\n", profile.name,
                  profile.controlCount);
  } else {
    loadDefaultProfile(profile);
    Serial.printf("Built-in profile: %s (%u controls)\n", profile.name,
                  profile.controlCount);
  }

  engine.begin(profile);

  keyboard.attachRawPress(onRawPress);
  keyboard.attachRawRelease(onRawRelease);

  usb.begin();
  TouchscreenUSB.begin();

  Serial.println("Ready. Hold Esc for 2 s to disable mapping.");
}

void loop() {
  usb.Task();

  // MouseController is polled. The buttons are read before clearing: the
  // engine keeps the last report's button mask, so a held button stays held
  // even when the mouse stops moving and stops sending reports.
  if (mouse.available()) {
    const int dx = mouse.getMouseX();
    const int dy = mouse.getMouseY();
    const uint32_t buttons = mouse.getButtons();
    mouse.mouseDataClear();
    engine.onMouse(dx, dy, buttons);
  }

  engine.tick(millis());
}
