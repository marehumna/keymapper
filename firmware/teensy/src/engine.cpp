#include "engine.h"

#include <usb_keyboard.h>
#include <usb_touch.h>

#include <math.h>
#include <string.h>

#include "keys.h"

namespace {

bool reached(uint32_t now, uint32_t deadline) {
  return static_cast<int32_t>(now - deadline) >= 0;
}

float clamp01(float value) {
  if (value < 0.0f) return 0.0f;
  if (value > 1.0f) return 1.0f;
  return value;
}

}  // namespace

void Engine::begin(const Profile& profile) {
  profile_ = profile;

  joystickIndex_ = -1;
  lookIndex_ = -1;
  lookKey_ = 0;
  lookMouse_ = 0;
  lastButtons_ = 0;

  enabled_ = true;
  escDown_ = false;
  escDownAt_ = 0;
  memset(keysDown_, 0, sizeof(keysDown_));
  memset(consumed_, 0, sizeof(consumed_));
  for (Slot& slot : slots_) slot = Slot{};
  memset(fingerFreeAt_, 0, sizeof(fingerFreeAt_));
  for (MacroRun& run : macros_) run = MacroRun{};

  joyActive_ = false;
  joyStart_ = 0;
  joyReleaseAt_ = 0;
  lookActive_ = false;
  lookPending_ = false;
  lookRecenterAt_ = 0;

  forwardMods_ = 0;
  forwardCount_ = 0;
  memset(forwardKeys_, 0, sizeof(forwardKeys_));

  // Esc is reserved for the kill switch and never forwarded.
  consumed_[KM_ESC] = true;

  for (uint8_t i = 0; i < profile_.controlCount; ++i) {
    const Control& control = profile_.controls[i];

    switch (control.type) {
      case ControlType::Joystick:
        if (joystickIndex_ < 0) {
          joystickIndex_ = static_cast<int8_t>(i);
        }
        for (uint8_t k = 0; k < control.keyCount; ++k) {
          if (control.keys[k]) consumed_[control.keys[k]] = true;
        }
        break;

      case ControlType::Look:
        if (lookIndex_ < 0) {
          lookIndex_ = static_cast<int8_t>(i);
        }
        if (isMouseActivation(control.activation)) {
          lookMouse_ = mouseButtonMask(control.activation);
        } else {
          lookKey_ = control.activation;
          if (lookKey_) consumed_[lookKey_] = true;
        }
        break;

      default:
        if (control.key) consumed_[control.key] = true;
        break;
    }
  }

  // Start from a clean host state.
  panic(millis());
}

const Control* Engine::joystick() const {
  return joystickIndex_ >= 0 ? &profile_.controls[joystickIndex_] : nullptr;
}

const Control* Engine::look() const {
  return lookIndex_ >= 0 ? &profile_.controls[lookIndex_] : nullptr;
}

bool Engine::fingerFree(uint8_t finger, uint32_t now) const {
  return finger < KM_FINGER_COUNT && reached(now, fingerFreeAt_[finger]);
}

void Engine::pressFinger(uint8_t finger, float x, float y) {
  if (finger >= KM_FINGER_COUNT) return;
  TouchscreenUSB.press(finger,
                       static_cast<uint32_t>(clamp01(x) * 32767.0f),
                       static_cast<uint32_t>(clamp01(y) * 32767.0f), 128);
}

void Engine::releaseFinger(uint8_t finger, uint32_t now) {
  if (finger >= KM_FINGER_COUNT) return;
  TouchscreenUSB.release(finger);
  fingerFreeAt_[finger] = now + KM_REPRESS_MS;
}

