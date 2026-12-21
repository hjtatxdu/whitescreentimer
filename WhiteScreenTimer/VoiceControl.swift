import Foundation
import SwiftUI
import UIKit
import AppIntents

// MARK: - 通知（Siri / 快捷指令 / URL 唤起后驱动界面）

extension Notification.Name {
    /// 要求重新开始一次会话（重新渐变到最亮、重新计倒计时）
    static let voiceStart = Notification.Name("AutoNightLight.voice.start")
    /// 要求立即按 5 秒过渡退出
    static let voiceStop = Notification.Name("AutoNightLight.voice.stop")
}

// MARK: - 一次语音/链接请求

/// Siri、快捷指令、URL Scheme 统一描述成这个结构，再交给界面
struct VoiceRequest {
    var mode: ScreenMode?
    var minutes: Int?
    var text: String?
    var templateID: String?
    var direction: MarqueeDirection?
    var speed: Double?
    var fontSize: Double?
    var orientation: MarqueeOrientation?
    var stop = false
}

// MARK: - 分发

@MainActor
enum VoiceCenter {

    /// 应用设置并通知界面
    static func apply(_ request: VoiceRequest) {
        // 只改设置（例如纯改字幕内容、纯改时长）时不弹 App，界面下次打开自然生效
        SettingsStore.shared.applyVoice(request)

        if request.stop {
            NotificationCenter.default.post(name: .voiceStop, object: nil)
        } else {
            NotificationCenter.default.post(name: .voiceStart, object: nil)
        }
    }
}

// MARK: - URL Scheme

/// autonightlight://start?mode=marquee&minutes=5&text=你好&template=neon&orientation=landscape
/// autonightlight://stop
extension VoiceRequest {

    init?(url: URL) {
        guard url.scheme?.lowercased() == "autonightlight" else { return nil }
        let host = (url.host ?? "").lowercased()
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func value(_ name: String) -> String? {
            items.first { $0.name.lowercased() == name }?.value.flatMap { $0.isEmpty ? nil : $0 }
        }

        if host == "stop" { self.stop = true; return }

        self.mode = value("mode").flatMap { ScreenMode(rawValue: $0.lowercased()) }
        self.minutes = value("minutes").flatMap(Int.init).map { min(max($0, 1), 10) }
        self.text = value("text")
        self.templateID = value("template").flatMap { id in
            MarqueeTemplate.all.contains { $0.id == id } ? id : nil
        }
        self.direction = value("direction").flatMap { MarqueeDirection(rawValue: $0.lowercased()) }
        self.speed = value("speed").flatMap(Double.init)
        self.fontSize = value("font").flatMap(Double.init)
        self.orientation = value("orientation").flatMap { MarqueeOrientation(rawValue: $0.lowercased()) }

        if mode == nil && minutes == nil && text == nil && templateID == nil
            && direction == nil && speed == nil && fontSize == nil && orientation == nil {
            return nil
        }
    }

    /// 给设置页展示用的一句话摘要
    var summary: String {
        if stop { return "关闭并还原亮度" }
        var parts: [String] = []
        if let mode { parts.append(mode.title) }
        if let minutes { parts.append("\(minutes) 分钟") }
        if let text { parts.append("「\(text)」") }
        return parts.joined(separator: " · ")
    }
}

// MARK: - 给 Siri 用的枚举

enum ScreenModeVoice: String, AppEnum {
    case light, police, sos, marquee

    static var typeDisplayRepresentation: TypeDisplayRepresentation =
        TypeDisplayRepresentation(name: "屏幕模式")

    static var caseDisplayRepresentations: [ScreenModeVoice: DisplayRepresentation] = [
        .light:    DisplayRepresentation(title: "夜灯",     subtitle: "整屏一种色调，亮度拉满"),
        .police:   DisplayRepresentation(title: "警灯",     subtitle: "屏幕红蓝爆闪"),
        .sos:      DisplayRepresentation(title: "摩斯求救", subtitle: "三短三长三短的求救信号"),
        .marquee:  DisplayRepresentation(title: "滚动字幕", subtitle: "整屏滚动一段文字")
    ]

    var mode: ScreenMode {
        switch self {
        case .light:   return .nightLight
        case .police:  return .police
        case .sos:     return .sos
        case .marquee: return .marquee
        }
    }
}

enum MarqueeTemplateVoice: String, AppEnum {
    case neon, aurora, sunset, cyber, gold, paper

    static var typeDisplayRepresentation: TypeDisplayRepresentation =
        TypeDisplayRepresentation(name: "字幕模板")

