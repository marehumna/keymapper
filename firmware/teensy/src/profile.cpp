#include "profile.h"

#include <ArduinoJson.h>
#include <SD.h>
#include <string.h>

#include "keys.h"

namespace {

ControlType typeFromString(const char* value) {
  if (strcmp(value, "joystick") == 0) return ControlType::Joystick;
  if (strcmp(value, "look") == 0) return ControlType::Look;
  if (strcmp(value, "macro") == 0) return ControlType::Macro;
  if (strcmp(value, "hold") == 0) return ControlType::Hold;
  return ControlType::Tap;
}

StepKind stepFromString(const char* value) {
  if (strcmp(value, "delay") == 0) return StepKind::Delay;
  if (strcmp(value, "hold") == 0) return StepKind::Hold;
  return StepKind::Tap;
}

Point readPoint(JsonVariantConst value, Point fallback) {
  if (!value.is<JsonObjectConst>()) {
    return fallback;
  }
  Point point;
  point.x = value["x"] | fallback.x;
  point.y = value["y"] | fallback.y;
  return point;
}

void parseControl(JsonObjectConst source, Control& control) {
  const char* type = source["type"] | "tap";
  control.type = typeFromString(type);

  const char* name = source["name"] | "Control";
  strlcpy(control.name, name, sizeof(control.name));

  control.key = keyCodeFromName(source["key"] | "");
  control.activation = keyCodeFromName(source["activation"] | "");
  control.point = readPoint(source["point"], control.point);
  control.sensitivity = source["sensitivity"] | 1.0f;
  control.invertY = source["invertY"] | false;
  control.durationMs = source["durationMs"] | 40;

  switch (control.type) {
    case ControlType::Joystick: {
      control.point = readPoint(source["center"], control.point);
      control.radius = source["radius"] | 0.08f;
      JsonArrayConst keys = source["keys"].as<JsonArrayConst>();
      for (JsonVariantConst key : keys) {
        const char* keyName = key.as<const char*>();
        if (!keyName || control.keyCount >= 4) {
          continue;
        }
        uint8_t code = keyCodeFromName(keyName);
        if (code) {
          control.keys[control.keyCount++] = code;
        }
      }
      break;
    }

    case ControlType::Look: {
      JsonVariantConst zone = source["zone"];
      if (zone.is<JsonObjectConst>()) {
        float x = zone["x"] | 0.5f;
        float y = zone["y"] | 0.5f;
        float w = zone["w"] | 0.4f;
        float h = zone["h"] | 0.4f;
        control.point.x = x + w * 0.5f;
        control.point.y = y + h * 0.5f;
        control.zoneW = w;
        control.zoneH = h;
      }
      break;
    }

    case ControlType::Macro: {
      JsonArrayConst steps = source["steps"].as<JsonArrayConst>();
      for (JsonObjectConst step : steps) {
        if (control.stepCount >= KM_MAX_STEPS) {
          break;
        }
        MacroStep& target = control.steps[control.stepCount++];
        target.kind = stepFromString(step["type"] | "tap");
        target.point = readPoint(step["point"], control.point);
        target.durationMs = step["durationMs"] | 40;
        target.delayMs = step["ms"] | 100;
      }
      break;
    }

    case ControlType::Tap:
    case ControlType::Hold:
      break;
  }
}

bool parseProfile(JsonObjectConst root, Profile& profile) {
  profile = Profile{};

  const char* name = root["name"] | "KeyMapper";
  strlcpy(profile.name, name, sizeof(profile.name));

  const char* orientation = root["orientation"] | "landscape";
  profile.landscape = strcmp(orientation, "portrait") != 0;
  profile.screenW = root["screen"]["width"] | 2732;
  profile.screenH = root["screen"]["height"] | 2048;

  JsonArrayConst controls = root["controls"].as<JsonArrayConst>();
  for (JsonObjectConst source : controls) {
    if (profile.controlCount >= KM_MAX_CONTROLS) {
      break;
    }
    parseControl(source, profile.controls[profile.controlCount]);
    profile.controlCount++;
  }

  return profile.controlCount > 0;
}

Control makeTap(const char* name, uint8_t key, float x, float y) {
  Control control;
  control.type = ControlType::Tap;
  strlcpy(control.name, name, sizeof(control.name));
  control.key = key;
  control.point = {x, y};
  control.durationMs = 40;
  return control;
}

}  // namespace

void loadDefaultProfile(Profile& profile) {
  profile = Profile{};
  strlcpy(profile.name, "Sample Shooter", sizeof(profile.name));
  profile.landscape = true;
  profile.screenW = 2732;
  profile.screenH = 2048;

  Control joystick;
  joystick.type = ControlType::Joystick;
  strlcpy(joystick.name, "Move", sizeof(joystick.name));
  joystick.point = {0.16f, 0.75f};
  joystick.radius = 0.08f;
  joystick.keys[0] = 26;  // W
  joystick.keys[1] = 4;   // A
  joystick.keys[2] = 22;  // S
  joystick.keys[3] = 7;   // D
  joystick.keyCount = 4;
  profile.controls[profile.controlCount++] = joystick;

  Control look;
  look.type = ControlType::Look;
  strlcpy(look.name, "Look", sizeof(look.name));
  look.activation = 226;  // AltLeft
  look.point = {0.72f, 0.50f};
  look.zoneW = 0.40f;
  look.zoneH = 0.44f;
  look.sensitivity = 1.0f;
  profile.controls[profile.controlCount++] = look;

  profile.controls[profile.controlCount++] = makeTap("Fire", 44, 0.90f, 0.82f);    // Space
  profile.controls[profile.controlCount++] = makeTap("Reload", 21, 0.80f, 0.82f);  // R

  Control macro;
  macro.type = ControlType::Macro;
  strlcpy(macro.name, "Heal", sizeof(macro.name));
  macro.key = 9;  // F
  macro.point = {0.70f, 0.88f};
  macro.steps[0] = {StepKind::Tap, {0.80f, 0.82f}, 40, 0};
  macro.steps[1] = {StepKind::Delay, {0.5f, 0.5f}, 0, 120};
  macro.steps[2] = {StepKind::Tap, {0.90f, 0.82f}, 40, 0};
  macro.stepCount = 3;
  profile.controls[profile.controlCount++] = macro;
}

bool loadProfileFromSD(Profile& profile, const char* path) {
  if (!SD.begin(BUILTIN_SDCARD)) {
    return false;
  }

  File file = SD.open(path, FILE_READ);
  if (!file) {
    return false;
  }

  JsonDocument document;
  DeserializationError error = deserializeJson(document, file);
  file.close();
  if (error) {
    return false;
  }

  return parseProfile(document.as<JsonObjectConst>(), profile);
}
