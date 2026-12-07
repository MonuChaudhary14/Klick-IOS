import Foundation
import AVFoundation

public final class AudioEngine: @unchecked Sendable {
    public static let shared = AudioEngine()

    private let engine = AVAudioEngine()
    private let keyboardMixer = AVAudioMixerNode()
    private let eq = AVAudioUnitEQ(numberOfBands: 3)
    private let poolSize = 24
    private var playerPool: [AVAudioPlayerNode] = []
    private var poolIndex = 0

    // Slices for the active switch profile (20 slots per switch)
    // 0..4: key down
    // 5..9: key up
    // 10..11: space down
    // 12..13: space up
    // 14..16: mod down
    // 17..19: mod up
    private var currentSlices: [AVAudioPCMBuffer] = []
    // Per-key key-down overrides from ~/.klick/custom/keys (accessed only on `queue`).
    // Keys sharing a library sound share one buffer.
    private var keyOverrides: [Int: AVAudioPCMBuffer] = [:]
    private var keySoundBuffers: [String: AVAudioPCMBuffer] = [:]
    private var lastVariant: [String: Int] = [:]

    private let slotFrames: UInt32 = 7938
    private let sampleRate: Double = 44100.0

    public var config: ConfigManager {
        return ConfigManager.shared
    }

    private let queue = DispatchQueue(label: "com.klick.audio", qos: .userInteractive)
    private var configChangeObserver: NSObjectProtocol?

    private init() {
        setupEngine()
    }

    private func setupEngine() {
        engine.attach(keyboardMixer)
        engine.attach(eq)

        let monoFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        let stereoFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2)!

