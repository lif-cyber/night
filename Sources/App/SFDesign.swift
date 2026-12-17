import SwiftUI
import UIKit

// MARK: - 共用零件

/// 背景：一层会呼吸的暗光 + 四角暗角。所有页面共用，不铺卡片。
struct SFBackdrop: View {
    var palette: SFPalette
    var energy: Double = 0.5

    var body: some View {
        ZStack {
            LinearGradient(colors: [palette.bgTop, palette.bgBottom],
                           startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [palette.accentC.opacity(0.10 + 0.06 * energy), .clear],
                           center: UnitPoint(x: 0.5, y: 0.18),
                           startRadius: 0, endRadius: 420)
            RadialGradient(colors: [palette.accent2C.opacity(0.07), .clear],
                           center: UnitPoint(x: 0.86, y: 0.88),
                           startRadius: 0, endRadius: 340)
            // 暗角
            RadialGradient(colors: [.clear, Color.black.opacity(palette.isLight ? 0.10 : 0.55)],
                           center: .center, startRadius: 120, endRadius: 520)
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.55), value: palette.id)
    }
}

/// 玻璃浮层
struct SFGlassCard<Content: View>: View {
    var palette: SFPalette
    var radius: CGFloat = 28
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(palette.glassFill))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(colors: [palette.glassStroke, palette.glassStroke.opacity(0.35)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 0.7)
            )
            .shadow(color: .black.opacity(palette.isLight ? 0.10 : 0.40), radius: 26, y: 12)
    }
}

/// 页标题：极细宋体 + 一行拉开字距的小标签
struct SFPageTitle: View {
    var kicker: String
    var title: String
    var palette: SFPalette

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(kicker).sfLabel(palette.ink2C, size: 10)
            Text(title)
                .font(SFType.serif(40))
                .foregroundStyle(palette.inkC)
                .lineSpacing(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 极细行：没有卡片、没有图标，只有一条发丝线
struct SFLine: View {
    var palette: SFPalette
    var body: some View {
        Rectangle()
            .fill(palette.hair)
            .frame(height: 0.5)
    }
}

/// 频谱指纹：结果行左边的一小段竖线，长度由歌名散列决定
struct SFFingerprint: View {
    var seed: String
    var color: Color

    var body: some View {
        HStack(alignment: .center, spacing: 1.6) {
            ForEach(0..<7, id: \.self) { i in
                let seedValue = Double(seed.unicodeScalars.first?.value ?? 65)
                let h = 3.0 + abs(sin(Double(seed.count + i) * 1.7 + seedValue * 0.13)) * 11.0
                Capsule()
                    .fill(color.opacity(0.35 + 0.10 * Double(i % 3)))
                    .frame(width: 1.4, height: h)
            }
        }
        .frame(width: 18, height: 16)
    }
}

/// 液态进度条：一条极细的线，拖哪儿就从哪儿亮
struct SFLiquidProgress: View {
    var value: Double
    var palette: SFPalette
    var onScrub: ((Double) -> Void)? = nil

    @State private var dragging = false
    @State private var local: Double = 0

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let v = dragging ? local : value
            ZStack(alignment: .leading) {
                Capsule().fill(palette.hair).frame(height: 1.5)
                Capsule()
                    .fill(LinearGradient(colors: [palette.accentC, palette.accent2C],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(0, min(1, v)) * w, height: 1.5)
                Circle()
                    .fill(Color.white)
                    .frame(width: dragging ? 9 : 5, height: dragging ? 9 : 5)
                    .offset(x: max(0, min(1, v)) * w - (dragging ? 4.5 : 2.5))
                    .shadow(color: palette.accentC.opacity(0.9), radius: 6)
            }
            .frame(height: 18)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { d in
                        dragging = true
                        local = min(1, max(0, d.location.x / max(w, 1)))
                    }
                    .onEnded { d in
                        let f = min(1, max(0, d.location.x / max(w, 1)))
                        dragging = false
                        onScrub?(f)
                    }
            )
        }
        .frame(height: 18)
    }
}

/// 一颗小的「情绪球」：首页三个入口
struct SFMoodOrb: View {
    var title: String
    var sub: String
    var a: Color
    var b: Color
    var palette: SFPalette
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                ZStack {
                    Circle()
                        .fill(RadialGradient(colors: [a.opacity(0.95), b.opacity(0.35), .clear],
                                             center: UnitPoint(x: 0.35, y: 0.3),
                                             startRadius: 0, endRadius: 34))
                        .frame(width: 56, height: 56)
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.6))
                }
                Text(title)
                    .font(SFType.serif(14))
                    .foregroundStyle(palette.inkC)
                Text(sub).sfLabel(palette.ink2C, size: 8.5)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.plain)
    }
}

/// 时间格式
enum SFTime {
    static func mmss(_ s: Double) -> String {
        guard s.isFinite, s >= 0 else { return "0:00" }
        let t = Int(s.rounded())
        return String(format: "%d:%02d", t / 60, t % 60)
    }
}

// MARK: - 轻触感

enum SFHaptic {
    static func tap() {
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif
    }
    static func soft() {
        #if canImport(UIKit)
        UISelectionFeedbackGenerator().selectionChanged()
        #endif
    }
}
