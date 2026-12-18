import SwiftUI

// MARK: - 玻璃球
//
// 参考图里那颗球不是「渐变圆」：它是一颗有厚度的玻璃。
// 结构：外辉 → 球体（内部暗、中心偏亮的星云）→ 内层丝状光 → 左上高光斑 →
//       一圈极亮的边（上亮下暗）→ 两条倾斜轨道环 + 环上小珠。

struct SFGlassOrb: View {
    var a: Color
    var b: Color
    var size: CGFloat = 240
    var rings: Bool = true
    var inner: Double = 1.0          // 内部星云强度
    var spin: Double = 1             // 丝状光转动速度
    var cover: URL? = nil            // 球内嵌入的专辑封面（无则用星云）

    var body: some View {
        ZStack {
            // 外辉
            Circle()
                .fill(RadialGradient(colors: [a.opacity(0.35), b.opacity(0.12), .clear],
                                     center: .center, startRadius: size * 0.30, endRadius: size * 0.78))
                .frame(width: size * 1.55, height: size * 1.55)
                .blur(radius: size * 0.06)

            // 轨道环（在球后面，能看见的部分从球两侧绕出）
            if rings {
                orbitRing(size: size, scale: 1.28, tilt: 74, opacity: 0.55)
                orbitRing(size: size, scale: 1.52, tilt: 66, opacity: 0.30)
            }

            // 球体
            Circle()
                .fill(
                    RadialGradient(colors: [a.opacity(0.55), b.opacity(0.30), Color.black.opacity(0.72)],
                                   center: UnitPoint(x: 0.40, y: 0.34),
                                   startRadius: 1, endRadius: size * 0.62)
                )
                .frame(width: size, height: size)
                .overlay { orbMesh.clipShape(Circle()) }
                .overlay(
                    // 专辑封面：裁成圆形填满球体，再压暗、叠一层玻璃色
                    Group {
                        if let cover {
                            AsyncImage(url: cover) { ph in
                                switch ph {
                                case .success(let img):
                                    img.resizable().scaledToFill()
                                default:
                                    RadialGradient(colors: [a.opacity(0.5), b.opacity(0.3), .black],
                                                   center: UnitPoint(x: 0.4, y: 0.34),
                                                   startRadius: 1, endRadius: size * 0.62)
                                }
                            }
                            .frame(width: size, height: size)
                            .clipped()
                            .overlay(
                                LinearGradient(colors: [Color.black.opacity(0.10),
                                                         Color.black.opacity(0.38)],
                                               startPoint: .top, endPoint: .bottom)
                            )
                            .overlay(
                                RadialGradient(colors: [a.opacity(0.18), .clear],
                                               center: .center, startRadius: 0, endRadius: size * 0.6)
                            )
                        }
                    }
                    .clipShape(Circle())
                )
                .overlay(
                    // 内部星云：几缕模糊的椭圆丝（有封面时只留很淡的玻璃光）
                    ZStack {
                        Ellipse()
                            .stroke(Color.white.opacity((cover == nil ? 0.30 : 0.14) * inner), lineWidth: size * 0.020)
                            .frame(width: size * 0.92, height: size * 0.46)
                            .rotationEffect(.degrees(-24))
                            .blur(radius: size * 0.045)
                        Ellipse()
                            .stroke(a.opacity((cover == nil ? 0.55 : 0.22) * inner), lineWidth: size * 0.016)
                            .frame(width: size * 0.78, height: size * 0.62)
                            .rotationEffect(.degrees(38))
                            .blur(radius: size * 0.050)
                        Ellipse()
                            .stroke(b.opacity((cover == nil ? 0.60 : 0.22) * inner), lineWidth: size * 0.012)
                            .frame(width: size * 0.56, height: size * 0.86)
                            .rotationEffect(.degrees(8))
                            .blur(radius: size * 0.055)
                        // 中心核：小而亮，不是一大团白雾
                        Circle()
                            .fill(RadialGradient(colors: [Color.white.opacity(cover == nil ? 0.40 : 0.18), .clear],
                                                 center: .center, startRadius: 0, endRadius: size * 0.10))
                            .frame(width: size * 0.20, height: size * 0.20)
                            .blur(radius: size * 0.015)
                    }
                    .blendMode(.plusLighter)
                    .clipShape(Circle())
                )
                .overlay(
                    // 左上的镜面高光
                    Ellipse()
                        .fill(Color.white.opacity(0.55))
                        .frame(width: size * 0.34, height: size * 0.19)
                        .rotationEffect(.degrees(-32))
                        .offset(x: -size * 0.22, y: -size * 0.30)
                        .blur(radius: size * 0.022)
                        .clipShape(Circle())
                )
                .overlay(
                    // 右下一点反光
                    Ellipse()
                        .fill(a.opacity(0.35))
                        .frame(width: size * 0.26, height: size * 0.11)
                        .rotationEffect(.degrees(-28))
                        .offset(x: size * 0.22, y: size * 0.30)
                        .blur(radius: size * 0.03)
                        .clipShape(Circle())
                )
                .overlay(
                    // 玻璃边：上亮下暗，右下一段暖色
                    Circle()
                        .strokeBorder(
                            LinearGradient(colors: [Color.white.opacity(0.85),
                                                    Color.white.opacity(0.10),
                                                    Color.white.opacity(0.05),
                                                    b.opacity(0.45)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            lineWidth: max(0.8, size * 0.006))
                )
                .shadow(color: .black.opacity(0.55), radius: size * 0.10, y: size * 0.05)
        }
        .frame(width: size * 1.2, height: size * 1.2)
    }

    /// 球内星云：iOS 18+ 用网格渐变做多色流动，旧系统退回径向渐变
    @ViewBuilder private var orbMesh: some View {
        if #available(iOS 18.0, *) {
            let edge = Color(red: 0.012, green: 0.018, blue: 0.035)
            let warm = SFColor.blend(a, Color(red: 1.0, green: 0.86, blue: 0.62), t: 0.45)
            MeshGradient(
                width: 3, height: 3,
                points: [
                    .init(0, 0), .init(0.5, 0), .init(1, 0),
                    .init(0, 0.5), .init(0.5, 0.46), .init(1, 0.5),
                    .init(0, 1), .init(0.5, 1), .init(1, 1)
                ],
                colors: [
                    edge, b.opacity(0.55), a.opacity(0.50),
                    b.opacity(0.50), warm.opacity(0.85), a.opacity(0.55),
                    Color.black.opacity(0.9), b.opacity(0.34), edge
                ]
            )
            .blur(radius: size * 0.012)
        } else {
            RadialGradient(colors: [a.opacity(0.6), b.opacity(0.32), Color.black.opacity(0.85)],
                           center: UnitPoint(x: 0.40, y: 0.34),
                           startRadius: 1, endRadius: size * 0.62)
        }
    }

    private func orbitRing(size: CGFloat, scale: CGFloat, tilt: Double, opacity: Double) -> some View {
        ZStack {
            Ellipse()
                .stroke(
                    LinearGradient(colors: [Color.white.opacity(0.0),
                                            Color.white.opacity(0.55 * opacity),
                                            a.opacity(0.35 * opacity),
                                            Color.white.opacity(0.0)],
                                   startPoint: .leading, endPoint: .trailing),
                    lineWidth: 0.9)
                .frame(width: size * scale, height: size * scale * 0.42)
                .rotation3DEffect(.degrees(tilt), axis: (x: 1, y: 0, z: 0), perspective: 0.35)
            // 环上小珠
            Circle()
                .fill(Color.white)
                .frame(width: 3.2, height: 3.2)
                .shadow(color: .white, radius: 4)
                .offset(x: size * scale * 0.46, y: -size * scale * 0.02)
                .rotation3DEffect(.degrees(tilt), axis: (x: 1, y: 0, z: 0), perspective: 0.35)
        }
    }
}

// MARK: - 液态波纹线
//
// 参考图里所有「线」都不直：它是一条被声音推起来的液面。
// 既做搜索页的分隔，也做播放进度。

struct SFWaveLine: View {
    var palette: SFPalette
    var progress: Double = 0
    var height: CGFloat = 26
    var amplitude: CGFloat = 5
    var animated: Bool = true
    var interactive: ((Double) -> Void)? = nil