void Engine::onKey(uint8_t code, bool down) {
  // Ignore duplicate transitions. A keyboard can report the same key through
  // more than one path (boot report plus HID report); without this a single
  // tap control would fire twice.
  if (code == 0 || keysDown_[code] == down) {
    return;
  }
  keysDown_[code] = down;

  const uint32_t now = millis();

  if (code == KM_ESC) {
    if (down) {
      if (enabled_) {
        escDown_ = true;
        escDownAt_ = now;
      }
    } else {
      escDown_ = false;
      if (!enabled_) {
        enabled_ = true;
        resetInputState();
      }
    }
  }

  if (!enabled_) {
    return;
  }

  if (lookKey_ && code == lookKey_) {
    if (down) {
      startLook(now);
    } else {
      stopLook(now);
    }
  }

  for (uint8_t i = 0; i < profile_.controlCount; ++i) {
    const Control& control = profile_.controls[i];
    if (control.key != code || control.key == 0) {
      continue;
    }

    switch (control.type) {
      case ControlType::Tap:
        if (down) {
          triggerTap(control.point.x, control.point.y, control.durationMs, now);
        }
        break;
      case ControlType::Hold:
        if (down) {
          startHold(code, control.point.x, control.point.y, now);
        } else {
          stopHold(code, now);
        }
        break;
      case ControlType::Macro:
        if (down) {
          startMacro(i, now);
        }
        break;
      default:
        break;
    }
  }

  if (joystickIndex_ >= 0) {
    const Control& control = profile_.controls[joystickIndex_];
    for (uint8_t k = 0; k < control.keyCount; ++k) {
      if (control.keys[k] == code) {
        updateJoystick(now);
        break;
      }
    }
  }

  if (!consumed_[code]) {
    updateForward(code, down);
  }
}

void Engine::onMouse(int dx, int dy, uint32_t buttons) {
  if (!enabled_) {
    return;
  }

  lastButtons_ = buttons;
  const uint32_t now = millis();

  if (lookMouse_) {
    const bool active = (buttons & lookMouse_) != 0;
    if (active && !lookActive_ && !lookPending_) {
      startLook(now);
    } else if (!active && (lookActive_ || lookPending_)) {
      stopLook(now);
    }
  }

  if ((dx != 0 || dy != 0) && lookActive_ && !lookPending_) {
    moveLook(dx, dy, now);
  }
}

void Engine::tick(uint32_t now) {
  if (!enabled_) {
    return;
  }

  if (escDown_ && now - escDownAt_ >= KM_KILL_HOLD_MS) {
    enabled_ = false;
    panic(now);
    Serial.println("KeyMapper: kill switch, mapping disabled");
    return;
  }

  updateJoystick(now);

  const bool wantsLook =
      (lookKey_ && keysDown_[lookKey_]) ||
      (lookMouse_ && (lastButtons_ & lookMouse_));
  if (wantsLook && !lookActive_ && !lookPending_) {
    startLook(now);
  }

  if (lookPending_ && reached(now, lookRecenterAt_) &&
      fingerFree(KM_FINGER_LOOK, now)) {
    const Control* control = look();
    if (control) {
      lookPending_ = false;
      lookX_ = control->point.x;
      lookY_ = control->point.y;
      pressFinger(KM_FINGER_LOOK, lookX_, lookY_);
    }
  }

  tickSlots(now);
  tickMacros(now);
}

void Engine::panic(uint32_t now) {
  for (uint8_t finger = 0; finger < KM_FINGER_COUNT; ++finger) {
    TouchscreenUSB.release(finger);
    fingerFreeAt_[finger] = now + KM_REPRESS_MS;
  }

  for (Slot& slot : slots_) slot = Slot{};
  for (MacroRun& run : macros_) run = MacroRun{};
  joyActive_ = false;
  joyStart_ = 0;
  joyReleaseAt_ = 0;
  lookActive_ = false;
  lookPending_ = false;
  lookRecenterAt_ = 0;

  forwardMods_ = 0;
  forwardCount_ = 0;
  memset(forwardKeys_, 0, sizeof(forwardKeys_));
  Keyboard.releaseAll();
}