    static var caseDisplayRepresentations: [MarqueeTemplateVoice: DisplayRepresentation] = [
        .neon:   DisplayRepresentation(title: "霓虹紫"),
        .aurora: DisplayRepresentation(title: "极光"),
        .sunset: DisplayRepresentation(title: "落日"),
        .cyber:  DisplayRepresentation(title: "赛博绿"),
        .gold:   DisplayRepresentation(title: "鎏金"),
        .paper:  DisplayRepresentation(title: "极简白")
    ]

    var templateID: String {
        // 模板 id 以 MarqueeTemplate.all 里的真实 id 为准，找不到时回落到霓虹紫
        MarqueeTemplate.all.contains { $0.id == rawValue } ? rawValue : "neon"
    }
}

enum MarqueeOrientationVoice: String, AppEnum {
    case portrait, landscape

    static var typeDisplayRepresentation: TypeDisplayRepresentation =
        TypeDisplayRepresentation(name: "屏幕方向")

    static var caseDisplayRepresentations: [MarqueeOrientationVoice: DisplayRepresentation] = [
        .portrait:  DisplayRepresentation(title: "竖屏"),
        .landscape: DisplayRepresentation(title: "横屏")
    ]

    var orientation: MarqueeOrientation { self == .portrait ? .portrait : .landscape }
}

// MARK: - 意图：打开某个模式

struct StartModeIntent: AppIntent {
    static var title: LocalizedStringResource = "打开自动夜灯模式"
    static var description = IntentDescription(
        "按语音直接打开夜灯、警灯、摩斯求救或滚动字幕，可同时指定亮屏时长与字幕内容。"
    )
    /// 打开对应画面，所以需要把 App 带到前台
    static var openAppWhenRun: Bool = true

    @Parameter(title: "模式")
    var mode: ScreenModeVoice

    @Parameter(title: "分钟数", description: "1 到 10，只有夜灯模式会用到")
    var minutes: Int?

    @Parameter(title: "字幕内容", description: "只有滚动字幕模式会用到")
    var text: String?

    init() {}

    func perform() async throws -> some IntentResult {
        var request = VoiceRequest()
        request.mode = mode.mode
        if let minutes { request.minutes = min(max(minutes, 1), 10) }
        if let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            request.text = text
        }
        await MainActor.run { VoiceCenter.apply(request) }
        return .result()
    }
}

// MARK: - 意图：零参数直达（语音最稳的写法）

/// 一句话直达夜灯，不带任何参数，Siri 匹配成功率最高
struct StartNightLightIntent: AppIntent {
    static var title: LocalizedStringResource = "打开夜灯"
    static var description = IntentDescription("整屏柔光、亮度拉满，并开始倒计时。")
    static var openAppWhenRun: Bool = true

    init() {}

    func perform() async throws -> some IntentResult {
        var request = VoiceRequest()
        request.mode = .nightLight
        await MainActor.run { VoiceCenter.apply(request) }
        return .result()
    }
}

struct StartPoliceIntent: AppIntent {
    static var title: LocalizedStringResource = "打开警灯"
    static var description = IntentDescription("整屏红蓝交替爆闪，模拟警车警示灯。")
    static var openAppWhenRun: Bool = true

    init() {}

    func perform() async throws -> some IntentResult {
        var request = VoiceRequest()
        request.mode = .police
        await MainActor.run { VoiceCenter.apply(request) }
        return .result()
    }
}

struct StartSOSIntent: AppIntent {
    static var title: LocalizedStringResource = "打开摩斯求救"
    static var description = IntentDescription("循环发出 SOS（三短三长三短）求救信号。")
    static var openAppWhenRun: Bool = true

    init() {}

    func perform() async throws -> some IntentResult {
        var request = VoiceRequest()
        request.mode = .sos
        await MainActor.run { VoiceCenter.apply(request) }
        return .result()
    }
}

// MARK: - 意图：直接滚动显示一句话

struct StartMarqueeIntent: AppIntent {
    static var title: LocalizedStringResource = "滚动显示字幕"
    static var description = IntentDescription(
        "把这句话整屏滚动显示出来，可以顺带指定样式模板与横竖屏。"
    )
    static var openAppWhenRun: Bool = true

    @Parameter(title: "字幕内容", requestValueDialog: "要滚动显示什么文字？")
    var text: String

    @Parameter(title: "模板")
    var template: MarqueeTemplateVoice?

    @Parameter(title: "屏幕方向")
    var orientation: MarqueeOrientationVoice?

    init() {}

