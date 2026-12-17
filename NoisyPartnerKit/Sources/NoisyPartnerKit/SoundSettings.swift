import Foundation

/// Per-mode sound choice; falls back to `Mode.defaultSound`.
public struct SoundSettings: @unchecked Sendable {
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    private func key(_ mode: Mode) -> String { "sound.\(mode.rawValue)" }

    public func setting(for mode: Mode) -> SoundSetting {
        defaults.string(forKey: key(mode)).flatMap(SoundSetting.init(rawValue:)) ?? mode.defaultSound
    }

    public func set(_ setting: SoundSetting, for mode: Mode) {
        defaults.set(setting.rawValue, forKey: key(mode))
    }
}
