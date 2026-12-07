#pragma once

#include <Arduino.h>

#include "config.h"
#include "profile.h"

class Engine {
 public:
  void begin(const Profile& profile);

  void onKey(uint8_t code, bool down);
  void onMouse(int dx, int dy, uint32_t buttons);
  void tick(uint32_t now);
  void panic(uint32_t now);

 private:
  const Control* joystick() const;
  const Control* look() const;

  bool fingerFree(uint8_t finger, uint32_t now) const;
  void pressFinger(uint8_t finger, float x, float y);
  void releaseFinger(uint8_t finger, uint32_t now);

  void updateJoystick(uint32_t now);
  void startLook(uint32_t now);
  void stopLook(uint32_t now);
  void moveLook(int dx, int dy, uint32_t now);

  int allocSlot(uint32_t now) const;
  void triggerTap(float x, float y, uint16_t durationMs, uint32_t now);
  void startHold(uint8_t key, float x, float y, uint32_t now);
  void stopHold(uint8_t key, uint32_t now);
  void tickSlots(uint32_t now);

  void startMacro(uint8_t controlIndex, uint32_t now);
  void tickMacros(uint32_t now);

  void updateForward(uint8_t code, bool down);
  void sendKeyboard();
  void resetInputState();

  Profile profile_;
  int8_t joystickIndex_ = -1;
  int8_t lookIndex_ = -1;
  uint8_t lookKey_ = 0;
  uint8_t lookMouse_ = 0;
  uint32_t lastButtons_ = 0;

  bool enabled_ = true;
  bool keysDown_[256] = {};
  bool consumed_[256] = {};
  bool escDown_ = false;
  uint32_t escDownAt_ = 0;

  uint8_t forwardMods_ = 0;
  uint8_t forwardKeys_[6] = {};
  uint8_t forwardCount_ = 0;

  struct Slot {
    bool active = false;
    bool hold = false;
    uint8_t key = 0;
    float x = 0.0f;
    float y = 0.0f;
    uint32_t endAt = 0;
  };
  Slot slots_[KM_TAP_SLOTS];
  uint32_t fingerFreeAt_[KM_FINGER_COUNT] = {};

  bool joyActive_ = false;
  uint32_t joyStart_ = 0;
  uint32_t joyReleaseAt_ = 0;

  bool lookActive_ = false;
  bool lookPending_ = false;
  uint32_t lookRecenterAt_ = 0;
  float lookX_ = 0.0f;
  float lookY_ = 0.0f;

  struct MacroRun {
    bool active = false;
    uint8_t control = 0;
    uint8_t step = 0;
    uint32_t nextAt = 0;
  };
  MacroRun macros_[KM_MAX_MACROS];
};
