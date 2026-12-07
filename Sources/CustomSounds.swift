import Foundation
import AVFoundation

// MARK: - Custom Sound Storage
//
// ~/.klick/custom/switches/<id>/switch.json  {"id", "name", "color"}
// ~/.klick/custom/switches/<id>/sound.wav    mono 44.1 kHz 16-bit, 20 slots x 7938 frames
// ~/.klick/custom/keys/keys.json             {"sounds": [{"id","name","color"}], "keys": {"<keyCode>": "<soundId>"}}
// ~/.klick/custom/keys/sounds/<soundId>.wav  mono 44.1 kHz 16-bit, <= 1 s (one file, shared by many keys)
// (The cross-platform app uses the same format.)

public enum CustomSoundError: LocalizedError {
    case unreadable(String)
    case silent(String)
    case noKeyDown

    public var errorDescription: String? {
        switch self {
        case .unreadable(let name): return "Couldn't read \"\(name)\" as audio."
        case .silent(let name): return "\"\(name)\" is silent."
        case .noKeyDown: return "At least one key-down sound is required (a file without space / enter / shift / up in its name)."
        }
    }
}

public enum CustomSoundPaths {
    public static let root = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".klick/custom")
    public static let switchesDir = root.appendingPathComponent("switches")
    public static let keysDir = root.appendingPathComponent("keys")

    public static func switchDir(_ id: String) -> URL { switchesDir.appendingPathComponent(id) }
    public static func switchSound(_ id: String) -> URL { switchDir(id).appendingPathComponent("sound.wav") }
    public static let keySoundsDir = keysDir.appendingPathComponent("sounds")
    public static let keysJSON = keysDir.appendingPathComponent("keys.json")
    public static func keySoundFile(_ id: String) -> URL { keySoundsDir.appendingPathComponent("\(id).wav") }
}

// MARK: - Key Sound Library File

public struct KeySoundMeta: Codable, Sendable, Equatable {
    public let id: String
    public var name: String
    public let color: String
    public var isEnabled: Bool

    public init(id: String, name: String, color: String, isEnabled: Bool = true) {
        self.id = id
        self.name = name
        self.color = color
        self.isEnabled = isEnabled
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        color = try c.decode(String.self, forKey: .color)
        isEnabled = try c.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? true
    }
}

/// Contents of keys.json: the sound library and which key uses which sound.
public struct KeySoundsFile: Codable, Sendable {
    public var sounds: [KeySoundMeta] = []
    /// macOS virtual key code (as a string) -> sound id
    public var keys: [String: String] = [:]

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        sounds = try c.decodeIfPresent([KeySoundMeta].self, forKey: .sounds) ?? []
        keys = try c.decodeIfPresent([String: String].self, forKey: .keys) ?? [:]
    }

    public static func load() -> KeySoundsFile {
        guard let data = try? Data(contentsOf: CustomSoundPaths.keysJSON),
              let file = try? JSONDecoder().decode(KeySoundsFile.self, from: data) else { return KeySoundsFile() }
        return file
    }

    public func save() throws {
        try FileManager.default.createDirectory(at: CustomSoundPaths.keysDir, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(self).write(to: CustomSoundPaths.keysJSON, options: .atomic)
    }

    /// Key code -> sound id, ignoring entries that point at unknown sounds.
    public var assignments: [Int: String] {
        let known = Set(sounds.map(\.id))
        var result: [Int: String] = [:]
        for (key, soundId) in keys {
            if let code = Int(key), known.contains(soundId) { result[code] = soundId }
        }
        return result
    }

    /// Key code -> sound id for enabled key sounds only.
    public var activeAssignments: [Int: String] {
        let enabled = Set(sounds.filter(\.isEnabled).map(\.id))
        var result: [Int: String] = [:]
        for (key, soundId) in keys {
            if let code = Int(key), enabled.contains(soundId) { result[code] = soundId }
        }
        return result
    }
}

/// A library sound and the keys that use it.
public struct KeySoundInfo: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let color: String
    public let isEnabled: Bool
    public let keyCodes: [Int]
}

