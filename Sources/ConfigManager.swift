import Foundation
import Combine

public final class ConfigManager: ObservableObject, @unchecked Sendable {
    public static let shared = ConfigManager()

    private let defaults = UserDefaults.standard
    private let configDir: URL
    private let configFile: URL

    private var saveWorkItem: DispatchWorkItem?
    /// Suppresses the property observers while values are read from disk at startup.
    private var isLoading = false

    @Published public var profileId: String = "creme" {
        didSet {
            guard !isLoading else { return }
            defaults.set(profileId, forKey: "klick.profileId")
            scheduleJsonSave()
        }
    }
    @Published public var volume: Float = 1.0 {
        didSet {
            guard !isLoading else { return }
            defaults.set(volume, forKey: "klick.volume")
            scheduleJsonSave()
        }
    }
    @Published public var toneBass: Float = 0.0 {
        didSet {
            guard !isLoading else { return }
            defaults.set(toneBass, forKey: "klick.toneBass")
            scheduleJsonSave()
        }
    }
    @Published public var toneMid: Float = 0.0 {
        didSet {
            guard !isLoading else { return }
            defaults.set(toneMid, forKey: "klick.toneMid")
            scheduleJsonSave()
        }
    }
    @Published public var toneTreble: Float = 0.0 {
        didSet {
            guard !isLoading else { return }
            defaults.set(toneTreble, forKey: "klick.toneTreble")
            scheduleJsonSave()
        }
    }
    @Published public var isSoundOn: Bool = true {
        didSet {
            guard !isLoading else { return }
            defaults.set(isSoundOn, forKey: "klick.isSoundOn")
            scheduleJsonSave()
        }
    }
    @Published public var isSpatialEnabled: Bool = true {
        didSet {
            guard !isLoading else { return }
            defaults.set(isSpatialEnabled, forKey: "klick.isSpatialEnabled")
            scheduleJsonSave()
        }
    }
    @Published public var isKeyUpEnabled: Bool = true {
        didSet {
            guard !isLoading else { return }
            defaults.set(isKeyUpEnabled, forKey: "klick.isKeyUpEnabled")
            scheduleJsonSave()
        }
    }
    /// Colour theme id (see Themes.swift). Unknown ids fall back to "plum".
    @Published public var theme: String = AppTheme.defaultId {
        didSet {
            guard !isLoading else { return }
            if AppTheme.find(theme).id != theme {
                theme = AppTheme.defaultId
                return
            }
            defaults.set(theme, forKey: "klick.theme")
            scheduleJsonSave()
        }
    }
    /// Opt-in: the app never adds itself as a login item until the user turns this on.
    @Published public var launchAtLogin: Bool = false {
        didSet {
            guard !isLoading else { return }
            defaults.set(launchAtLogin, forKey: "klick.launchAtLogin")
            LaunchAtLoginManager.setLaunchAtLogin(launchAtLogin)
            scheduleJsonSave()
        }
    }

