import Foundation

// MARK: - Wire format
//
// Mirrors `protocol/profile.schema.json`. The app's in-memory model uses
// normalized points and sizes; this layer translates to and from the portable
// JSON profile that can be shared or fed to a bridge.

struct WireProfile: Codable {
    var version: Int = 1
    var name: String
    var orientation: String
    var screen: WireScreen?
    var controls: [WireControl]

    init(profile: Profile) {
        let trimmedName = profile.name.trimmingCharacters(in: .whitespacesAndNewlines)
        name = trimmedName.isEmpty ? "Untitled" : trimmedName
        orientation = profile.isLandscape ? "landscape" : "portrait"
        screen = profile.isLandscape
            ? WireScreen(width: 2732, height: 2048)
            : WireScreen(width: 2048, height: 2732)
        controls = profile.controls.map(WireControl.init(control:))
    }

    func toProfile() -> Profile {
        Profile(
            name: name.isEmpty ? "Imported Profile" : name,
            isLandscape: orientation != "portrait",
            controls: controls.compactMap { $0.toControl() }
        )
    }
}

struct WireScreen: Codable {
    var width: Double
    var height: Double
}

struct WirePoint: Codable {
    var x: Double
    var y: Double

    init(_ point: NormalizedPoint) {
        let clamped = point.clamped()
        x = clamped.x
        y = clamped.y
    }

    var normalized: NormalizedPoint {
        NormalizedPoint(x: x, y: y).clamped()
    }
}

struct WireZone: Codable {
    var x: Double
    var y: Double
    var w: Double
    var h: Double

    init(center: NormalizedPoint, size: NormalizedSize) {
        w = min(max(size.width, 0.01), 1)
        h = min(max(size.height, 0.01), 1)
        x = min(max(center.x - w / 2, 0), 1 - w)
        y = min(max(center.y - h / 2, 0), 1 - h)
    }

    var center: NormalizedPoint {
        NormalizedPoint(x: x + w / 2, y: y + h / 2).clamped()
    }

    var size: NormalizedSize {
        NormalizedSize(width: w, height: h)
    }
}

struct WireStep: Codable {
    var type: String
    var point: WirePoint?
    var durationMs: Int?
    var ms: Int?

    init(step: MacroStep) {
        type = step.kind.rawValue
        switch step.kind {
        case .tap, .hold:
            point = WirePoint(step.point)
            durationMs = step.durationMS
        case .delay:
            ms = step.delayMS
        }
    }

    func toStep() -> MacroStep? {
        guard let kind = MacroStep.Kind(rawValue: type) else { return nil }
        var step = MacroStep(kind: kind)
        if let point {
            step.point = point.normalized
        }
        if let durationMs {
            step.durationMS = max(8, min(durationMs, 5000))
        }
        if let ms {
            step.delayMS = max(0, min(ms, 60000))
        }
        return step
    }
}

struct WireControl: Codable {
    var id: String
    var type: String
    var name: String
    var key: String?
    var activation: String?
    var point: WirePoint?
    var durationMs: Int?
    var keys: [String]?
    var center: WirePoint?
    var radius: Double?
    var deadzone: Double?
    var zone: WireZone?
    var sensitivity: Double?
    var invertY: Bool?
    var steps: [WireStep]?

    init(control: Control) {
        id = control.id.uuidString
        type = control.kind.rawValue
        let trimmedName = control.name.trimmingCharacters(in: .whitespacesAndNewlines)
        name = trimmedName.isEmpty ? control.kind.title : trimmedName

        switch control.kind {
        case .tap, .hold:
            key = control.key
            point = WirePoint(control.point)
            durationMs = control.durationMS
        case .joystick:
            keys = control.joystickKeys.ordered
            center = WirePoint(control.point)
            radius = control.radius
            deadzone = control.deadzone
        case .look:
            activation = control.activationKey
            zone = WireZone(center: control.point, size: control.size)
            sensitivity = control.sensitivity
            invertY = control.invertY
        case .macro:
            key = control.key
            point = WirePoint(control.point)
            steps = control.macroSteps.map(WireStep.init(step:))
        }
    }

    func toControl() -> Control? {
        guard let kind = ControlKind(rawValue: type) else { return nil }

        var control = Control(
            kind: kind,
            name: name.isEmpty ? kind.title : name,
            point: point?.normalized ?? .center
        )

        switch kind {
        case .tap, .hold:
            control.key = key ?? ""
            control.durationMS = max(8, min(durationMs ?? 40, 5000))
        case .joystick:
            let list = keys ?? ["W", "A", "S", "D"]
            control.joystickKeys = JoystickKeys(
                up: list.indices.contains(0) ? list[0] : "W",
                left: list.indices.contains(1) ? list[1] : "A",
                down: list.indices.contains(2) ? list[2] : "S",
                right: list.indices.contains(3) ? list[3] : "D"
            )
            control.point = center?.normalized ?? control.point
            let r = max(radius ?? 0.08, 0.01)
            control.size = NormalizedSize(width: r * 2, height: r * 2)
            control.deadzone = min(max(deadzone ?? 0, 0), 0.5)
        case .look:
            control.activationKey = activation ?? "AltLeft"
            if let zone {
                control.point = zone.center
                control.size = zone.size
            }
            control.sensitivity = min(max(sensitivity ?? 1, 0.1), 10)
            control.invertY = invertY ?? false
        case .macro:
            control.key = key ?? ""
            control.macroSteps = (steps ?? []).compactMap { $0.toStep() }
        }

        return control
    }
}