// MARK: - Audio Processing

enum CustomAudio {
    static let sampleRate: Double = 44100
    static let slotFrames = 7938
    static let slotCount = 20
    static let maxKeyFrames = 44100
    static let targetPeak: Float = 0.40
    private static let maxSourceSeconds: Double = 3

    /// Decodes any AVAudioFile-readable file to mono 44.1 kHz Float32 samples.
    static func decodeMono(_ url: URL) throws -> [Float] {
        let name = url.lastPathComponent
        guard let file = try? AVAudioFile(forReading: url) else { throw CustomSoundError.unreadable(name) }
        let format = file.processingFormat
        let total = Int(min(Double(file.length), format.sampleRate * maxSourceSeconds))
        let chunkSize: AVAudioFrameCount = 8192
        guard total > 0, let chunk = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: chunkSize) else {
            throw CustomSoundError.unreadable(name)
        }

        // Read in chunks (a single read can return fewer frames than asked for, e.g. float
        // WAVs) and average all channels into mono as we go.
        let channelCount = Int(format.channelCount)
        let scale = 1 / Float(channelCount)
        var mono: [Float] = []
        mono.reserveCapacity(total)
        while mono.count < total {
            let want = min(chunkSize, AVAudioFrameCount(total - mono.count))
            guard (try? file.read(into: chunk, frameCount: want)) != nil,
                  chunk.frameLength > 0,
                  let channels = chunk.floatChannelData else { break }
            for i in 0..<Int(chunk.frameLength) {
                var sum: Float = 0
                for c in 0..<channelCount { sum += channels[c][i] }
                mono.append(sum * scale)
            }
        }
        guard !mono.isEmpty else { throw CustomSoundError.unreadable(name) }

