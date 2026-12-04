import Foundation

public enum SwitchKind: String, CaseIterable, Sendable {
    case signature
    case linear
    case tactile
    case clicky
    case playful
    case custom

    public var title: String {
        switch self {
        case .signature: return "Signature"
        case .linear: return "Linear"
        case .tactile: return "Tactile"
        case .clicky: return "Clicky"
        case .playful: return "Playful"
        case .custom: return "Custom"
        }
    }
}

public struct SwitchProfile: Sendable {
    public let id: String
    public let name: String
    public let kind: SwitchKind
    public let feel: String
    public let color: String
    public let blurb: String

    public init(id: String, name: String, kind: SwitchKind, feel: String, color: String, blurb: String) {
        self.id = id
        self.name = name
        self.kind = kind
        self.feel = feel
        self.color = color
        self.blurb = blurb
    }
}

public enum KeyClass: Sendable {
    case key   // letters, numbers, punctuation (5 down, 5 up)
    case wide  // space bar (2 down, 2 up)
    case mod   // modifiers & large keys (3 down, 3 up)
}

public struct KeyInfo: Sendable {
    public let code: Int
    public let name: String
    public let classification: KeyClass
    public let pan: Float // -1.0 (left) to 1.0 (right)

    public init(code: Int, name: String, classification: KeyClass, pan: Float) {
        self.code = code
        self.name = name
        self.classification = classification
        self.pan = pan
    }
}

public struct AppConfig: Sendable {
    public var profileId: String = "creme"
    public var volume: Float = 1.0
    public var toneBass: Float = 0.0   // Low Shelf 240 Hz (-10 to +10 dB)
    public var toneMid: Float = 0.0    // Mid Parametric 1.2 kHz (-10 to +10 dB)
    public var toneTreble: Float = 0.0 // High Shelf 3.8 kHz (-10 to +10 dB)
    public var isSoundOn: Bool = true
    public var isSpatialEnabled: Bool = true
    public var isKeyUpEnabled: Bool = true
    public var launchAtLogin: Bool = false

    public init() {}
}
