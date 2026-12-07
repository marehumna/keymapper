// M0 test: prove iPadOS 26 accepts the Teensy's touchscreen.
//
// Flash with: pio run -e teensy41_test -t upload
// Connect the Teensy device (micro-USB) port to the iPad, open a drawing app,
// and watch the serial monitor.
//
// 12-second loop:
//   0      tap center
//   1..9   9-point grid (10 %, 50 %, 90 % on both axes)
//   10     3 simultaneous contacts
//   11     all released
//
// Each step releases every finger, waits REPRESS_MS, then presses. The Teensy
// core needs at least 12 ms between a release and a new press on the same
// finger; without the gap the host can keep a stale contact.

#include <Arduino.h>
#include <usb_touch.h>

static const uint32_t STEP_MS = 1000;
static const uint32_t REPRESS_MS = 25;

static uint32_t lastStepAt = 0;
static uint32_t pressAt = 0;
static uint8_t step = 0;
static uint8_t pendingStep = 0;
static bool pressPending = false;

static void press(uint8_t finger, float x, float y) {
  TouchscreenUSB.press(finger, static_cast<uint32_t>(x * 32767.0f),
                       static_cast<uint32_t>(y * 32767.0f), 128);
}

static void releaseAll() {
  for (uint8_t finger = 0; finger < 5; ++finger) {
    TouchscreenUSB.release(finger);
  }
}

static void applyPress(uint8_t which) {
  if (which == 0) {
    press(0, 0.5f, 0.5f);
    Serial.println("tap center");
  } else if (which <= 9) {
    const uint8_t index = which - 1;
    const float x = index % 3 == 0 ? 0.1f : (index % 3 == 1 ? 0.5f : 0.9f);
    const float y = index / 3 == 0 ? 0.1f : (index / 3 == 1 ? 0.5f : 0.9f);
    press(0, x, y);
    Serial.printf("grid %u: %.1f / %.1f\n", index + 1, x, y);
  } else if (which == 10) {
    press(0, 0.16f, 0.75f);
    press(1, 0.72f, 0.50f);
    press(2, 0.90f, 0.82f);
    Serial.println("3 contacts: joystick + look + fire");
  } else {
    Serial.println("release");
  }
}

void setup() {
  Serial.begin(115200);
  delay(200);
  Serial.println();
  Serial.println("KeyMapper touch test");
  Serial.println("center -> 9-point grid -> 3 contacts -> release");
  TouchscreenUSB.begin();
}

void loop() {
  const uint32_t now = millis();

  if (pressPending && static_cast<int32_t>(now - pressAt) >= 0) {
    pressPending = false;
    applyPress(pendingStep);
  }

  if (now - lastStepAt < STEP_MS) {
    delay(1);
    return;
  }
  lastStepAt = now;

  // Lift everything, then schedule the next contact after the core's
  // release-to-press guard time.
  releaseAll();
  pendingStep = step;
  pressPending = true;
  pressAt = now + REPRESS_MS;

  step = (step + 1) % 12;
  delay(1);
}
