import Foundation
import Combine

/// 设置项：模式（夜灯 / 警灯 / 摩斯求救 / 滚动字幕）、屏幕色调、摩斯输出方式、
/// 滚动字幕（文字 / 模板 / 方向 / 速度 / 字号 / 屏幕方向）、常亮、退出时间
final class SettingsStore: ObservableObject {

    /// 全局唯一实例：Siri / 快捷指令 / URL 唤起时也要能改到同一份设置
    static let shared = SettingsStore()

    private enum Key {
        static let minutes    = "exitMinutes"
        static let tone       = "screenToneHex"
        static let alwaysOn   = "alwaysOn"
        static let mode       = "screenMode"
        static let morseTorch = "morseUsesTorch"

        static let marqueeText        = "marqueeText"
        static let marqueeTemplate    = "marqueeTemplate"
        static let marqueeDirection   = "marqueeDirection"
        static let marqueeSpeed       = "marqueeSpeed"
        static let marqueeFontSize    = "marqueeFontSize"
        static let marqueeOrientation = "marqueeOrientation"
    }

    static let defaultMinutes = 3
    static let range = 1...10

    // 滚动字幕取值范围
    static let speedRange: ClosedRange<Double> = 20...400
    static let fontSizeRange: ClosedRange<Double> = 24...480

    /// 模式：只记录用户选择，不再改写「常亮」
    @Published var mode: ScreenMode {
        didSet {
            UserDefaults.standard.set(mode.rawValue, forKey: Key.mode)
        }
    }

    /// 摩斯信号是否同时用手机闪光灯：false = 仅屏幕闪，true = 屏幕 + 闪光灯同时闪
    @Published var morseTorch: Bool {
        didSet {
            UserDefaults.standard.set(morseTorch, forKey: Key.morseTorch)
        }
    }

    // MARK: - 滚动字幕

    @Published var marqueeText: String {
        didSet {
            UserDefaults.standard.set(marqueeText, forKey: Key.marqueeText)
        }
    }

    @Published var marqueeTemplateID: String {
        didSet {
            UserDefaults.standard.set(marqueeTemplateID, forKey: Key.marqueeTemplate)
        }
    }

    @Published var marqueeDirection: MarqueeDirection {
        didSet {
            UserDefaults.standard.set(marqueeDirection.rawValue, forKey: Key.marqueeDirection)
        }
    }

    /// 滚动速度（点/秒）
    @Published var marqueeSpeed: Double {
        didSet {
            let clamped = min(max(marqueeSpeed, Self.speedRange.lowerBound), Self.speedRange.upperBound)
            if clamped != marqueeSpeed {
                marqueeSpeed = clamped
                return
            }
            UserDefaults.standard.set(marqueeSpeed, forKey: Key.marqueeSpeed)
        }
    }

    /// 字号（点）
    @Published var marqueeFontSize: Double {
        didSet {
            let clamped = min(max(marqueeFontSize, Self.fontSizeRange.lowerBound), Self.fontSizeRange.upperBound)
            if clamped != marqueeFontSize {
                marqueeFontSize = clamped
                return
            }
            UserDefaults.standard.set(marqueeFontSize, forKey: Key.marqueeFontSize)
        }
    }

    @Published var marqueeOrientation: MarqueeOrientation {
        didSet {
            UserDefaults.standard.set(marqueeOrientation.rawValue, forKey: Key.marqueeOrientation)
        }
    }

    // MARK: - 退出时间

    @Published var minutes: Int {
        didSet {
            let clamped = min(max(minutes, Self.range.lowerBound), Self.range.upperBound)
            if clamped != minutes {
                minutes = clamped          // 触发下一次 didSet，由它完成保存
                return
            }
            UserDefaults.standard.set(minutes, forKey: Key.minutes)
        }
    }

    // MARK: - 屏幕色调（"#RRGGBB"）

    @Published var toneHex: String {
        didSet {
            UserDefaults.standard.set(toneHex, forKey: Key.tone)
        }
    }

