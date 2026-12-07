import Foundation

// MARK: - Control kinds

enum ControlKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case tap
    case hold
    case joystick
    case look
    case macro

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tap: "Tap"
        case .hold: "Hold"
        case .joystick: "Joystick"
        case .look: "Look"
        case .macro: "Macro"
        }
    }

    var symbol: String {
        switch self {
        case .tap: "hand.tap"
        case .hold: "hand.point.up.left"
        case .joystick: "circle.grid.cross"
        case .look: "scope"
        case .macro: "bolt"
        }
    }

    var summary: String {
        switch self {
        case .tap: "One contact for a short press."
        case .hold: "Contact stays down while the key is held."
        case .joystick: "Directional contact that follows WASD or arrows."
        case .look: "Contact moves with the mouse while an activation key is held."
        case .macro: "A timed sequence of taps, holds and delays."
        }
    }
}

// MARK: - Geometry

struct NormalizedPoint: Codable, Equatable, Sendable {
    var x: Double
    var y: Double

    static let center = NormalizedPoint(x: 0.5, y: 0.5)

    func clamped() -> NormalizedPoint {
        NormalizedPoint(x: min(max(x, 0), 1), y: min(max(y, 0), 1))
    }
}

struct NormalizedSize: Codable, Equatable, Sendable {
    var width: Double
    var height: Double

    static let small = NormalizedSize(width: 0.16, height: 0.16)
    static let zone = NormalizedSize(width: 0.40, height: 0.44)
}

// MARK: - Joystick

struct JoystickKeys: Codable, Equatable, Sendable {
    var up: String = "W"
    var left: String = "A"
    var down: String = "S"
    var right: String = "D"

    var ordered: [String] { [up, left, down, right] }

    var isValid: Bool {
        ordered.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    func contains(_ key: String) -> Bool {
        ordered.contains(key)
    }
}

// MARK: - Macro step

struct MacroStep: Identifiable, Codable, Equatable, Sendable {
    enum Kind: String, Codable, CaseIterable, Identifiable, Sendable {
        case tap
        case hold
        case delay

        var id: String { rawValue }
        var title: String { rawValue.capitalized }

        var symbol: String {
            switch self {
            case .tap: "hand.tap"
            case .hold: "hand.point.up.left"
            case .delay: "clock"
            }
        }
    }

    var id = UUID()
    var kind: Kind
    var point: NormalizedPoint = .center
    var durationMS: Int = 50
    var delayMS: Int = 100

    var summary: String {
        switch kind {
        case .tap, .hold:
            "\(kind.title) \(durationMS) ms at \(String(format: "%.2f", point.x)), \(String(format: "%.2f", point.y))"
        case .delay:
            "Wait \(delayMS) ms"
        }
    }
}

// MARK: - Control

struct Control: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var kind: ControlKind
    var name: String
    var point: NormalizedPoint
    var size: NormalizedSize = .small
    var key: String = ""
    var activationKey: String = ""
    var sensitivity: Double = 1.0
    var durationMS: Int = 40
    var deadzone: Double = 0.0
    var macroSteps: [MacroStep] = []
    var joystickKeys = JoystickKeys()
    var invertY = false

    var isPointControl: Bool {
        kind == .tap || kind == .hold || kind == .macro
    }

    var isResizable: Bool {
        kind == .joystick || kind == .look
    }

    var radius: Double {
        max(size.width / 2, 0.01)
    }

    var triggerLabel: String {
        switch kind {
        case .joystick:
            joystickKeys.ordered.joined(separator: " / ")
        case .look:
            activationKey.isEmpty ? "No activation key" : activationKey
        case .tap, .hold, .macro:
            key.isEmpty ? "No key" : key
        }
    }
}

// MARK: - Profile

struct Profile: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var name: String
    var isLandscape: Bool = true
    var controls: [Control]

    var validationIssues: [String] {
        var issues: [String] = []

        if controls.isEmpty {
            issues.append("No controls in this profile")
        }

        for control in controls {
            switch control.kind {
            case .tap, .hold:
                if control.key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    issues.append("\(control.name): no key assigned")
                }
            case .joystick:
                if !control.joystickKeys.isValid {
                    issues.append("\(control.name): fill all four direction keys")
                }
                if control.size.width <= 0.02 {
                    issues.append("\(control.name): joystick radius is too small")
                }
            case .look:
                if control.activationKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    issues.append("\(control.name): no activation key")
                }
                if control.size.width <= 0.02 || control.size.height <= 0.02 {
                    issues.append("\(control.name): look zone is too small")
                }
            case .macro:
                if control.key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    issues.append("\(control.name): no trigger key")
                }
                if control.macroSteps.isEmpty {
                    issues.append("\(control.name): no macro steps")
                }
            }
        }

        return issues
    }

    static func blank(name: String) -> Profile {
        Profile(name: name, isLandscape: true, controls: [])
    }

    static let sample = Profile(
        name: "Sample Shooter",
        isLandscape: true,
        controls: [
            Control(
                kind: .joystick,
                name: "Move",
                point: NormalizedPoint(x: 0.16, y: 0.75),
                size: NormalizedSize(width: 0.16, height: 0.16),
                joystickKeys: JoystickKeys()
            ),
            Control(
                kind: .look,
                name: "Look",
                point: NormalizedPoint(x: 0.72, y: 0.50),
                size: NormalizedSize(width: 0.40, height: 0.44),
                activationKey: "AltLeft",
                sensitivity: 1.0
            ),
            Control(
                kind: .tap,
                name: "Fire",
                point: NormalizedPoint(x: 0.90, y: 0.82),
                key: "Space"
            ),
            Control(
                kind: .tap,
                name: "Reload",
                point: NormalizedPoint(x: 0.80, y: 0.82),
                key: "R"
            ),
            Control(
                kind: .macro,
                name: "Heal",
                point: NormalizedPoint(x: 0.70, y: 0.88),
                key: "F",
                macroSteps: [
                    MacroStep(kind: .tap, point: NormalizedPoint(x: 0.80, y: 0.82), durationMS: 40),
                    MacroStep(kind: .delay, delayMS: 120),
                    MacroStep(kind: .tap, point: NormalizedPoint(x: 0.90, y: 0.82), durationMS: 40)
                ]
            )
        ]
    )
}

// MARK: - App settings

struct AppSettings: Codable, Equatable, Sendable {
    var showGrid = true
    var snapToGrid = false
    var haptics = true
    var defaultTapDuration = 40
    var defaultSensitivity = 1.0
}