void Engine::updateJoystick(uint32_t now) {
  const Control* control = joystick();
  if (!control) {
    return;
  }

  float dx = 0.0f;
  float dy = 0.0f;
  for (uint8_t k = 0; k < control->keyCount; ++k) {
    const uint8_t code = control->keys[k];
    if (keysDown_[code]) {
      float kx = 0.0f;
      float ky = 0.0f;
      directionForKey(code, kx, ky);
      dx += kx;
      dy += ky;
    }
  }

  const bool pressed = dx != 0.0f || dy != 0.0f;

  if (pressed) {
    joyReleaseAt_ = 0;

    if (!joyActive_) {
      if (!fingerFree(KM_FINGER_JOYSTICK, now)) {
        return;
      }
      joyActive_ = true;
      joyStart_ = now;
      pressFinger(KM_FINGER_JOYSTICK, control->point.x, control->point.y);
      return;
    }

    if (now - joyStart_ >= KM_JOYSTICK_CENTER_MS) {
      const float length = sqrtf(dx * dx + dy * dy);
      if (length > 0.0f) {
        dx /= length;
        dy /= length;
      }
      pressFinger(KM_FINGER_JOYSTICK,
                  control->point.x + dx * control->radius,
                  control->point.y + dy * control->radius);
    }
    return;
  }

  if (!joyActive_) {
    return;
  }

  if (joyReleaseAt_ == 0) {
    joyReleaseAt_ = now + KM_JOYSTICK_RELEASE_MS;
    pressFinger(KM_FINGER_JOYSTICK, control->point.x, control->point.y);
  } else if (reached(now, joyReleaseAt_)) {
    releaseFinger(KM_FINGER_JOYSTICK, now);
    joyActive_ = false;
    joyReleaseAt_ = 0;
  }
}

void Engine::startLook(uint32_t now) {
  const Control* control = look();
  if (!control || lookActive_ || lookPending_) {
    return;
  }
  if (!fingerFree(KM_FINGER_LOOK, now)) {
    return;
  }

  lookActive_ = true;
  lookX_ = control->point.x;
  lookY_ = control->point.y;
  pressFinger(KM_FINGER_LOOK, lookX_, lookY_);
}

void Engine::stopLook(uint32_t now) {
  if (!lookActive_ && !lookPending_) {
    return;
  }
  releaseFinger(KM_FINGER_LOOK, now);
  lookActive_ = false;
  lookPending_ = false;
  lookRecenterAt_ = 0;
}

void Engine::moveLook(int dx, int dy, uint32_t now) {
  const Control* control = look();
  if (!control) {
    return;
  }

  const float sensitivity = control->sensitivity > 0.0f ? control->sensitivity : 1.0f;
  lookX_ += static_cast<float>(dx) * sensitivity / static_cast<float>(profile_.screenW);
  lookY_ += (control->invertY ? -static_cast<float>(dy) : static_cast<float>(dy)) *
            sensitivity / static_cast<float>(profile_.screenH);

  const float minX = control->point.x - control->zoneW * 0.5f;
  const float maxX = control->point.x + control->zoneW * 0.5f;
  const float minY = control->point.y - control->zoneH * 0.5f;
  const float maxY = control->point.y + control->zoneH * 0.5f;

  if (lookX_ < minX || lookX_ > maxX || lookY_ < minY || lookY_ > maxY) {
    releaseFinger(KM_FINGER_LOOK, now);
    lookPending_ = true;
    lookRecenterAt_ = now + KM_REPRESS_MS;
    return;
  }

  pressFinger(KM_FINGER_LOOK, lookX_, lookY_);
}

int Engine::allocSlot(uint32_t now) const {
  for (uint8_t i = 0; i < KM_TAP_SLOTS; ++i) {
    if (!slots_[i].active && fingerFree(KM_FINGER_TAP0 + i, now)) {
      return static_cast<int>(i);
    }
  }
  return -1;
}

void Engine::triggerTap(float x, float y, uint16_t durationMs, uint32_t now) {
  const int index = allocSlot(now);
  if (index < 0) {
    return;
  }

  const uint16_t duration = durationMs < KM_TAP_MIN_MS ? KM_TAP_MIN_MS : durationMs;
  Slot& slot = slots_[index];
  slot.active = true;
  slot.hold = false;
  slot.key = 0;
  slot.x = x;
  slot.y = y;
  slot.endAt = now + duration;

  pressFinger(KM_FINGER_TAP0 + index, x, y);
}

void Engine::startHold(uint8_t key, float x, float y, uint32_t now) {
  for (uint8_t i = 0; i < KM_TAP_SLOTS; ++i) {
    if (slots_[i].active && slots_[i].hold && slots_[i].key == key) {
      return;
    }
  }

  const int index = allocSlot(now);
  if (index < 0) {
    return;
  }

  Slot& slot = slots_[index];
  slot.active = true;
  slot.hold = true;
  slot.key = key;
  slot.x = x;
  slot.y = y;
  slot.endAt = 0;

  pressFinger(KM_FINGER_TAP0 + index, x, y);
}

