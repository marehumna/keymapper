#include "keys.h"

#include <string.h>
#include <strings.h>

namespace {

struct KeyName {
  const char* name;
  uint8_t code;
};

// HID keyboard/keypad usage IDs. Names match protocol/profile.schema.json.
const KeyName KEY_NAMES[] = {
    {"A", 4},   {"B", 5},   {"C", 6},   {"D", 7},   {"E", 8},   {"F", 9},
    {"G", 10},  {"H", 11},  {"I", 12},  {"J", 13},  {"K", 14},  {"L", 15},
    {"M", 16},  {"N", 17},  {"O", 18},  {"P", 19},  {"Q", 20},  {"R", 21},
    {"S", 22},  {"T", 23},  {"U", 24},  {"V", 25},  {"W", 26},  {"X", 27},
    {"Y", 28},  {"Z", 29},

    {"1", 30},  {"2", 31},  {"3", 32},  {"4", 33},  {"5", 34},
    {"6", 35},  {"7", 36},  {"8", 37},  {"9", 38},  {"0", 39},

    {"Enter", 40},       {"Return", 40},     {"Escape", 41},      {"Esc", 41},
    {"Backspace", 42},   {"Tab", 43},        {"Space", 44},
    {"Minus", 45},       {"Equal", 46},      {"BracketLeft", 47},
    {"BracketRight", 48}, {"Backslash", 49}, {"Semicolon", 51},
    {"Quote", 52},       {"Backquote", 53},  {"Comma", 54},
    {"Period", 55},      {"Slash", 56},      {"CapsLock", 57},

    {"F1", 58},  {"F2", 59},  {"F3", 60},  {"F4", 61},  {"F5", 62},
    {"F6", 63},  {"F7", 64},  {"F8", 65},  {"F9", 66},  {"F10", 67},
    {"F11", 68}, {"F12", 69},

    {"PrintScreen", 70}, {"ScrollLock", 71}, {"Pause", 72},
    {"Insert", 73},      {"Home", 74},       {"PageUp", 75},
    {"Delete", 76},      {"End", 77},        {"PageDown", 78},
    {"ArrowRight", 79},  {"ArrowLeft", 80},  {"ArrowDown", 81},
    {"ArrowUp", 82},

    {"ControlLeft", 224},  {"ShiftLeft", 225},
    {"AltLeft", 226},      {"MetaLeft", 227},
    {"ControlRight", 228}, {"ShiftRight", 229},
    {"AltRight", 230},     {"MetaRight", 231},

    {"LeftMouse", KM_MOUSE_LEFT},
    {"RightMouse", KM_MOUSE_RIGHT},
    {"MiddleMouse", KM_MOUSE_MIDDLE},
};

}  // namespace

uint8_t keyCodeFromName(const char* name) {
  if (!name || !*name) {
    return 0;
  }
  for (const KeyName& entry : KEY_NAMES) {
    if (strcasecmp(entry.name, name) == 0) {
      return entry.code;
    }
  }
  return 0;
}

bool isModifierKey(uint8_t code) {
  return code >= 224 && code <= 231;
}

uint8_t modifierBit(uint8_t code) {
  return isModifierKey(code) ? static_cast<uint8_t>(code - 224) : 0;
}

bool isMouseActivation(uint8_t code) {
  return code >= KM_MOUSE_LEFT;
}

uint8_t mouseButtonMask(uint8_t code) {
  switch (code) {
    case KM_MOUSE_LEFT:
      return 1;
    case KM_MOUSE_RIGHT:
      return 2;
    case KM_MOUSE_MIDDLE:
      return 4;
    default:
      return 0;
  }
}

bool directionForKey(uint8_t code, float& dx, float& dy) {
  switch (code) {
    case 26:  // W
    case 82:  // ArrowUp
      dy -= 1.0f;
      return true;
    case 22:  // S
    case 81:  // ArrowDown
      dy += 1.0f;
      return true;
    case 4:   // A
    case 80:  // ArrowLeft
      dx -= 1.0f;
      return true;
    case 7:   // D
    case 79:  // ArrowRight
      dx += 1.0f;
      return true;
    default:
      return false;
  }
}
