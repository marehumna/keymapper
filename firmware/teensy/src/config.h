#pragma once

#include <Arduino.h>

// Profile limits (fixed arrays keep the engine allocation-free).
#define KM_MAX_CONTROLS 24
#define KM_MAX_STEPS 8
#define KM_TAP_SLOTS 3
#define KM_MAX_MACROS 4

// The Teensy core exposes 10 touch fingers. We use five:
//   0 joystick, 1 look, 2..4 taps/holds/macros.
#define KM_FINGER_JOYSTICK 0
#define KM_FINGER_LOOK 1
#define KM_FINGER_TAP0 2
#define KM_FINGER_TAP_LAST 4
#define KM_FINGER_COUNT 5

// Timing. The core requires >= 12 ms between a release and a new press on the
// same finger so the host sees a new contact identifier.
#define KM_REPRESS_MS 15
#define KM_JOYSTICK_CENTER_MS 8
#define KM_JOYSTICK_RELEASE_MS 20
#define KM_TAP_MIN_MS 8
#define KM_MACRO_GAP_MS 20

// Kill switch.
#define KM_ESC 41
#define KM_KILL_HOLD_MS 2000

// Coordinate space reported to the iPad.
#define KM_SCREEN_W 2732.0f
#define KM_SCREEN_H 2048.0f