        if format.sampleRate == sampleRate { return mono }
        return try resample(mono, from: format.sampleRate, name: name)
    }

    private static func resample(_ samples: [Float], from rate: Double, name: String) throws -> [Float] {
        guard let inFormat = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1),
              let outFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let converter = AVAudioConverter(from: inFormat, to: outFormat),
              let input = AVAudioPCMBuffer(pcmFormat: inFormat, frameCapacity: AVAudioFrameCount(samples.count)) else {
            throw CustomSoundError.unreadable(name)
        }
        input.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { src in
            input.floatChannelData![0].update(from: src.baseAddress!, count: samples.count)
        }

        let capacity = AVAudioFrameCount(Double(samples.count) * sampleRate / rate) + 1024
        guard let output = AVAudioPCMBuffer(pcmFormat: outFormat, frameCapacity: capacity) else {
            throw CustomSoundError.unreadable(name)
        }
        let feeder = InputFeeder(buffer: input)
        var error: NSError?
        let status = converter.convert(to: output, error: &error) { _, outStatus in
            feeder.next(outStatus)
        }
        guard status != .error, error == nil, let data = output.floatChannelData else {
            throw CustomSoundError.unreadable(name)
        }
        return Array(UnsafeBufferPointer(start: data[0], count: Int(output.frameLength)))
    }

    /// Hands the converter its single input buffer once, then reports end of stream.
    private final class InputFeeder: @unchecked Sendable {
        private var buffer: AVAudioPCMBuffer?
        init(buffer: AVAudioPCMBuffer) { self.buffer = buffer }
        func next(_ status: UnsafeMutablePointer<AVAudioConverterInputStatus>) -> AVAudioBuffer? {
            guard let b = buffer else {
                status.pointee = .endOfStream
                return nil
            }
            buffer = nil
            status.pointee = .haveData
            return b
        }
    }

    /// Trims leading silence, normalises the peak, caps the length (fading out if cut).
    static func prepareClip(_ samples: [Float], maxFrames: Int, name: String) throws -> [Float] {
        let peak = samples.reduce(Float(0)) { max($0, abs($1)) }
        guard peak >= 1e-4 else { throw CustomSoundError.silent(name) }

        let threshold = max(0.003, 0.05 * peak)
        let firstLoud = samples.firstIndex { abs($0) >= threshold } ?? 0
        let start = max(0, firstLoud - 88)
        let gain = targetPeak / peak

        var clip = samples[start...].prefix(maxFrames).map { $0 * gain }
        if samples.count - start > maxFrames {
            let fade = min(441, clip.count)
            for i in 0..<fade {
                clip[clip.count - fade + i] *= Float(fade - i - 1) / Float(fade)
            }
        }
        return clip
    }

    static func loadClip(_ url: URL, maxFrames: Int) throws -> [Float] {
        try prepareClip(decodeMono(url), maxFrames: maxFrames, name: url.lastPathComponent)
    }

    static func writeWav(_ samples: [Float], to url: URL) throws {
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: sampleRate,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false,
        ]
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(max(1, samples.count))) else {
            throw CustomSoundError.unreadable(url.lastPathComponent)
        }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { src in
            if let base = src.baseAddress { buffer.floatChannelData![0].update(from: base, count: samples.count) }
        }
        try? FileManager.default.removeItem(at: url)
        let file = try AVAudioFile(forWriting: url, settings: settings, commonFormat: .pcmFormatFloat32, interleaved: false)
        try file.write(from: buffer)
    }

    // MARK: Switch building

    enum Category { case key, space, mod }

    static func classify(_ url: URL) -> (Category, isUp: Bool) {
        let tokens = Set(url.deletingPathExtension().lastPathComponent.lowercased()
            .split { !$0.isLetter && !$0.isNumber }.map(String.init))
        let category: Category
        if !tokens.isDisjoint(with: ["space", "spacebar"]) {
            category = .space
        } else if !tokens.isDisjoint(with: ["enter", "return", "shift", "mod", "modifier", "backspace", "tab", "delete"]) {
            category = .mod
        } else {
            category = .key
        }
        return (category, !tokens.isDisjoint(with: ["up", "release", "rel"]))
    }

    /// Builds the 20-slot switch sound from the picked files and writes it to `out`.
    static func buildSwitch(from urls: [URL], to out: URL) throws {
        var groups: [String: [[Float]]] = [:]
        for url in urls {
            let (category, isUp) = classify(url)
            let clip = try loadClip(url, maxFrames: slotFrames)
            groups["\(category)-\(isUp)", default: []].append(clip)
        }

        let keyDown = groups["key-false"] ?? []
        guard !keyDown.isEmpty else { throw CustomSoundError.noKeyDown }
        let keyUp = groups["key-true"] ?? []

        // (first slot, slot count, clips) — same layout as the built-in switches.
        let layout: [(Int, Int, [[Float]])] = [
            (0, 5, keyDown),
            (5, 5, keyUp),
            (10, 2, groups["space-false"] ?? keyDown),
            (12, 2, groups["space-true"] ?? keyUp),
            (14, 3, groups["mod-false"] ?? keyDown),
            (17, 3, groups["mod-true"] ?? keyUp),
        ]

        var samples = [Float](repeating: 0, count: slotCount * slotFrames)
        for (first, count, clips) in layout where !clips.isEmpty {
            for i in 0..<count {
                let clip = clips[i % clips.count]
                let offset = (first + i) * slotFrames
                for (j, s) in clip.prefix(slotFrames).enumerated() { samples[offset + j] = s }
            }
        }
        try writeWav(samples, to: out)
    }
}

// MARK: - Store

@MainActor
public final class CustomSoundStore: ObservableObject {
    public static let shared = CustomSoundStore()

    @Published public private(set) var switches: [SwitchProfile] = []
    @Published public private(set) var keySoundLibrary: [KeySoundInfo] = []
    @Published public private(set) var keyAssignments: [Int: String] = [:]
    private var keyFile = KeySoundsFile()

    private static let palette = [
        "#FF8FAB", "#7BDFF2", "#B2F7EF", "#F7D6E0", "#CDB4DB", "#FFC8A2",
        "#A0C4FF", "#BDE0FE", "#FFD6A5", "#CAFFBF", "#9BF6FF", "#FDFFB6",
    ]