    private func scheduleJsonSave() {
        saveWorkItem?.cancel()
        let snapshot = currentJsonData()
        let fileURL = configFile
        let dirURL = configDir
        let item = DispatchWorkItem {
            guard let data = snapshot else { return }
            try? FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true)
            try? data.write(to: fileURL, options: .atomic)
        }
        saveWorkItem = item
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 0.3, execute: item)
    }

    private init() {
        let home = FileManager.default.homeDirectoryForCurrentUser
        configDir = home.appendingPathComponent(".klick")
        configFile = configDir.appendingPathComponent("config.json")
        load()
        LaunchAtLoginManager.setLaunchAtLogin(launchAtLogin)
    }

    public func load() {
        isLoading = true
        defer { isLoading = false }

        // 1. Load preferences directly from UserDefaults
        if let p = defaults.string(forKey: "klick.profileId") {
            profileId = p
        }
        if let v = defaults.object(forKey: "klick.volume") as? NSNumber {
            volume = max(0.0, min(1.0, v.floatValue))
        }
        if let b = defaults.object(forKey: "klick.toneBass") as? NSNumber {
            toneBass = max(-10.0, min(10.0, b.floatValue))
        }
        if let m = defaults.object(forKey: "klick.toneMid") as? NSNumber {
            toneMid = max(-10.0, min(10.0, m.floatValue))
        }
        if let tr = defaults.object(forKey: "klick.toneTreble") as? NSNumber {
            toneTreble = max(-10.0, min(10.0, tr.floatValue))
        }
        if let s = defaults.object(forKey: "klick.isSoundOn") as? Bool {
            isSoundOn = s
        }
        if let sp = defaults.object(forKey: "klick.isSpatialEnabled") as? Bool {
            isSpatialEnabled = sp
        }
        if let k = defaults.object(forKey: "klick.isKeyUpEnabled") as? Bool {
            isKeyUpEnabled = k
        }
        if let t = defaults.string(forKey: "klick.theme") {
            theme = AppTheme.find(t).id
        }
        if let l = defaults.object(forKey: "klick.launchAtLogin") as? Bool {
            launchAtLogin = l
        }

        // 2. Fall back to JSON file if UserDefaults had no volume key
        if defaults.object(forKey: "klick.volume") == nil,
           let data = try? Data(contentsOf: configFile),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let p = json["profileId"] as? String { profileId = p }
            if let v = json["volume"] as? NSNumber { volume = max(0.0, min(1.0, v.floatValue)) }
            if let b = json["toneBass"] as? NSNumber { toneBass = max(-10.0, min(10.0, b.floatValue)) }
            if let m = json["toneMid"] as? NSNumber { toneMid = max(-10.0, min(10.0, m.floatValue)) }
            if let tr = json["toneTreble"] as? NSNumber { toneTreble = max(-10.0, min(10.0, tr.floatValue)) }
            if let s = json["isSoundOn"] as? Bool { isSoundOn = s }
            if let sp = json["isSpatialEnabled"] as? Bool { isSpatialEnabled = sp }
            if let k = json["isKeyUpEnabled"] as? Bool { isKeyUpEnabled = k }
            if let l = json["launchAtLogin"] as? Bool { launchAtLogin = l }
            if let t = json["theme"] as? String { theme = AppTheme.find(t).id }
            // Migrate the JSON values into UserDefaults so the next launch reads them directly.
            DispatchQueue.main.async { [weak self] in self?.save() }
        }
    }

    private func currentJsonData() -> Data? {
        let dict: [String: Any] = [
            "profileId": profileId,
            "volume": volume,
            "toneBass": toneBass,
            "toneMid": toneMid,
            "toneTreble": toneTreble,
            "isSoundOn": isSoundOn,
            "isSpatialEnabled": isSpatialEnabled,
            "isKeyUpEnabled": isKeyUpEnabled,
            "launchAtLogin": launchAtLogin,
            "theme": theme
        ]
        return try? JSONSerialization.data(withJSONObject: dict, options: .prettyPrinted)
    }

    private func saveDirect() {
        // Save to UserDefaults
        defaults.set(profileId, forKey: "klick.profileId")
        defaults.set(volume, forKey: "klick.volume")
        defaults.set(toneBass, forKey: "klick.toneBass")
        defaults.set(toneMid, forKey: "klick.toneMid")
        defaults.set(toneTreble, forKey: "klick.toneTreble")
        defaults.set(isSoundOn, forKey: "klick.isSoundOn")
        defaults.set(isSpatialEnabled, forKey: "klick.isSpatialEnabled")
        defaults.set(isKeyUpEnabled, forKey: "klick.isKeyUpEnabled")
        defaults.set(launchAtLogin, forKey: "klick.launchAtLogin")
        defaults.set(theme, forKey: "klick.theme")

        // Also persist to ~/.klick/config.json
        if let data = currentJsonData() {
            try? FileManager.default.createDirectory(at: configDir, withIntermediateDirectories: true)
            try? data.write(to: configFile, options: .atomic)
        }
    }

    public func save() {
        saveWorkItem?.cancel()
        saveDirect()
    }
}
