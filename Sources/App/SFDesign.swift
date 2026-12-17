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
                .font(SFType.serif(46))
                .tracking(4.0)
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

/// 光谱指纹：一条能拖的能量条。横着扫一遍，就是在歌里走一遍。
/// （没有真实音频分析，形态由歌名散列决定 —— 只负责「看得出形状」，拖动负责跳到那个位置。）
struct SFSpectralBar: View {
    var song: Song
    var palette: SFPalette
    var width: CGFloat = 62
    var onSeek: ((Double) -> Void)? = nil

    @State private var dragX: CGFloat? = nil

    private var seed: Double {
        Double(abs(song.name.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }))
    }

    var body: some View {
        ZStack(alignment: .leading) {
            HStack(alignment: .center, spacing: 1.5) {
                ForEach(0..<22, id: \.self) { i in
                    let h = 2.0 + abs(sin(Double(i) * 0.9 + seed * 0.017)) * 13.0
                    let f = dragX.map { $0 / max(1, width) }
                    let passed = f.map { Double(i) / 22.0 <= $0 } ?? false
                    Capsule()
                        .fill(passed ? palette.accentC : palette.accentC.opacity(0.30))
                        .frame(width: 1.3, height: h)
                }
            }
            .frame(width: width, alignment: .leading)

            if let x = dragX {
                Rectangle()
                    .fill(Color.white.opacity(0.65))
                    .frame(width: 1, height: 16)
                    .offset(x: x)
                Text(SFTime.mmss(Double(x / max(1, width)) * max(1, song.duration)))
                    .font(SFType.mono(8))
                    .foregroundStyle(palette.inkC)
                    .offset(x: min(x, width - 26), y: -14)
            }
        }
        .frame(width: width, height: 16)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { v in dragX = max(0, min(width, v.location.x)) }
                .onEnded { v in
                    let f = max(0, min(1, v.location.x / max(1, width)))
                    dragX = nil
                    onSeek?(f)
                }
        )
        .animation(.easeOut(duration: 0.2), value: dragX)
    }
}

/// 液态进度条：一条极细的线，前面带一点拖尾光；拖的时候才出现珠子
struct SFLiquidProgress: View {
    var value: Double
    var palette: SFPalette
    var onScrub: ((Double) -> Void)? = nil

    @State private var dragging = false
    @State private var local: Double = 0

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let v = max(0, min(1, dragging ? local : value))
            ZStack(alignment: .leading) {
                // 底：一根几乎看不见的线
                Rectangle()
                    .fill(Color.white.opacity(palette.isLight ? 0.14 : 0.09))
                    .frame(height: 0.8)
                // 已播：渐变 + 外发光
                LinearGradient(colors: [palette.accentC.opacity(0.55),
                                        palette.accentC,
                                        palette.accent2C],
                               startPoint: .leading, endPoint: .trailing)
                    .frame(width: w * v, height: 1.4)
                    .shadow(color: palette.accentC.opacity(0.9), radius: 6)
                // 头：只有拖动时才长大
                Circle()
                    .fill(Color.white)
                    .frame(width: dragging ? 9 : 3, height: dragging ? 9 : 3)
                    .shadow(color: palette.accentC, radius: dragging ? 8 : 3)
                    .offset(x: max(0, w * v - (dragging ? 4.5 : 1.5)))
            }
            .frame(height: 22)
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
        .frame(height: 22)
    }
}

/// 一团光，不是一颗球。
/// 设计稿里那几个入口不是玻璃弹珠：它没有硬边、没有高光点，
/// 只是「一处分不清边界的亮」，中心偏亮、边缘化进背景，外面一圈极淡的轨道。
struct SFNebula: View {
    var a: Color
    var b: Color
    var size: CGFloat = 56
    var strength: Double = 1

    var body: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [a.opacity(0.50 * strength),
                                              b.opacity(0.26 * strength),
                                              .clear],
                                     center: UnitPoint(x: 0.40, y: 0.36),
                                     startRadius: 0, endRadius: size * 0.66))
                .frame(width: size * 1.5, height: size * 1.5)
                .blur(radius: size * 0.10)
            Circle()
                .fill(RadialGradient(colors: [Color.white.opacity(0.42 * strength), .clear],
                                     center: UnitPoint(x: 0.43, y: 0.37),
                                     startRadius: 0, endRadius: size * 0.26))
                .frame(width: size, height: size)
                .blur(radius: size * 0.06)
            Circle()
                .strokeBorder(
                    LinearGradient(colors: [Color.white.opacity(0.22 * strength),
                                            Color.white.opacity(0.02),
                                            a.opacity(0.18 * strength)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 0.5)
                .frame(width: size * 0.98, height: size * 0.98)
        }
        .frame(width: size * 1.1, height: size * 1.1)
    }
}

/// 一个情绪入口：一团光 + 一圈偏心的轨道 + 两个字
struct SFMoodOrb: View {
    var title: String
    var sub: String
    var a: Color
    var b: Color
    var palette: SFPalette
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                ZStack {
                    SFNebula(a: a, b: b, size: 56, strength: 0.95)
                    // 轨道弧：只有一小段，暗示「它在转」
                    Circle()
                        .trim(from: 0.10, to: 0.42)
                        .stroke(LinearGradient(colors: [Color.white.opacity(0.55), .clear],
                                               startPoint: .leading, endPoint: .trailing),
                                style: StrokeStyle(lineWidth: 0.6, lineCap: .round))
                        .frame(width: 76, height: 76)
                        .rotationEffect(.degrees(-24))
                }
                .frame(width: 76, height: 76)

                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .font(SFType.serif(14.5))
                        .tracking(2.2)
                        .foregroundStyle(palette.inkC.opacity(0.92))
                    Text(sub)
                        .font(SFType.mono(7))
                        .tracking(3.2)
                        .foregroundStyle(palette.ink2C.opacity(0.5))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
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