    private struct Meta: Codable {
        let id: String
        var name: String
        let color: String
    }

    private init() {
        reload()
    }

    public func reload() {
        let fm = FileManager.default
        let dirs = (try? fm.contentsOfDirectory(at: CustomSoundPaths.switchesDir, includingPropertiesForKeys: nil)) ?? []
        switches = dirs.compactMap { dir in
            guard let meta = Self.readMeta(dir.lastPathComponent),
                  fm.fileExists(atPath: CustomSoundPaths.switchSound(meta.id).path) else { return nil }
            return Self.profile(meta)
        }
        .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

        var file = KeySoundsFile.load()
        if Self.migrateLegacyKeySounds(into: &file) {
            try? file.save()
            AudioEngine.shared.reloadKeySounds()
        }
        applyKeyFile(file)
    }

    public func find(_ id: String) -> SwitchProfile? {
        switches.first { $0.id == id }
    }

    // MARK: Switches

    public func importSwitch(name: String, urls: [URL]) async throws -> SwitchProfile {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayName = cleanName.isEmpty ? "My Switch" : cleanName
        let id = Self.makeId(displayName)
        let meta = Meta(id: id, name: displayName, color: Self.color(for: id))
        let dir = CustomSoundPaths.switchDir(id)
        let out = CustomSoundPaths.switchSound(id)

        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        do {
            try await Task.detached(priority: .userInitiated) {
                try CustomAudio.buildSwitch(from: urls, to: out)
            }.value
            try Self.writeMeta(meta)
        } catch {
            try? FileManager.default.removeItem(at: dir)
            throw error
        }
        reload()
        return Self.profile(meta)
    }

