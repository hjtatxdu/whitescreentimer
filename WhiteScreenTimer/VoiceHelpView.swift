import SwiftUI
import UIKit

/// 语音控制的自检与配置页：
/// Siri / 快捷指令在侧载安装的 App 上时常认不到，这里给出一条一定能走通的路（URL + 快捷指令），
/// 并顺手把每条 URL 做成可复制、可试运行。
struct VoiceHelpView: View {

    @Environment(\.dismiss) private var dismiss
    @State private var copied: String?

    private struct Row: Identifiable {
        let id: String
        let title: String
        let url: String
        let icon: String
        let hint: String
    }

    private let rows: [Row] = [
        Row(id: "light", title: "夜灯", url: "autonightlight://start?mode=light",
            icon: "lightbulb.fill", hint: "要指定时长就写成 …&minutes=5（1–10）"),
        Row(id: "police", title: "警灯", url: "autonightlight://start?mode=police",
            icon: "light.beacon.max.fill", hint: "固定常亮，不用设时长"),
        Row(id: "sos", title: "摩斯求救", url: "autonightlight://start?mode=sos",
            icon: "sos", hint: "固定常亮，按设置里的方式闪"),
        Row(id: "marquee", title: "滚动字幕", url: "autonightlight://start?mode=marquee",
            icon: "text.bubble.fill", hint: "可加 &text=今晚有雨&template=neon&orientation=landscape"),
        Row(id: "stop", title: "关闭并还原", url: "autonightlight://stop",
            icon: "power", hint: "5 秒渐变回原亮度后退出")
    ]

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Label("先做 30 秒自检", systemImage: "stethoscope")
                        .font(.subheadline.weight(.semibold))
                    Text("打开「快捷指令」App → 搜索“自动夜灯”。")
                        .font(.footnote)
                    Text("• 能看到动作且手动运行成功 → App 没问题，是 Siri 的识别/索引问题，用下面的“手动建快捷指令”。\n• 完全搜不到，或运行也报错 → 到 设置 → Siri 与搜索，确认“自动夜灯”“快捷指令”开关都打开，再重启手机试一次。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)
            }

            Section {
                ForEach(rows) { row in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 8) {
                            Image(systemName: row.icon)
                                .frame(width: 22)
                                .foregroundStyle(.tint)
                            Text(row.title)
                            Spacer()
                            Button(copied == row.id ? "已复制" : "复制") {
                                UIPasteboard.general.string = row.url
                                copied = row.id
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                                    if copied == row.id { copied = nil }
                                }
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            Button("试一下") {
                                guard let url = URL(string: row.url) else { return }
                                UIApplication.shared.open(url)
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        }
                        Text(row.url)
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                            .truncationMode(.middle)
                        Text(row.hint)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                Text("每条动作的链接（可直接复制）")
            } footer: {
                Text("「试一下」会直接唤起 App，用来确认链接本身有效——不经过 Siri 也能用。")
            }

            Section {
                stepRow("1", "打开「快捷指令」App，点右上角 +")
                stepRow("2", "添加操作 → 搜“打开 URL”（英文 Open URL）")
                stepRow("3", "把上面复制的链接粘进去，给这条快捷指令起名：夜灯 / 警灯 / 求救 / 字幕 / 关灯")
                stepRow("4", "对 Siri 说：“嘿 Siri，夜灯”")
            } header: {
                Text("手动建一条（最稳，1 分钟）")
            } footer: {
                Text("Siri 运行的是「快捷指令」这个系统 App，不需要 App 自己被系统索引，所以在侧载安装的 App 上几乎不会失败。建 5 条就能覆盖全部动作。")
            }

            Section {
                Button {
                    if let url = URL(string: "shortcuts://") { UIApplication.shared.open(url) }
                } label: {
                    Label("打开「快捷指令」App", systemImage: "arrow.up.forward.app")
                }
            } footer: {
                Text("如果 Siri 依然提示“用 Siri 打开快捷指令时遇到问题”，多半是 Siri 语言与应用短语语言不一致：设置 → Siri 与搜索 → 语言，选“中文（中国大陆）”。")
            }
        }
        .navigationTitle("语音控制")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func stepRow(_ index: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(index)
                .font(.caption.weight(.bold))
                .frame(width: 18, height: 18)
                .background(Circle().fill(Color.accentColor.opacity(0.15)))
            Text(text)
                .font(.subheadline)
        }
    }
}
