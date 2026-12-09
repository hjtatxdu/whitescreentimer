import SwiftUI
import UIKit

// MARK: - 滚动方向

enum MarqueeDirection: String, CaseIterable, Identifiable {
    case left, right, up, down

    var id: String { rawValue }

    var title: String {
        switch self {
        case .left:  return "向左"
        case .right: return "向右"
        case .up:    return "向上"
        case .down:  return "向下"
        }
    }

    var isHorizontal: Bool { self == .left || self == .right }
}

// MARK: - 屏幕方向

enum MarqueeOrientation: String, CaseIterable, Identifiable {
    case portrait, landscape

    var id: String { rawValue }

    var title: String { self == .portrait ? "竖屏" : "横屏" }

    var mask: UIInterfaceOrientationMask {
        self == .portrait ? .portrait : .landscape
    }
}

// MARK: - 屏幕旋转控制

/// 通过 AppDelegate 的 supportedInterfaceOrientations 回调切换竖屏 / 横屏
final class OrientationManager {

    static let shared = OrientationManager()

    private(set) var mask: UIInterfaceOrientationMask = .portrait

    private init() {}

    func apply(_ newMask: UIInterfaceOrientationMask) {
        let changed = newMask != mask
        mask = newMask

        guard let scene = activeScene() else { return }

        scene.keyWindow?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()

        // 没有变化时只同步一次，不必重复请求旋转
        if changed {
            scene.requestGeometryUpdate(.iOS(interfaceOrientations: newMask)) { _ in }
        }
        UIViewController.attemptRotationToDeviceOrientation()
    }

    private func activeScene() -> UIWindowScene? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
    }
}

// MARK: - 样式模板

struct MarqueeTemplate: Identifiable {

    let id: String
    let name: String
    /// 背景渐变（从上到下）
    let background: [Color]
    /// 文字渐变（从左到右）
    let textColors: [Color]
    /// 外发光颜色，nil 表示不加发光
    let glow: Color?
    let weight: Font.Weight
    let design: Font.Design
    let tracking: CGFloat
    /// 背景是否偏亮（决定提示文字用黑还是白）
    let isLightBackground: Bool

    var backgroundGradient: LinearGradient {
        LinearGradient(colors: background, startPoint: .top, endPoint: .bottom)
    }

    var textGradient: LinearGradient {
        LinearGradient(colors: textColors, startPoint: .leading, endPoint: .trailing)
    }

    static let all: [MarqueeTemplate] = [
        MarqueeTemplate(
            id: "neon",
            name: "霓虹紫",
            background: [Color(hex: "#0B0614"), Color(hex: "#1A0B33")],
            textColors: [Color(hex: "#FF5FB0"), Color(hex: "#9B6BFF"), Color(hex: "#59D8FF")],
            glow: Color(hex: "#B04CFF"),
            weight: .heavy,
            design: .rounded,
            tracking: 2,
            isLightBackground: false
        ),
        MarqueeTemplate(
            id: "aurora",
            name: "极光",
            background: [Color(hex: "#04121F"), Color(hex: "#06303C")],
            textColors: [Color(hex: "#7CFFD4"), Color(hex: "#5FD0FF"), Color(hex: "#B7A6FF")],
            glow: Color(hex: "#3FE0C8"),
            weight: .bold,
            design: .rounded,
            tracking: 1.5,
            isLightBackground: false
        ),
        MarqueeTemplate(
            id: "sunset",
            name: "落日",
            background: [Color(hex: "#FF8A3D"), Color(hex: "#FF3D77"), Color(hex: "#6A2CC7")],
            textColors: [Color.white, Color(hex: "#FFF3D6")],
            glow: Color(hex: "#FFB26B"),
            weight: .black,
            design: .default,
            tracking: 1,
            isLightBackground: false
        ),
        MarqueeTemplate(
            id: "cyber",
            name: "赛博绿",
            background: [Color(hex: "#000000"), Color(hex: "#04170A")],
            textColors: [Color(hex: "#9BFF6B"), Color(hex: "#22FF88")],
            glow: Color(hex: "#22FF88"),
            weight: .heavy,
            design: .monospaced,
            tracking: 1,
            isLightBackground: false
        ),
        MarqueeTemplate(
            id: "gold",
            name: "鎏金",
            background: [Color(hex: "#100C08"), Color(hex: "#2A1D0E")],
            textColors: [Color(hex: "#FFF3C4"), Color(hex: "#F0C46A"), Color(hex: "#B8862F")],
            glow: Color(hex: "#E0A94B"),
            weight: .heavy,
            design: .serif,
            tracking: 2,
            isLightBackground: false
        ),
        MarqueeTemplate(
            id: "paper",
            name: "极简白",
            background: [Color(hex: "#FFFFFF"), Color(hex: "#F2F2F7")],
            textColors: [Color(hex: "#111111"), Color(hex: "#333333")],
            glow: nil,
            weight: .bold,
            design: .default,
            tracking: 1,
            isLightBackground: true
        )
    ]

