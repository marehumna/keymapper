import Foundation
import SwiftUI

struct KeyOption: Identifiable, Hashable, Sendable {
    let id: String
    let label: String
}

enum KeyNames {
    static let modifierOptions: [KeyOption] = [
        KeyOption(id: "AltLeft", label: "Left Alt"),
        KeyOption(id: "AltRight", label: "Right Alt"),
        KeyOption(id: "ControlLeft", label: "Left Ctrl"),
        KeyOption(id: "ControlRight", label: "Right Ctrl"),
        KeyOption(id: "ShiftLeft", label: "Left Shift"),
        KeyOption(id: "ShiftRight", label: "Right Shift"),
        KeyOption(id: "MetaLeft", label: "Left Cmd"),
        KeyOption(id: "MetaRight", label: "Right Cmd"),
        KeyOption(id: "CapsLock", label: "Caps Lock")
    ]

    static let commonKeys: [String] = [
        "W", "A", "S", "D", "Q", "E", "R", "F", "G", "C", "V", "B",
        "1", "2", "3", "4", "5", "6", "7", "8", "9", "0",
        "Space", "Tab", "Enter", "Escape", "Backspace",
        "ArrowUp", "ArrowDown", "ArrowLeft", "ArrowRight",
        "ShiftLeft", "ControlLeft", "AltLeft", "MetaLeft"
    ]

    /// Converts a SwiftUI key press into the HID-style name used in profiles.
    static func name(for press: KeyPress) -> String {
        switch press.key {
        case .space: return "Space"
        case .return: return "Enter"
        case .escape: return "Escape"
        case .tab: return "Tab"
        case .delete: return "Backspace"
        case .deleteForward: return "Delete"
        case .upArrow: return "ArrowUp"
        case .downArrow: return "ArrowDown"
        case .leftArrow: return "ArrowLeft"
        case .rightArrow: return "ArrowRight"
        case .home: return "Home"
        case .end: return "End"
        case .pageUp: return "PageUp"
        case .pageDown: return "PageDown"
        default:
            let character = press.key.character
            if character.isLetter {
                return String(character).uppercased()
            }
            if character.isNumber {
                return String(character)
            }
            switch character {
            case " ": return "Space"
            case "\t": return "Tab"
            case "\r", "\n": return "Enter"
            case "\u{1B}": return "Escape"
            default: return String(character)
            }
        }
    }

    static func display(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Unassigned" : trimmed
    }
}
