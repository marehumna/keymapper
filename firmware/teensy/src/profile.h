#pragma once

#include <Arduino.h>

#include "config.h"

enum class ControlType : uint8_t { Tap, Hold, Joystick, Look, Macro };
enum class StepKind : uint8_t { Tap, Hold, Delay };

struct Point {
  float x = 0.5f;
  float y = 0.5f;
};

struct MacroStep {
  StepKind kind = StepKind::Tap;
  Point point;
  uint16_t durationMs = 40;
  uint16_t delayMs = 100;
};

struct Control {
  ControlType type = ControlType::Tap;
  char name[24] = {};
  uint8_t key = 0;          // tap/hold/macro trigger
  uint8_t activation = 0;   // look: key code or mouse activation
  Point point;              // tap point, joystick center, look center
  float radius = 0.08f;     // joystick
  float zoneW = 0.4f;       // look zone size
  float zoneH = 0.4f;
  float sensitivity = 1.0f;
  bool invertY = false;
  uint16_t durationMs = 40;
  uint8_t keys[4] = {};
  uint8_t keyCount = 0;
  MacroStep steps[KM_MAX_STEPS];
  uint8_t stepCount = 0;
};

struct Profile {
  char name[32] = {};
  bool landscape = true;
  uint16_t screenW = 2732;
  uint16_t screenH = 2048;
  Control controls[KM_MAX_CONTROLS];
  uint8_t controlCount = 0;
};

void loadDefaultProfile(Profile& profile);

// Reads /keymapper/profile.json from the Teensy 4.1 SD slot. Returns false if
// there is no card, no file, or the JSON is invalid.
bool loadProfileFromSD(Profile& profile, const char* path = "/keymapper/profile.json");
