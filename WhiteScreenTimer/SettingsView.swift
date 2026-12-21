import SwiftUI
import UIKit

/// 设置页：模式（夜灯 / 警灯 / 摩斯求救 / 滚动字幕）、字幕参数、屏幕色调、常亮、退出时间
struct SettingsView: View {

    @EnvironmentObject private var store: SettingsStore
    @Environment(\.dismiss) private var dismiss

    /// ColorPicker 需要 Color 类型，这里和 toneHex 双向同步
    private var colorBinding: Binding<Color> {
        Binding(
            get: { Color(hex: store.toneHex) },
            set: { newColor in
                store.toneHex = newColor.hexString
            }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("模式", selection: $store.mode) {
                        ForEach(ScreenMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: store.mode) { newMode in
                        if newMode == .sos && store.morseTorch {
                            TorchController.requestPermission { _ in }
                        }
                    }

                    if store.mode == .sos {
                        Picker("摩斯输出", selection: $store.morseTorch) {
                            Text("仅屏幕闪烁").tag(false)
                            Text("屏幕 + 闪光灯").tag(true)
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: store.morseTorch) { useTorch in
                            if useTorch {
                                TorchController.requestPermission { _ in }
                            }
                        }
                    }
                } header: {
                    Text("模式")
                } footer: {
                    Text(modeFooter)
                }

                if store.mode == .marquee {
                    marqueeSections
                }

                if store.mode == .nightLight {
                    Section {
                        LazyVGrid(
                            columns: [GridItem(.adaptive(minimum: 74), spacing: 12)],
                            spacing: 16
                        ) {
                            ForEach(ScreenTone.presets) { tone in
                                Button {
                                    store.toneHex = tone.hex
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                } label: {
                                    ToneSwatch(tone: tone, isSelected: isSelected(tone))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 6)
                    } header: {
                        Text("屏幕色调")
                    } footer: {
                        Text("默认纯白。暖色可以减轻夜间刺眼感，选中后立即生效。")
                    }

                    Section {
                        ColorPicker("自定义颜色（RGB）", selection: colorBinding, supportsOpacity: false)
                        HStack {
                            Text("当前颜色")
                            Spacer()
                            Text("\(ScreenTone.name(for: store.toneHex))  \(store.toneHex)")
                                .font(.footnote.monospaced())
                                .foregroundStyle(.secondary)
                        }
                    } header: {
                        Text("自定义")
                    } footer: {
                        Text("点右侧色块进入取色器，可在「滑块」标签下按 R / G / B 精确调色。")
                    }
                }

                Section {
                    Toggle(isOn: Binding(
                        get: { store.alwaysOn },
                        set: { store.nightAlwaysOn = $0 }
                    )) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("常亮")
                            Text(store.mode.forcesAlwaysOn
                                 ? "本模式固定常亮，不可关闭"
                                 : "夜灯独立设置，开启后不会自动退出")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .disabled(store.mode.forcesAlwaysOn)
                } header: {
                    Text("常亮")
                } footer: {
                    Text(store.mode.forcesAlwaysOn
                         ? "警灯、摩斯求救与滚动字幕固定常亮，不执行退出时间。"
                         : "开启「常亮」后，App 会一直保持在当前画面与最高亮度，不执行下面的退出时间；关闭时按 Home 键或上滑回桌面。")
                }

                Section {
                    Picker("退出时间", selection: $store.minutes) {
                        ForEach(Array(SettingsStore.range), id: \.self) { minute in
                            Text(minute == SettingsStore.defaultMinutes ? "\(minute) 分钟（默认）" : "\(minute) 分钟")
                                .tag(minute)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 130)
                    .disabled(store.alwaysOn)
                    .opacity(store.alwaysOn ? 0.4 : 1)
                } header: {
                    Text("退出时间")
                } footer: {
                    Text(store.alwaysOn
                         ? "当前是常亮状态，退出时间不生效；关闭「常亮」后此设置才会起作用。"
                         : "到达设定时长后，亮度用 5 秒渐变回原值并退出应用。")
                }

                Section {
                    siriRow("用自动夜灯打开警灯", "直接进入某个模式")
                    siriRow("用自动夜灯滚动显示", "Siri 再问文字，说完即开始滚动")
                    siriRow("修改自动夜灯的字幕内容", "Siri 再问文字，改完不打开 App")
                    siriRow("设置自动夜灯的亮屏时长", "Siri 再问分钟数，只改退出时间")
                    siriRow("关闭自动夜灯", "5 秒渐变还原亮度后退出")
                } header: {
                    Text("Siri 语音控制")
                } footer: {
                    Text("装好后先手动打开一次 App，Siri 才会记住这些说法（说“嘿 Siri，用自动夜灯打开夜灯”即可）。也可以在「快捷指令」App 里搜“自动夜灯”，自己改说法或做成桌面按钮、自动化。")
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    /// 设置页里的一条 Siri 示例：说法 + 说明
    private func siriRow(_ phrase: String, _ note: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("“\(phrase)”")
                .font(.subheadline)
            Text(note)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - 滚动字幕

    @ViewBuilder
    private var marqueeSections: some View {
        Section {
            TextField("输入要滚动的文字", text: $store.marqueeText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.done)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(QuickText.samples, id: \.self) { sample in
                        Button(sample) {
                            store.marqueeText = sample
                        }
                        .font(.caption)
                        .buttonStyle(.bordered)
                        .lineLimit(1)
                    }
                }
                .padding(.vertical, 2)
            }
        } header: {
            Text("文字内容")
        } footer: {
            Text("文字超出屏幕宽度时会一直循环滚动。")
        }

        Section {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 104), spacing: 10)],
                spacing: 12
            ) {
                ForEach(MarqueeTemplate.all) { template in
                    Button {
                        store.marqueeTemplateID = template.id
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    } label: {
                        TemplateChip(template: template, isSelected: store.marqueeTemplateID == template.id)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 6)
        } header: {
            Text("样式模板")
        }

        Section {
            Picker("方向", selection: $store.marqueeDirection) {
                ForEach(MarqueeDirection.allCases) { direction in
                    Text(direction.title).tag(direction)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("滚动速度")
                    Spacer()
                    Text("\(Int(store.marqueeSpeed)) 点/秒")
                        .font(.footnote.monospaced())
                        .foregroundStyle(.secondary)
                }
                Slider(
                    value: $store.marqueeSpeed,
                    in: SettingsStore.speedRange,
                    step: 10
                )
            }
            .padding(.vertical, 4)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("字体大小")
                    Spacer()
                    Text("\(Int(store.marqueeFontSize)) pt")
                        .font(.footnote.monospaced())
                        .foregroundStyle(.secondary)
                }
                Slider(
                    value: $store.marqueeFontSize,
                    in: SettingsStore.fontSizeRange,
                    step: 8
                )
            }
            .padding(.vertical, 4)

            Picker("屏幕方向", selection: $store.marqueeOrientation) {
                ForEach(MarqueeOrientation.allCases) { orientation in
                    Text(orientation.title).tag(orientation)
                }
            }
            .pickerStyle(.segmented)
        } header: {
            Text("滚动与排版")
        } footer: {
            Text("选「横屏」后手机会自动转到横向显示字幕，退出字幕模式或回到其它模式会自动转回竖屏。")
        }
    }

    private var modeFooter: String {
        switch store.mode {
        case .nightLight:
            return "常规夜灯：整屏保持设定色调与最高亮度。"
        case .police:
            return "警灯模式：仅用屏幕交替爆闪红光与蓝光（1 秒一循环），不动用闪光灯，默认常亮不退出。"
        case .sos:
            return store.morseTorch
                ? "摩斯求救：屏幕与手机闪光灯同时闪，播放三短、三长、三短（SOS 国际通用求救信号），循环滚动。"
                : "摩斯求救：仅屏幕闪烁，播放三短、三长、三短（SOS 国际通用求救信号），循环滚动。"
        case .marquee:
            return "滚动字幕：整屏循环滚动一段文字，适合店铺告示、活动提示、生日祝福等场景，默认常亮不退出。"
        }
    }

    private func isSelected(_ tone: ScreenTone) -> Bool {
        tone.hex.uppercased() == store.toneHex.uppercased()
    }
}

// MARK: - 色块

private struct ToneSwatch: View {
    let tone: ScreenTone
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(Color(hex: tone.hex))
                    .frame(width: 46, height: 46)
                    .overlay(
                        Circle().strokeBorder(Color.black.opacity(0.12), lineWidth: 0.8)
                    )
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color(hex: tone.hex).isLightBackground ? .black : .white)
                }
            }
            .overlay(
                Circle()
                    .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 2.5)
                    .frame(width: 52, height: 52)
            )
            Text(tone.name)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - 常用文案

private enum QuickText {
    static let samples = [
        "欢迎光临",
        "前方施工 减速慢行",
        "生日快乐 🎂",
        "正在直播 请勿打扰"
    ]
}

// MARK: - 字幕模板卡片

private struct TemplateChip: View {
    let template: MarqueeTemplate
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(template.backgroundGradient)

                Text("Aa 字幕")
                    .font(.system(size: 15, weight: template.weight, design: template.design))
                    .tracking(0.5)
                    .foregroundStyle(template.textGradient)
                    .shadow(
                        color: (template.glow ?? .clear).opacity(template.glow == nil ? 0 : 0.8),
                        radius: template.glow == nil ? 0 : 8
                    )
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, 6)
            }
            .frame(height: 52)
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(
                        isSelected ? Color.accentColor : Color.black.opacity(0.10),
                        lineWidth: isSelected ? 2.5 : 0.8
                    )
            )

            Text(template.name)
                .font(.caption2)
                .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
        }
    }
}