    // MARK: - 常亮
    // 夜灯有自己的常亮开关；警灯 / 摩斯求救 / 滚动字幕固定常亮。
    // 两者分开存，切模式互不干扰。

    /// 夜灯模式的「常亮」开关（持久化，仅夜灯模式可改）
    @Published var nightAlwaysOn: Bool {
        didSet {
            UserDefaults.standard.set(nightAlwaysOn, forKey: Key.alwaysOn)
        }
    }

    /// 当前模式实际的常亮状态：应急模式与字幕恒为 true，夜灯模式看用户开关
    var alwaysOn: Bool { mode.forcesAlwaysOn || nightAlwaysOn }

    init() {
        let storedMinutes = UserDefaults.standard.integer(forKey: Key.minutes)   // 未设置时为 0
        self.minutes = Self.range.contains(storedMinutes) ? storedMinutes : Self.defaultMinutes

        let storedTone = UserDefaults.standard.string(forKey: Key.tone)
        let validTone = storedTone.flatMap { Self.isValidHex($0) ? $0.uppercased() : nil }
        self.toneHex = validTone ?? ScreenTone.pureWhite

        let storedMode = ScreenMode(rawValue: UserDefaults.standard.string(forKey: Key.mode) ?? "")
        self.mode = storedMode ?? .nightLight
        self.morseTorch = UserDefaults.standard.bool(forKey: Key.morseTorch)
        self.nightAlwaysOn = UserDefaults.standard.bool(forKey: Key.alwaysOn)

        // 滚动字幕
        let storedText = UserDefaults.standard.string(forKey: Key.marqueeText)
        self.marqueeText = storedText ?? "长按屏幕进入设置"

        let storedTemplate = UserDefaults.standard.string(forKey: Key.marqueeTemplate)
        self.marqueeTemplateID = storedTemplate.flatMap { id in
            MarqueeTemplate.all.contains { $0.id == id } ? id : nil
        } ?? "neon"

        let storedDirection = MarqueeDirection(rawValue: UserDefaults.standard.string(forKey: Key.marqueeDirection) ?? "")
        self.marqueeDirection = storedDirection ?? .left

        let storedSpeed = UserDefaults.standard.double(forKey: Key.marqueeSpeed)
        self.marqueeSpeed = Self.speedRange.contains(storedSpeed) ? storedSpeed : 110

        let storedFont = UserDefaults.standard.double(forKey: Key.marqueeFontSize)
        self.marqueeFontSize = Self.fontSizeRange.contains(storedFont) ? storedFont : 76

        let storedOrientation = MarqueeOrientation(rawValue: UserDefaults.standard.string(forKey: Key.marqueeOrientation) ?? "")
        self.marqueeOrientation = storedOrientation ?? .portrait
    }

    // MARK: - 语音 / 快捷指令下发的设置

    /// 只覆盖请求里出现的字段，其余保持用户原来的选择。
    /// 模式最后写入：这样字幕文字、方向等都先就位，切模式的 onChange 触发重启时已是新参数。
    func applyVoice(_ request: VoiceRequest) {
        if let templateID = request.templateID,
           MarqueeTemplate.all.contains(where: { $0.id == templateID }) {
            marqueeTemplateID = templateID
        }
        if let text = request.text, !text.isEmpty {
            marqueeText = text
        }
        if let direction = request.direction {
            marqueeDirection = direction
        }
        if let speed = request.speed {
            marqueeSpeed = speed
        }
        if let fontSize = request.fontSize {
            marqueeFontSize = fontSize
        }
        if let orientation = request.orientation {
            marqueeOrientation = orientation
        }
        if let minutes = request.minutes {
            self.minutes = minutes
        }
        if let mode = request.mode {
            self.mode = mode
        }
    }

    private static func isValidHex(_ hex: String) -> Bool {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6 else { return false }
        return s.allSatisfy { $0.isHexDigit }
    }
}