    @State private var scrub: Double? = nil

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let v = max(0, min(1, scrub ?? progress))
            TimelineView(.animation(minimumInterval: animated ? 1.0 / 30.0 : 10)) { tl in
                let t = animated ? tl.date.timeIntervalSinceReferenceDate : 0
                Canvas { ctx, sz in
                    var c = ctx
                    let mid = sz.height / 2
                    func wave(_ amp: CGFloat, _ k: Double, _ phase: Double) -> Path {
                        var p = Path()
                        p.move(to: CGPoint(x: 0, y: mid))
                        var x: CGFloat = 0
                        while x <= sz.width {
                            let y = mid + sin(Double(x) / 46.0 * k + t * 1.2 + phase) * Double(amp)
                            p.addLine(to: CGPoint(x: x, y: CGFloat(y)))
                            x += 2
                        }
                        return p
                    }
                    c.blendMode = .plusLighter
                    c.stroke(wave(amplitude, 1.0, 0), with: .color(Color.white.opacity(0.10)), lineWidth: 1)
                    c.stroke(wave(amplitude * 0.6, 1.4, 1.2), with: .color(palette.accentC.opacity(0.18)), lineWidth: 1)

                    // 已经走过的一段：亮
                    let lit = CGRect(x: 0, y: 0, width: sz.width * v, height: sz.height)
                    c.clip(to: Path(lit))
                    c.blendMode = .plusLighter
                    c.stroke(wave(amplitude, 1.0, 0),
                             with: .linearGradient(
                                Gradient(colors: [palette.accentC, Color.white, palette.accent2C]),
                                startPoint: .zero,
                                endPoint: CGPoint(x: sz.width, y: 0)),
                             lineWidth: 1.6)
                    c.stroke(wave(amplitude, 1.0, 0), with: .color(Color.white.opacity(0.55)), lineWidth: 0.7)
                }
            }
            .frame(width: w, height: height)
            .overlay(alignment: .leading) {
                // 头部一颗亮点
                Circle()
                    .fill(Color.white)
                    .frame(width: 3.4, height: 3.4)
                    .shadow(color: palette.accentC, radius: 6)
                    .offset(x: max(0, w * v - 1.7))
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { d in scrub = min(1, max(0, d.location.x / max(w, 1))) }
                    .onEnded { d in
                        let f = min(1, max(0, d.location.x / max(w, 1)))
                        scrub = nil
                        interactive?(f)
                    }
            )
        }
        .frame(height: height)
        .mask(
            LinearGradient(stops: [.init(color: .clear, location: 0),
                                   .init(color: .black, location: 0.08),
                                   .init(color: .black, location: 0.92),
                                   .init(color: .clear, location: 1)],
                           startPoint: .leading, endPoint: .trailing)
        )
    }
}