    func perform() async throws -> some IntentResult {
        var request = VoiceRequest()
        request.mode = .marquee
        request.text = text
        request.templateID = template?.templateID
        request.orientation = orientation?.orientation
        await MainActor.run { VoiceCenter.apply(request) }
        return .result()
    }
}

// MARK: - 意图：只改亮屏时长

struct SetMinutesIntent: AppIntent {
    static var title: LocalizedStringResource = "设置亮屏时长"
    static var description = IntentDescription(
        "设定自动夜灯开启多少分钟后把亮度还原并退出，范围 1 到 10 分钟。"
    )
    static var openAppWhenRun: Bool = false

    @Parameter(title: "分钟数", description: "1 到 10", requestValueDialog: "亮屏多少分钟后退出？")
    var minutes: Int

    init() {}

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let clamped = min(max(minutes, 1), 10)
        var request = VoiceRequest()
        request.minutes = clamped
        await MainActor.run { VoiceCenter.apply(request) }
        return .result(dialog: "亮屏时长已设为 \(clamped) 分钟")
    }
}

// MARK: - 意图：只改字幕文字

struct SetMarqueeTextIntent: AppIntent {
    static var title: LocalizedStringResource = "设置滚动字幕内容"
    static var description = IntentDescription(
        "只更新滚动字幕的文字与样式，不打开 App，下次进入字幕模式直接生效。"
    )
    static var openAppWhenRun: Bool = false

    @Parameter(title: "字幕内容", requestValueDialog: "字幕要改成什么文字？")
    var text: String

    @Parameter(title: "模板")
    var template: MarqueeTemplateVoice?

    @Parameter(title: "屏幕方向")
    var orientation: MarqueeOrientationVoice?

    init() {}

    func perform() async throws -> some IntentResult & ProvidesDialog {
        var request = VoiceRequest()
        request.text = text
        request.templateID = template?.templateID
        request.orientation = orientation?.orientation
        await MainActor.run { VoiceCenter.apply(request) }
        return .result(dialog: "字幕已改成「\(text)」")
    }
}

// MARK: - 意图：关掉

struct StopNightLightIntent: AppIntent {
    static var title: LocalizedStringResource = "关闭自动夜灯"
    static var description = IntentDescription("按 5 秒过渡还原屏幕亮度并退出自动夜灯。")
    static var openAppWhenRun: Bool = true

    init() {}

    func perform() async throws -> some IntentResult {
        var request = VoiceRequest()
        request.stop = true
        await MainActor.run { VoiceCenter.apply(request) }
        return .result()
    }
}

// MARK: - 语音短语（装好 App 后第一次打开即注册）

/// 短语刻意写成"零参数"的固定句子：Siri 只需命中一句话，不必再做参数解析，
/// 在侧载安装的 App 上成功率明显高于带 \(.$mode) 之类参数的写法。
struct AutoNightLightShortcuts: AppShortcutsProvider {

    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartNightLightIntent(),
            phrases: [
                "用\(.applicationName)打开夜灯",
                "用\(.applicationName)开夜灯"
            ],
            shortTitle: "打开夜灯",
            systemImageName: "lightbulb.fill"
        )
        AppShortcut(
            intent: StartPoliceIntent(),
            phrases: [
                "用\(.applicationName)打开警灯",
                "用\(.applicationName)开警灯"
            ],
            shortTitle: "打开警灯",
            systemImageName: "light.beacon.max.fill"
        )
        AppShortcut(
            intent: StartSOSIntent(),
            phrases: [
                "用\(.applicationName)打开摩斯求救",
                "用\(.applicationName)发求救信号"
            ],
            shortTitle: "摩斯求救",
            systemImageName: "sos"
        )
        AppShortcut(
            intent: StartMarqueeIntent(),
            phrases: [
                "用\(.applicationName)滚动显示字幕",
                "用\(.applicationName)开始滚动字幕"
            ],
            shortTitle: "滚动字幕",
            systemImageName: "text.bubble.fill"
        )
        AppShortcut(
            intent: SetMinutesIntent(),
            phrases: [
                "设置\(.applicationName)的亮屏时长",
                "\(.applicationName)亮屏时长设置"
            ],
            shortTitle: "设置亮屏时长",
            systemImageName: "timer"
        )
        AppShortcut(
            intent: SetMarqueeTextIntent(),
            phrases: [
                "修改\(.applicationName)的字幕内容"
            ],
            shortTitle: "改字幕内容",
            systemImageName: "character.cursor.ibeam"
        )
        AppShortcut(
            intent: StopNightLightIntent(),
            phrases: [
                "关闭\(.applicationName)"
            ],
            shortTitle: "关闭并还原亮度",
            systemImageName: "power"
        )
    }
}