void Engine::stopHold(uint8_t key, uint32_t now) {
  for (uint8_t i = 0; i < KM_TAP_SLOTS; ++i) {
    Slot& slot = slots_[i];
    if (slot.active && slot.hold && slot.key == key) {
      releaseFinger(KM_FINGER_TAP0 + i, now);
      slot.active = false;
      return;
    }
  }
}

void Engine::tickSlots(uint32_t now) {
  for (uint8_t i = 0; i < KM_TAP_SLOTS; ++i) {
    Slot& slot = slots_[i];
    if (slot.active && !slot.hold && reached(now, slot.endAt)) {
      releaseFinger(KM_FINGER_TAP0 + i, now);
      slot.active = false;
    }
  }
}

void Engine::startMacro(uint8_t controlIndex, uint32_t now) {
  for (uint8_t i = 0; i < KM_MAX_MACROS; ++i) {
    if (macros_[i].active && macros_[i].control == controlIndex) {
      return;
    }
  }
  for (uint8_t i = 0; i < KM_MAX_MACROS; ++i) {
    if (!macros_[i].active) {
      macros_[i].active = true;
      macros_[i].control = controlIndex;
      macros_[i].step = 0;
      macros_[i].nextAt = now;
      return;
    }
  }
}

void Engine::tickMacros(uint32_t now) {
  for (uint8_t i = 0; i < KM_MAX_MACROS; ++i) {
    MacroRun& run = macros_[i];
    if (!run.active) {
      continue;
    }

    const Control& control = profile_.controls[run.control];
    uint8_t guard = 0;

    while (run.step < control.stepCount && reached(now, run.nextAt) &&
           guard++ < KM_MAX_STEPS) {
      const MacroStep& step = control.steps[run.step];

      if (step.kind == StepKind::Delay) {
        run.nextAt = now + (step.delayMs ? step.delayMs : 1);
      } else {
        triggerTap(step.point.x, step.point.y, step.durationMs, now);
        const uint16_t duration =
            step.durationMs < KM_TAP_MIN_MS ? KM_TAP_MIN_MS : step.durationMs;
        run.nextAt = now + duration + KM_MACRO_GAP_MS;
      }

      run.step++;
    }

    if (run.step >= control.stepCount) {
      run.active = false;
    }
  }
}

void Engine::updateForward(uint8_t code, bool down) {
  if (isModifierKey(code)) {
    const uint8_t bit = static_cast<uint8_t>(1u << modifierBit(code));
    if (down) {
      forwardMods_ |= bit;
    } else {
      forwardMods_ &= static_cast<uint8_t>(~bit);
    }
  } else if (down) {
    bool present = false;
    for (uint8_t i = 0; i < forwardCount_; ++i) {
      if (forwardKeys_[i] == code) {
        present = true;
        break;
      }
    }
    if (!present && forwardCount_ < 6) {
      forwardKeys_[forwardCount_++] = code;
    }
  } else {
    for (uint8_t i = 0; i < forwardCount_; ++i) {
      if (forwardKeys_[i] == code) {
        for (uint8_t j = i; j + 1 < forwardCount_; ++j) {
          forwardKeys_[j] = forwardKeys_[j + 1];
        }
        forwardCount_--;
        break;
      }
    }
  }

  sendKeyboard();
}

void Engine::sendKeyboard() {
  uint8_t keys[6] = {};
  for (uint8_t i = 0; i < forwardCount_; ++i) {
    keys[i] = forwardKeys_[i];
  }

  Keyboard.set_modifier(forwardMods_);
  Keyboard.set_key1(keys[0]);
  Keyboard.set_key2(keys[1]);
  Keyboard.set_key3(keys[2]);
  Keyboard.set_key4(keys[3]);
  Keyboard.set_key5(keys[4]);
  Keyboard.set_key6(keys[5]);
  Keyboard.send_now();
}

void Engine::resetInputState() {
  memset(keysDown_, 0, sizeof(keysDown_));
  forwardMods_ = 0;
  forwardCount_ = 0;
  memset(forwardKeys_, 0, sizeof(forwardKeys_));
  Keyboard.releaseAll();
}