// MARK: - 星云气泡
//
// 搜索页那些「意图」不是标准胶囊：是一团有边界感的星云，字浮在中间。

struct SFNebulaBubble: View {
    var text: String
    var palette: SFPalette
    var wide: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(SFType.serif(16))
                .tracking(1.6)
                .foregroundStyle(palette.inkC.opacity(0.95))
                .padding(.horizontal, wide ? 30 : 24)
                .padding(.vertical, wide ? 18 : 15)
                .nightGlass(cornerRadius: 30, tint: palette.accentC.opacity(0.10))
                .overlay {
                    ZStack {
                        Capsule().fill(
                            RadialGradient(colors: [palette.accentC.opacity(0.18),
                                                    palette.accent2C.opacity(0.10),
                                                    .clear],
                                           center: UnitPoint(x: 0.35, y: 0.4),
                                           startRadius: 2, endRadius: 120))
                        Capsule()
                            .fill(RadialGradient(colors: [Color.white.opacity(0.12), .clear],
                                                 center: UnitPoint(x: 0.7, y: 0.7),
                                                 startRadius: 1, endRadius: 90))
                    }
                    .clipShape(Capsule())
                }
                .overlay(
                    Capsule().strokeBorder(
                        LinearGradient(colors: [Color.white.opacity(0.28),
                                                Color.white.opacity(0.04),
                                                palette.accentC.opacity(0.18)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 0.6)
                )
                .shadow(color: palette.accentC.opacity(0.18), radius: 18, y: 4)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 彩虹光谱条（搜索结果右侧）
//
// 参考图里每首歌右边是一条悬浮的彩色光线，不是柱状图。

struct SFRainbowSpectrum: View {
    var song: Song
    var palette: SFPalette? = nil
    var width: CGFloat = 92
    var onSeek: ((Double) -> Void)? = nil
    @State private var scrub: Double? = nil

    private var seed: Double {
        Double(abs(song.name.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }))
    }

    var body: some View {
        ZStack(alignment: .leading) {
            Canvas { ctx, sz in
                let mid = sz.height / 2
                let n = 30
                var c = ctx
                c.blendMode = .plusLighter
                for i in 0..<n {
                    let x = sz.width * CGFloat(i) / CGFloat(n - 1)
                    let amp = 1.2 + abs(sin(Double(i) * 0.7 + seed * 0.021)) * Double(mid) * 0.82
                    let hue = Double(i) / Double(n)
                    let col = Color(hue: 0.52 + hue * 0.42, saturation: 0.65, brightness: 1.0)
                    var p = Path()
                    p.move(to: CGPoint(x: x, y: mid - CGFloat(amp)))
                    p.addLine(to: CGPoint(x: x, y: mid + CGFloat(amp)))
                    c.stroke(p,
                             with: .linearGradient(
                                Gradient(colors: [col.opacity(0.0), col.opacity(0.95), col.opacity(0.0)]),
                                startPoint: CGPoint(x: x, y: 0),
                                endPoint: CGPoint(x: x, y: sz.height)),
                             lineWidth: 1.6)
                }
            }
            .frame(width: width, height: 22)
            .blur(radius: 0.3)

            if let s = scrub {
                Rectangle()
                    .fill(Color.white.opacity(0.8))
                    .frame(width: 1, height: 20)
                    .offset(x: s * width)
            }
        }
        .frame(width: width, height: 22)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { d in scrub = min(1, max(0, d.location.x / width)) }
                .onEnded { d in
                    let f = min(1, max(0, d.location.x / width))
                    scrub = nil
                    onSeek?(f)
                }
        )
    }
}

// MARK: - 统计光柱（我的页）

struct SFStatBeam: View {
    var value: String
    var label: String
    var palette: SFPalette

    var body: some View {
        VStack(spacing: 0) {
            // 从光带上垂下的一根细光
            Rectangle()
                .fill(LinearGradient(colors: [Color.white.opacity(0.85),
                                              palette.accentC.opacity(0.35),
                                              .clear],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: 1, height: 26)
                .shadow(color: palette.accentC.opacity(0.9), radius: 5)
            Circle()
                .fill(Color.white)
                .frame(width: 3, height: 3)
                .shadow(color: palette.accentC, radius: 5)
                .padding(.top, 2)
            Text(value)
                .font(SFType.mono(15))
                .tracking(0.6)
                .foregroundStyle(palette.inkC)
                .padding(.top, 9)
            Text(label)
                .font(SFType.sans(10, .ultraLight))
                .tracking(3.0)
                .foregroundStyle(palette.ink2C.opacity(0.8))
                .padding(.top, 3)
        }
        .frame(maxWidth: .infinity)
    }
}
