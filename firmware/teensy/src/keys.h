#pragma once

#include <Arduino.h>

// Mouse activations are encoded as special "key" values above the HID range.
constexpr uint8_t KM_MOUSE_LEFT = 0xFD;
constexpr uint8_t KM_MOUSE_RIGHT = 0xFE;
constexpr uint8_t KM_MOUSE_MIDDLE = 0xFF;

uint8_t keyCodeFromName(const char* name);
bool isModifierKey(uint8_t code);
uint8_t modifierBit(uint8_t code);      // 0..7 for 224..231, 0 otherwise
bool isMouseActivation(uint8_t code);   // 0xFD..0xFF
uint8_t mouseButtonMask(uint8_t code);  // 1, 2, 4, or 0
bool directionForKey(uint8_t code, float& dx, float& dy);