    static func template(id: String) -> MarqueeTemplate {
        all.first { $0.id == id } ?? all[0]
    }
}

// MARK: - 滚动字幕视图

/// 用 TimelineView 按时间推进偏移量，纯 GPU 绘制，不依赖逐帧手写 Timer。
struct MarqueeView: View {

    let text: String
    let template: MarqueeTemplate
    let fontSize: CGFloat
    /// 滚动速度，单位：点/秒
    let speed: CGFloat
    let direction: MarqueeDirection

    @State private var textSize: CGSize = .zero
    @State private var startDate = Date()

    var body: some View {
        GeometryReader { geo in
            let area = geo.size

            let shown = effectiveFont(for: area)

            ZStack(alignment: .topLeading) {
                Color.clear

                TimelineView(.animation) { context in
                    let elapsed = max(0, context.date.timeIntervalSince(startDate))
                    let point = placement(elapsed: elapsed, area: area)

                    label(size: shown)
                        .fixedSize()
                        .offset(x: point.x, y: point.y)
                }
            }
            .frame(width: area.width, height: area.height, alignment: .topLeading)
            .clipped()
            // 用一层透明副本量出文字尺寸（只随文字/字号变化，不参与逐帧刷新）
            .overlay(alignment: .topLeading) {
                label(size: shown)
                    .fixedSize()
                    .opacity(0)
                    .allowsHitTesting(false)
                    .background(
                        GeometryReader { proxy in
                            Color.clear.preference(key: MarqueeSizeKey.self, value: proxy.size)
                        }
                    )
            }
            .onPreferenceChange(MarqueeSizeKey.self) { size in
                textSize = size
            }
        }
        .onChange(of: text) { _ in
            startDate = Date()
        }
        .onChange(of: fontSize) { _ in
            startDate = Date()
        }
        .onChange(of: direction) { _ in
            startDate = Date()
        }
    }

    // MARK: 文字外观

    private func label(size: CGFloat) -> some View {
        Text(displayText)
            .font(.system(size: size, weight: template.weight, design: template.design))
            .tracking(template.tracking)
            .foregroundStyle(template.textGradient)
            .shadow(color: (template.glow ?? .clear).opacity(template.glow == nil ? 0 : 0.85), radius: template.glow == nil ? 0 : 16)
            .shadow(color: (template.glow ?? .clear).opacity(template.glow == nil ? 0 : 0.45), radius: template.glow == nil ? 0 : 34)
            .padding(.vertical, size * 0.16)
            .padding(.horizontal, size * 0.22)
    }

    /// 字号按屏幕高度收一下：横屏时超大字也不会被上下裁掉半截
    private func effectiveFont(for area: CGSize) -> CGFloat {
        let limit = max(24, area.height / 1.6)
        return min(fontSize, limit)
    }

    private var displayText: String {
        text.isEmpty ? " " : text
    }

    // MARK: 位置计算

    private func placement(elapsed: TimeInterval, area: CGSize) -> CGPoint {
        let w = textSize.width
        let h = textSize.height
        guard w > 0, h > 0 else {
            return CGPoint(x: (area.width - w) / 2, y: (area.height - h) / 2)
        }

        let v = max(speed, 1)

        switch direction {
        case .left:
            let span = area.width + w
            let pos = CGFloat(elapsed.truncatingRemainder(dividingBy: Double(span / v))) * v
            return CGPoint(x: area.width - pos, y: (area.height - h) / 2)

        case .right:
            let span = area.width + w
            let pos = CGFloat(elapsed.truncatingRemainder(dividingBy: Double(span / v))) * v
            return CGPoint(x: -w + pos, y: (area.height - h) / 2)

        case .up:
            let span = area.height + h
            let pos = CGFloat(elapsed.truncatingRemainder(dividingBy: Double(span / v))) * v
            return CGPoint(x: (area.width - w) / 2, y: area.height - pos)

        case .down:
            let span = area.height + h
            let pos = CGFloat(elapsed.truncatingRemainder(dividingBy: Double(span / v))) * v
            return CGPoint(x: (area.width - w) / 2, y: -h + pos)
        }
    }
}

private struct MarqueeSizeKey: PreferenceKey {
    static var defaultValue: CGSize = .zero

    static func reduce(value: inout CGSize, nextValue: () -> CGSize) {
        let next = nextValue()
        if next.width > 0 || next.height > 0 {
            value = next
        }
    }
}