        // Attach player pool to keyboardMixer
        for _ in 0..<poolSize {
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: keyboardMixer, format: monoFormat)
            playerPool.append(player)
        }

        // Setup 3-band EQ
        // Band 0: Low Shelf at 240Hz (Thock / Bass)
        let band0 = eq.bands[0]
        band0.filterType = .lowShelf
        band0.frequency = 240.0
        band0.bypass = false

        // Band 1: Parametric at 1200Hz (Body / Mid)
        let band1 = eq.bands[1]
        band1.filterType = .parametric
        band1.frequency = 1200.0
        band1.bandwidth = 1.2
        band1.bypass = false

        // Band 2: High Shelf at 3800Hz (Clack / Crisp)
        let band2 = eq.bands[2]
        band2.filterType = .highShelf
        band2.frequency = 3800.0
        band2.bypass = false

        // Route: Players -> keyboardMixer -> EQ -> mainMixerNode
        engine.connect(keyboardMixer, to: eq, format: stereoFormat)
        engine.connect(eq, to: engine.mainMixerNode, format: nil)

        do {
            try engine.start()
            print("AudioEngine: Started successfully. Output device sample rate: \(engine.outputNode.outputFormat(forBus: 0).sampleRate)")
        } catch {
            print("AudioEngine: Error starting engine:", error)
        }

        // Plugging in / removing headphones or AirPods (or changing the output device)
        // stops the engine. Restart it straight away instead of on the next keystroke.
        configChangeObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil
        ) { [weak self] _ in
            guard let self = self else { return }
            print("AudioEngine: Output configuration changed; restarting engine.")
            self.queue.async { self.ensureEngineRunning() }
        }

        // Load active profile from config
        loadProfileSync(config.profileId)
        applyConfig()
        reloadKeySounds()
    }

    public func findSoundFile(_ name: String) -> URL? {
        let candidates = [
            Bundle.main.resourceURL?.appendingPathComponent("sounds/\(name)"),
            Bundle.main.bundleURL.appendingPathComponent("sounds/\(name)"),
            Bundle.main.executableURL?.deletingLastPathComponent().appendingPathComponent("sounds/\(name)"),
            Bundle.main.executableURL?.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Resources/sounds/\(name)"),
            URL(fileURLWithPath: "sounds/\(name)"),
            URL(fileURLWithPath: "native/sounds/\(name)"),
            FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".klick/sounds/\(name)")
        ]
        for url in candidates {
            if let u = url, FileManager.default.fileExists(atPath: u.path) {
                return u
            }
        }
        return nil
    }

    private static let defaultProfileId = "creme"

    /// Loads a switch's 20-slot sound into `currentSlices`. Call on `queue` (or during init).
    private func loadProfileSync(_ profileId: String) {
        if profileId == "silent" {
            self.currentSlices = []
            print("AudioEngine: Loaded silent switch profile.")
            return
        }

        let isCustom = profileId.hasPrefix("custom-")
        let candidate = isCustom ? CustomSoundPaths.switchSound(profileId) : findSoundFile("\(profileId).flac")

        let samples: [Float]
        do {
            guard let url = candidate, FileManager.default.fileExists(atPath: url.path) else {
                throw CustomSoundError.unreadable("\(profileId) (file not found)")
            }
            // Converts any channel count / sample rate to the players' mono 44.1 kHz format,
            // so a stereo or 48 kHz file can't trip AVAudioEngine's format assertion.
            samples = try CustomAudio.decodeMono(url)
        } catch {
            print("AudioEngine: Couldn't load switch '\(profileId)': \(error.localizedDescription)")
            fallBackToDefaultProfile(from: profileId)
            return
        }

        guard let monoFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }
        let frames = Int(slotFrames)
        var slices: [AVAudioPCMBuffer] = []
        for s in 0..<20 {
            guard let sliceBuf = AVAudioPCMBuffer(pcmFormat: monoFormat, frameCapacity: slotFrames),
                  let dst = sliceBuf.floatChannelData?[0] else { continue }
            sliceBuf.frameLength = slotFrames
            let offset = s * frames
            for i in 0..<frames {
                let j = offset + i
                // 2.2x gain boost for tactile punchy presence
                dst[i] = j < samples.count ? samples[j] * 2.2 : 0
            }
            slices.append(sliceBuf)
        }

        // config.profileId is owned by the caller (loadProfile sets it on the main thread).
        // Writing it back from here raced with rapid switching and could leave the UI
        // showing a different switch from the one playing.
        self.currentSlices = slices
        print("AudioEngine: Loaded switch profile '\(profileId)' (\(slices.count) slices).")
    }

    /// The switch couldn't be loaded (deleted custom switch, missing or corrupt file): play
    /// the default instead, and select it if the user hasn't picked another switch meanwhile.
    private func fallBackToDefaultProfile(from profileId: String) {
        let fallback = Self.defaultProfileId
        guard profileId != fallback else { return }
        DispatchQueue.main.async {
            if self.config.profileId == profileId { self.config.profileId = fallback }
        }
        loadProfileSync(fallback)
    }

    public func loadProfile(_ profileId: String, playPreview: Bool = true) {
        config.profileId = profileId
        queue.async { [weak self] in
            guard let self = self else { return }
            self.loadProfileSync(profileId)
            if playPreview {
                self.playSampleDirect()
            }
        }
    }

    /// Starts the engine if it's stopped. Call only on `queue`, so two threads never start it at once.
    private func ensureEngineRunning() {
        guard !engine.isRunning else { return }
        do {
            engine.prepare()
            try engine.start()
            print("AudioEngine: Engine (re)started. Output sample rate: \(engine.outputNode.outputFormat(forBus: 0).sampleRate)")
        } catch {
            print("AudioEngine: Error starting engine:", error)
        }
    }

    public func applyConfig() {
        queue.async { [weak self] in self?.ensureEngineRunning() }

        // Volume is applied once, on the mixer; the players always run at unity gain.
        let effectiveVolume = config.isSoundOn ? config.volume : 0.0
        engine.mainMixerNode.outputVolume = 1.0
        keyboardMixer.outputVolume = effectiveVolume * 2.2

        // Apply 3-band EQ
        setLiveEQ(bass: config.toneBass, mid: config.toneMid, treble: config.toneTreble)
    }

    public func setLiveVolume(_ volume: Float) {
        let clamped = max(0.0, min(1.0, volume))
        let effectiveVolume = config.isSoundOn ? clamped : 0.0
        keyboardMixer.outputVolume = effectiveVolume * 2.2
    }

    public func setVolume(_ volume: Float) {
        setLiveVolume(volume)
        config.volume = max(0.0, min(1.0, volume))
    }

    public func setLiveEQ(bass: Float, mid: Float, treble: Float) {
        eq.bands[0].gain = max(-10.0, min(10.0, bass))
        eq.bands[1].gain = max(-10.0, min(10.0, mid))
        eq.bands[2].gain = max(-10.0, min(10.0, treble))
    }

    public func setEQ(bass: Float, mid: Float, treble: Float) {
        let b = max(-10.0, min(10.0, bass))
        let m = max(-10.0, min(10.0, mid))
        let tr = max(-10.0, min(10.0, treble))
        config.toneBass = b
        config.toneMid = m
        config.toneTreble = tr
        setLiveEQ(bass: b, mid: m, treble: tr)
    }

    public func toggleSound() {
        config.isSoundOn.toggle()
        applyConfig()
    }

    public func playSample() {
        queue.async { [weak self] in
            self?.playSampleDirect()
        }
    }

    private func playSampleDirect() {
        guard !currentSlices.isEmpty else { return }
        ensureEngineRunning()
        // Down stroke
        let downBuf = currentSlices[0]
        let playerDown = playerPool[poolIndex]
        poolIndex = (poolIndex + 1) % poolSize
        playerDown.pan = 0.0
        playerDown.scheduleBuffer(downBuf, at: nil, options: .interrupts, completionHandler: nil)
        if !playerDown.isPlaying {
            playerDown.play()
        }

        // Up stroke after 85ms, on the audio queue so poolIndex/currentSlices are never raced
        queue.asyncAfter(deadline: .now() + 0.085) { [weak self] in
            guard let self = self, self.currentSlices.count > 5 else { return }
            let upBuf = self.currentSlices[5]
            let playerUp = self.playerPool[self.poolIndex]
            self.poolIndex = (self.poolIndex + 1) % self.poolSize
            playerUp.pan = 0.0
            playerUp.scheduleBuffer(upBuf, at: nil, options: .interrupts, completionHandler: nil)
            if !playerUp.isPlaying {
                playerUp.play()
            }
        }
    }

    /// Reloads the key sound library and key assignments from disk (keys.json).
    public func reloadKeySounds() {
        queue.async { [weak self] in
            guard let self = self else { return }
            let file = KeySoundsFile.load()
            var buffers: [String: AVAudioPCMBuffer] = [:]
            for sound in file.sounds {
                if let buffer = self.loadMonoBuffer(CustomSoundPaths.keySoundFile(sound.id)) {
                    buffers[sound.id] = buffer
                } else {
                    print("AudioEngine: Skipping unreadable key sound \(sound.id)")
                }
            }
            var overrides: [Int: AVAudioPCMBuffer] = [:]
            for (code, soundId) in file.activeAssignments {
                if let buffer = buffers[soundId] { overrides[code] = buffer }
            }
            self.keySoundBuffers = buffers
            self.keyOverrides = overrides
            print("AudioEngine: Loaded \(buffers.count) key sound(s) on \(overrides.count) key(s).")
        }
    }

    /// Reads a mono 44.1 kHz file into a buffer matching the player format. Call only on `queue`.
    private func loadMonoBuffer(_ url: URL) -> AVAudioPCMBuffer? {
        guard let file = try? AVAudioFile(forReading: url),
              file.processingFormat.channelCount == 1,
              file.processingFormat.sampleRate == sampleRate,
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
              (try? file.read(into: buffer)) != nil else { return nil }
        return buffer
    }

    /// Plays a sound from the key sound library (centred), for previews in the UI.
    public func previewKeySound(soundId: String) {
        queue.async { [weak self] in
            guard let self = self, let buffer = self.keySoundBuffers[soundId] else { return }
            self.schedule(buffer, pan: 0)
        }
    }

    /// Schedules a buffer on the next pooled player. Call only on `queue`.
    private func schedule(_ buffer: AVAudioPCMBuffer, pan: Float) {
        ensureEngineRunning()
        let player = playerPool[poolIndex]
        poolIndex = (poolIndex + 1) % poolSize
        player.pan = pan
        player.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        if !player.isPlaying {
            player.play()
        }
    }

    public func playKey(keyCode: Int, isUp: Bool) {
        guard config.isSoundOn else { return }
        if isUp && !config.isKeyUpEnabled { return }

        queue.async { [weak self] in
            guard let self = self else { return }
            let info = KeyMap.get(keyCode)
            let pan = self.config.isSpatialEnabled ? (info.pan * 0.70) : 0.0

            // A custom per-key sound replaces the key-down stroke for every switch.
            if !isUp, let custom = self.keyOverrides[keyCode] {
                self.schedule(custom, pan: pan)
                return
            }

            guard !self.currentSlices.isEmpty else { return }
            let baseIndex: Int
            let variantCount: Int

            switch info.classification {
            case .key:
                baseIndex = isUp ? 5 : 0
                variantCount = 5
            case .wide:
                baseIndex = isUp ? 12 : 10
                variantCount = 2
            case .mod:
                baseIndex = isUp ? 17 : 14
                variantCount = 3
            }

            let keyType = "\(info.classification)_\(isUp)"
            var vIdx = Int.random(in: 0..<variantCount)
            if vIdx == self.lastVariant[keyType] {
                vIdx = (vIdx + 1) % variantCount
            }
            self.lastVariant[keyType] = vIdx

            let sliceIdx = baseIndex + vIdx
            guard sliceIdx < self.currentSlices.count else { return }
            self.schedule(self.currentSlices[sliceIdx], pan: pan)
        }
    }
}
