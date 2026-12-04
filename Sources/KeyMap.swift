import Foundation

public struct KeyMap {
    private static let keyDictionary: [Int: KeyInfo] = [
        // Number row
        50: KeyInfo(code: 50, name: "`", classification: .key, pan: -0.93),
        18: KeyInfo(code: 18, name: "1", classification: .key, pan: -0.80),
        19: KeyInfo(code: 19, name: "2", classification: .key, pan: -0.67),
        20: KeyInfo(code: 20, name: "3", classification: .key, pan: -0.53),
        21: KeyInfo(code: 21, name: "4", classification: .key, pan: -0.40),
        23: KeyInfo(code: 23, name: "5", classification: .key, pan: -0.27),
        22: KeyInfo(code: 22, name: "6", classification: .key, pan: -0.13),
        26: KeyInfo(code: 26, name: "7", classification: .key, pan: 0.00),
        28: KeyInfo(code: 28, name: "8", classification: .key, pan: 0.13),
        25: KeyInfo(code: 25, name: "9", classification: .key, pan: 0.27),
        29: KeyInfo(code: 29, name: "0", classification: .key, pan: 0.40),
        27: KeyInfo(code: 27, name: "-", classification: .key, pan: 0.53),
        24: KeyInfo(code: 24, name: "=", classification: .key, pan: 0.67),
        51: KeyInfo(code: 51, name: "delete", classification: .mod, pan: 0.88),

        // QWERTY row
        48: KeyInfo(code: 48, name: "tab", classification: .mod, pan: -0.90),
        12: KeyInfo(code: 12, name: "q", classification: .key, pan: -0.73),
        13: KeyInfo(code: 13, name: "w", classification: .key, pan: -0.60),
        14: KeyInfo(code: 14, name: "e", classification: .key, pan: -0.47),
        15: KeyInfo(code: 15, name: "r", classification: .key, pan: -0.33),
        17: KeyInfo(code: 17, name: "t", classification: .key, pan: -0.20),
        16: KeyInfo(code: 16, name: "y", classification: .key, pan: -0.07),
        32: KeyInfo(code: 32, name: "u", classification: .key, pan: 0.07),
        34: KeyInfo(code: 34, name: "i", classification: .key, pan: 0.20),
        31: KeyInfo(code: 31, name: "o", classification: .key, pan: 0.33),
        35: KeyInfo(code: 35, name: "p", classification: .key, pan: 0.47),
        33: KeyInfo(code: 33, name: "[", classification: .key, pan: 0.60),
        30: KeyInfo(code: 30, name: "]", classification: .key, pan: 0.73),
        42: KeyInfo(code: 42, name: "\\", classification: .key, pan: 0.87),

        // Home row
        57: KeyInfo(code: 57, name: "caps", classification: .mod, pan: -0.88),
        0:  KeyInfo(code: 0,  name: "a", classification: .key, pan: -0.70),
        1:  KeyInfo(code: 1,  name: "s", classification: .key, pan: -0.57),
        2:  KeyInfo(code: 2,  name: "d", classification: .key, pan: -0.43),
        3:  KeyInfo(code: 3,  name: "f", classification: .key, pan: -0.30),
        5:  KeyInfo(code: 5,  name: "g", classification: .key, pan: -0.17),
        4:  KeyInfo(code: 4,  name: "h", classification: .key, pan: -0.03),
        38: KeyInfo(code: 38, name: "j", classification: .key, pan: 0.10),
        40: KeyInfo(code: 40, name: "k", classification: .key, pan: 0.23),
        37: KeyInfo(code: 37, name: "l", classification: .key, pan: 0.37),
        41: KeyInfo(code: 41, name: ";", classification: .key, pan: 0.50),
        39: KeyInfo(code: 39, name: "'", classification: .key, pan: 0.63),
        36: KeyInfo(code: 36, name: "return", classification: .mod, pan: 0.85),

        // Bottom row
        56: KeyInfo(code: 56, name: "shift", classification: .mod, pan: -0.85),
        6:  KeyInfo(code: 6,  name: "z", classification: .key, pan: -0.63),
        7:  KeyInfo(code: 7,  name: "x", classification: .key, pan: -0.50),
        8:  KeyInfo(code: 8,  name: "c", classification: .key, pan: -0.37),
        9:  KeyInfo(code: 9,  name: "v", classification: .key, pan: -0.23),
        11: KeyInfo(code: 11, name: "b", classification: .key, pan: -0.10),
        45: KeyInfo(code: 45, name: "n", classification: .key, pan: 0.03),
        46: KeyInfo(code: 46, name: "m", classification: .key, pan: 0.17),
        43: KeyInfo(code: 43, name: ",", classification: .key, pan: 0.30),
        47: KeyInfo(code: 47, name: ".", classification: .key, pan: 0.43),
        44: KeyInfo(code: 44, name: "/", classification: .key, pan: 0.57),
        60: KeyInfo(code: 60, name: "shift-r", classification: .mod, pan: 0.80),
        126: KeyInfo(code: 126, name: "up", classification: .mod, pan: 0.93),

        // Bottom control row
        53: KeyInfo(code: 53, name: "esc", classification: .mod, pan: -0.95),
        59: KeyInfo(code: 59, name: "control", classification: .mod, pan: -0.80),
        58: KeyInfo(code: 58, name: "option", classification: .mod, pan: -0.65),
        55: KeyInfo(code: 55, name: "command", classification: .mod, pan: -0.50),
        49: KeyInfo(code: 49, name: "space", classification: .wide, pan: 0.00),
        54: KeyInfo(code: 54, name: "command-r", classification: .mod, pan: 0.45),
        61: KeyInfo(code: 61, name: "option-r", classification: .mod, pan: 0.60),
        62: KeyInfo(code: 62, name: "control-r", classification: .mod, pan: 0.75),
        123: KeyInfo(code: 123, name: "left", classification: .mod, pan: 0.80),
        125: KeyInfo(code: 125, name: "down", classification: .mod, pan: 0.87),
        124: KeyInfo(code: 124, name: "right", classification: .mod, pan: 0.93)
    ]

    /// Keys outside the main dictionary, named for display only (their sound class is unchanged).
    private static let extraNames: [Int: String] = [
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6",
        98: "F7", 100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12",
        117: "Fwd Delete", 115: "Home", 119: "End", 116: "Page Up", 121: "Page Down",
    ]

    /// Human-readable key name for the UI, e.g. "A", "Return", "F5".
    public static func displayName(_ keyCode: Int) -> String {
        if let name = extraNames[keyCode] { return name }
        guard let info = keyDictionary[keyCode] else { return "Key \(keyCode)" }
        return info.name.count == 1 ? info.name.uppercased() : info.name.capitalized
    }

    public static func get(_ keyCode: Int) -> KeyInfo {
        if let info = keyDictionary[keyCode] {
            return info
        }
        // Fallback for function keys or unmapped keys
        return KeyInfo(code: keyCode, name: "key-\(keyCode)", classification: .key, pan: 0.0)
    }
}