    public func renameSwitch(id: String, name: String) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, var meta = Self.readMeta(id) else { return }
        meta.name = clean
        try? Self.writeMeta(meta)
        reload()
    }

    public func deleteSwitch(id: String) {
        try? FileManager.default.removeItem(at: CustomSoundPaths.switchDir(id))
        reload()
        if ConfigManager.shared.profileId == id {
            AudioEngine.shared.loadProfile("creme", playPreview: false)
        }
    }

    // MARK: Key sounds

    /// Imports `url` as a new library sound and assigns it to `keys` (may be empty).
    public func addKeySound(from url: URL, to keys: [Int]) async throws -> KeySoundInfo {
        let id = Self.makeSoundId()
        let out = CustomSoundPaths.keySoundFile(id)
        try FileManager.default.createDirectory(at: CustomSoundPaths.keySoundsDir, withIntermediateDirectories: true)
        try await Task.detached(priority: .userInitiated) {
            let clip = try CustomAudio.loadClip(url, maxFrames: CustomAudio.maxKeyFrames)
            try CustomAudio.writeWav(clip, to: out)
        }.value

        let meta = KeySoundMeta(id: id, name: Self.soundName(from: url), color: Self.color(for: id))
        var file = keyFile
        file.sounds.append(meta)
        for key in keys { file.keys[String(key)] = id }
        do {
            try commit(file)
        } catch {
            try? FileManager.default.removeItem(at: out)
            throw error
        }
        return keySoundLibrary.first { $0.id == id }
            ?? KeySoundInfo(id: id, name: meta.name, color: meta.color, isEnabled: meta.isEnabled, keyCodes: keys.sorted())
    }

    public func assign(keys: [Int], soundId: String) throws {
        guard keyFile.sounds.contains(where: { $0.id == soundId }) else { return }
        var file = keyFile
        for key in keys { file.keys[String(key)] = soundId }
        try commit(file)
    }

    public func unassign(keys: [Int]) throws {
        var file = keyFile
        for key in keys { file.keys.removeValue(forKey: String(key)) }
        try commit(file)
    }

    public func setKeySoundEnabled(id: String, isEnabled: Bool) throws {
        guard let index = keyFile.sounds.firstIndex(where: { $0.id == id }) else { return }
        var file = keyFile
        file.sounds[index].isEnabled = isEnabled
        try commit(file)
    }

    public func renameKeySound(id: String, name: String) throws {
        let clean = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
        guard !clean.isEmpty, let index = keyFile.sounds.firstIndex(where: { $0.id == id }) else { return }
        var file = keyFile
        file.sounds[index].name = clean
        try commit(file)
    }

    public func deleteKeySound(id: String) throws {
        var file = keyFile
        file.sounds.removeAll { $0.id == id }
        file.keys = file.keys.filter { $0.value != id }
        try commit(file)
        try? FileManager.default.removeItem(at: CustomSoundPaths.keySoundFile(id))
    }

    /// Saves keys.json, refreshes the published state and reloads the engine's buffers.
    private func commit(_ file: KeySoundsFile) throws {
        try file.save()
        applyKeyFile(file)
        AudioEngine.shared.reloadKeySounds()
    }

    private func applyKeyFile(_ file: KeySoundsFile) {
        keyFile = file
        let assignments = file.assignments
        keyAssignments = assignments
        keySoundLibrary = file.sounds.map { meta in
            KeySoundInfo(id: meta.id, name: meta.name, color: meta.color, isEnabled: meta.isEnabled,
                         keyCodes: assignments.filter { $0.value == meta.id }.keys.sorted())
        }
    }

    /// Converts the old format (one `keys/<keyCode>.wav` per key) into library sounds.
    private static func migrateLegacyKeySounds(into file: inout KeySoundsFile) -> Bool {
        let fm = FileManager.default
        let entries = (try? fm.contentsOfDirectory(at: CustomSoundPaths.keysDir, includingPropertiesForKeys: nil)) ?? []
        var changed = false
        for url in entries where url.pathExtension == "wav" {
            guard let code = Int(url.deletingPathExtension().lastPathComponent) else { continue }
            let id = makeSoundId()
            try? fm.createDirectory(at: CustomSoundPaths.keySoundsDir, withIntermediateDirectories: true)
            guard (try? fm.moveItem(at: url, to: CustomSoundPaths.keySoundFile(id))) != nil else { continue }
            file.sounds.append(KeySoundMeta(id: id, name: "\(KeyMap.displayName(code)) sound", color: color(for: id)))
            file.keys[String(code)] = id
            changed = true
        }
        return changed
    }

    // MARK: Helpers

    private static func profile(_ meta: Meta) -> SwitchProfile {
        SwitchProfile(id: meta.id, name: meta.name, kind: .custom, feel: "custom",
                      color: meta.color, blurb: "Your imported sounds.")
    }

    private static func readMeta(_ id: String) -> Meta? {
        let url = CustomSoundPaths.switchDir(id).appendingPathComponent("switch.json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Meta.self, from: data)
    }

    private static func writeMeta(_ meta: Meta) throws {
        let url = CustomSoundPaths.switchDir(meta.id).appendingPathComponent("switch.json")
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(meta).write(to: url, options: .atomic)
    }

    private static func makeId(_ name: String) -> String {
        var slug = ""
        for ch in name.lowercased() {
            if ch.isASCII && (ch.isLetter || ch.isNumber) {
                slug.append(ch)
            } else if !slug.isEmpty && slug.last != "-" {
                slug.append("-")
            }
        }
        slug = String(slug.prefix(24)).trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        if slug.isEmpty { slug = "switch" }
        let suffix = String(format: "%06x", UInt32.random(in: 0...0xFFFFFF))
        return "custom-\(slug)-\(suffix)"
    }

    private static func makeSoundId() -> String {
        "sound-" + String(format: "%08x", UInt32.random(in: 0...UInt32.max))
    }

    private static func soundName(from url: URL) -> String {
        let name = url.deletingPathExtension().lastPathComponent.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "Sound" : String(name.prefix(40))
    }

    private static func color(for id: String) -> String {
        // Stable (non-randomised) hash so the colour never changes between launches.
        let hash = id.unicodeScalars.reduce(UInt32(5381)) { ($0 &<< 5) &+ $0 &+ $1.value }
        return palette[Int(hash % UInt32(palette.count))]
    }
}
