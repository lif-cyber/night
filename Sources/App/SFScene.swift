import SwiftUI

// MARK: - 声场球
//
// 未来感不靠发光渐变，靠「一层一层的光在衰减」：
// 星尘（远）→ 外壳（薄）→ 丝状光流（内部）→ 核（亮）→ 唱片轨道（外环）。

private func sr(_ i: Int, _ salt: Double = 0) -> Double {
    let x = sin(Double(i) * 12.9898 + salt * 78.233) * 43758.5453
    return x - floor(x)
}

/// 声场球。level 0…1 控制形变，playing 控制呼吸速度。
struct SFSoundField: View {
    var accent: Color
    var accent2: Color
    var playing: Bool = true
    var level: Double = 0.45
    var showRing: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 40.0, paused: false)) { timeline in
            Canvas { g, size in
                draw(g, size: size, t: timeline.date.timeIntervalSinceReferenceDate)
            }
        }
        .drawingGroup(opaque: false)
    }

    private func draw(_ g: GraphicsContext, size: CGSize, t: Double) {
        var ctx = g
        let w = size.width, h = size.height
        let c = CGPoint(x: w / 2, y: h / 2)
        let r = min(w, h) * 0.30
        let breathe = playing ? (0.5 + 0.5 * sin(t * 1.15)) : 0.25
        let rr = r * (1 + 0.022 * breathe + 0.012 * level)

        // 1 · 星尘
        ctx.blendMode = .plusLighter
        for i in 0..<170 {
            let a = sr(i, 1) * 2 * .pi + t * (0.006 + 0.02 * sr(i, 7))
            let d = (0.42 + 1.05 * sr(i, 2)) * r
            let x = c.x + cos(a) * d
            let y = c.y + sin(a) * d * 0.86
            let s = 0.5 + 1.4 * sr(i, 3)
            let alpha = 0.10 + 0.28 * sr(i, 4) * (0.6 + 0.4 * breathe)
            ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: s, height: s)),
                     with: .color(accent.opacity(alpha)))
        }

        // 2 · 雾（远处的一团光）
        for i in 0..<3 {
            let off = CGPoint(x: c.x + (sr(i, 11) - 0.5) * r * 1.5,
                              y: c.y + (sr(i, 12) - 0.5) * r * 1.3)
            let rad = r * (0.9 + 0.5 * sr(i, 13))
            ctx.fill(Path(ellipseIn: CGRect(x: off.x - rad, y: off.y - rad, width: rad * 2, height: rad * 2)),
                     with: .radialGradient(
                        Gradient(colors: [accent.opacity(0.10), accent.opacity(0.03), .clear]),
                        center: off, startRadius: 0, endRadius: rad))
        }

        // 3 · 球体本身：透镜里的一团光
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - rr, y: c.y - rr, width: rr * 2, height: rr * 2)),
                 with: .radialGradient(
                    Gradient(colors: [
                        accent.opacity(0.30 + 0.10 * breathe),
                        accent2.opacity(0.14),
                        accent.opacity(0.05),
                        .clear
                    ]),
                    center: c, startRadius: 0, endRadius: rr))

        // 4 · 丝状光流（内部），逐条缓慢转
        ctx.blendMode = .plusLighter
        for i in 0..<16 {
            let base = Double(i) / 16 * 2 * .pi
            let spin = t * (0.10 + 0.06 * sr(i, 21)) + base
            let len = 0.72 + 0.34 * sr(i, 22)
            var p = Path()
            let startA = spin
            let endA = spin + len
            let wob = 0.30 + 0.22 * sr(i, 23)
            let p0 = CGPoint(x: c.x + cos(startA) * rr * 0.92,
                             y: c.y + sin(startA) * rr * 0.92 * wob)
            let p3 = CGPoint(x: c.x + cos(endA) * rr * 0.86,
                             y: c.y + sin(endA) * rr * 0.86 * wob)
            let p1 = CGPoint(x: c.x + cos(startA + 0.9) * rr * (0.35 + 0.3 * sr(i, 24)),
                             y: c.y + sin(startA + 0.9) * rr * 0.5)
            let p2 = CGPoint(x: c.x + cos(endA - 0.6) * rr * (0.5 + 0.3 * sr(i, 25)),
                             y: c.y + sin(endA - 0.6) * rr * 0.55)
            p.move(to: p0)
            p.addCurve(to: p3, control1: p1, control2: p2)
            let strong = 0.06 + 0.16 * sr(i, 26) * (0.5 + 0.5 * breathe)
            ctx.stroke(p, with: .linearGradient(
                Gradient(colors: [.clear, accent.opacity(strong), Color.white.opacity(strong * 0.7), .clear]),
                startPoint: p0, endPoint: p3),
                       lineWidth: 0.6 + 0.8 * sr(i, 27))
        }

        // 5 · 玻璃外壳：一道亮边 + 一层内反光
        let shell = Path(ellipseIn: CGRect(x: c.x - rr, y: c.y - rr, width: rr * 2, height: rr * 2))
        ctx.stroke(shell, with: .linearGradient(
            Gradient(colors: [Color.white.opacity(0.55), Color.white.opacity(0.10), accent.opacity(0.30), Color.white.opacity(0.04)]),
            startPoint: CGPoint(x: c.x - rr, y: c.y - rr),
            endPoint: CGPoint(x: c.x + rr, y: c.y + rr)),
                   lineWidth: 0.8)
        // 顶上的高光弧
        var arc = Path()
        arc.addArc(center: c, radius: rr * 0.985, startAngle: .degrees(196), endAngle: .degrees(286), clockwise: false)
        ctx.stroke(arc, with: .color(Color.white.opacity(0.55)), lineWidth: 1.4)
        // 底部内反光
        var arc2 = Path()
        arc2.addArc(center: c, radius: rr * 0.90, startAngle: .degrees(20), endAngle: .degrees(86), clockwise: false)
        ctx.stroke(arc2, with: .color(accent2.opacity(0.35)), lineWidth: 2.2)

        // 6 · 核
        let coreR = rr * (0.13 + 0.03 * breathe)
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - coreR * 3, y: c.y - coreR * 3, width: coreR * 6, height: coreR * 6)),
                 with: .radialGradient(Gradient(colors: [Color.white.opacity(0.55), .clear]),
                                       center: c, startRadius: 0, endRadius: coreR * 3))
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - coreR, y: c.y - coreR, width: coreR * 2, height: coreR * 2)),
                 with: .color(Color.white.opacity(0.92)))

        // 7 · 外环唱片轨道 + 彗尾
        guard showRing else { return }
        let ringR = rr * 1.26
        let tilt: CGFloat = 0.30
        var ring = Path()
        ring.addEllipse(in: CGRect(x: c.x - ringR, y: c.y - ringR * tilt, width: ringR * 2, height: ringR * 2 * tilt))
        ctx.stroke(ring, with: .color(accent.opacity(0.14)), lineWidth: 0.6)

        // 彗尾：一段逐渐变淡的弧，绕圈走
        let head = t * 0.32
        for k in 0..<26 {
            let a0 = head - Double(k) * 0.028
            var seg = Path()
            seg.addArc(center: c, radius: ringR, startAngle: .radians(a0), endAngle: .radians(a0 + 0.03), clockwise: false)
            // 压扁成椭圆：手动缩放路径
            let scale = CGAffineTransform(translationX: c.x, y: c.y)
                .scaledBy(x: 1, y: tilt)
                .translatedBy(x: -c.x, y: -c.y)
            seg = seg.applying(scale)
            ctx.stroke(seg, with: .color(Color.white.opacity(0.55 * (1 - Double(k) / 26.0))), lineWidth: 1.6)
        }
        let headPoint = CGPoint(x: c.x + cos(head) * ringR, y: c.y + sin(head) * ringR * tilt)
        ctx.fill(Path(ellipseIn: CGRect(x: headPoint.x - 4, y: headPoint.y - 4, width: 8, height: 8)),
                 with: .radialGradient(Gradient(colors: [Color.white, accent.opacity(0.2), .clear]),
                                       center: headPoint, startRadius: 0, endRadius: 6))
    }
}

// MARK: - 底部胶囊
//
// 全局唯一常驻控件：上滑开播放页，再上滑开队列。

struct SFCapsule: View {
    @ObservedObject var engine = MusicEngine.shared
    var palette: SFPalette
    var onOpen: () -> Void
    var onLyric: () -> Void

    @State private var drag: CGFloat = 0
    @State private var flash = false
    @State private var didSwipe = false

    private var hasSong: Bool { engine.current != nil }

    var body: some View {
        HStack(spacing: 13) {
            // 微缩声场：一颗 30pt 的球，光从里面透出来
            SFParticleSphere(accent: palette.accentC, accent2: palette.accent2C,
                             playing: engine.isPlaying, level: 0.6, showRing: false)
                .frame(width: 34, height: 34)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(Color.white.opacity(0.10), lineWidth: 0.5))

            VStack(alignment: .leading, spacing: 4) {
                Text(engine.current?.name ?? "还没有在放")
                    .font(SFType.serif(13.5, .regular))
                    .tracking(0.6)
                    .foregroundStyle(hasSong ? palette.inkC : palette.ink2C.opacity(0.85))
                    .lineLimit(1)
                Text(subtitle)
                    .font(SFType.mono(8.5))
                    .tracking(2.0)
                    .foregroundStyle(palette.ink2C.opacity(0.75))
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            Button(action: onLyric) {
                Text("词")
                    .font(SFType.sans(10.5, .ultraLight))
                    .foregroundStyle(palette.ink2C)
                    .frame(width: 26, height: 26)
                    .overlay(Circle().strokeBorder(palette.glassStroke.opacity(0.7), lineWidth: 0.5))
            }
            .buttonStyle(.plain)

            Button {
                engine.toggle()
                SFHaptic.tap()
            } label: {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(palette.isLight ? 0.5 : 0.07))
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.16), lineWidth: 0.5))
                        .shadow(color: palette.accentC.opacity(0.35), radius: 8)
                    Image(systemName: engine.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 10.5, weight: .light))
                        .foregroundStyle(palette.inkC)
                }
                .frame(width: 31, height: 31)
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, 9)
        .padding(.trailing, 10)
        .padding(.vertical, 8)
        .background {
            // 液态玻璃：底色 → 左端一团被歌染色的光 → 材质 → 顶部高光
            ZStack {
                Capsule(style: .continuous).fill(palette.isLight ? Color.white.opacity(0.72) : palette.bgTop.opacity(0.55))
                RadialGradient(colors: [palette.accentC.opacity(0.16), .clear],
                               center: UnitPoint(x: 0.08, y: 0.5),
                               startRadius: 2, endRadius: 130)
                    .clipShape(Capsule(style: .continuous))
                Capsule(style: .continuous).fill(.ultraThinMaterial)
                    .opacity(0.8)
            }
        }
        .overlay(alignment: .top) {
            Capsule(style: .continuous)
                .strokeBorder(
                    LinearGradient(colors: [Color.white.opacity(0.30), Color.white.opacity(0.04)],
                                   startPoint: .top, endPoint: .bottom),
                    lineWidth: 0.6)
                .mask(Capsule(style: .continuous).padding(.bottom, 1))
        }
        .overlay(alignment: .bottomLeading) {
            // 液态进度：贴着底边的一根发光线，前面带一点拖尾
            GeometryReader { geo in
                let w = geo.size.width
                let f = max(0, min(1, engine.progress))
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.04)).frame(height: 1)
                    Capsule()
                        .fill(LinearGradient(colors: [palette.accentC.opacity(0.0),
                                                      palette.accentC.opacity(0.75),
                                                      palette.accent2C.opacity(0.95)],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(0, w * f), height: 1)
                        .shadow(color: palette.accentC.opacity(0.8), radius: 5)
                    Circle()
                        .fill(Color.white.opacity(0.95))
                        .frame(width: 2.6, height: 2.6)
                        .shadow(color: palette.accentC, radius: 4)
                        .offset(x: max(0, w * f - 1.3))
                }
                .frame(maxHeight: .infinity, alignment: .bottom)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 1.5)
            .allowsHitTesting(false)
        }
        .overlay(Capsule(style: .continuous).strokeBorder(palette.glassStroke.opacity(0.8), lineWidth: 0.55))
        .shadow(color: .black.opacity(palette.isLight ? 0.12 : 0.55), radius: 26, y: 12)
        .shadow(color: palette.accentC.opacity(0.10), radius: 18, y: 2)
        .offset(x: min(0, drag) * 0.22, y: -min(0, drag) * 0.14)
        .overlay(
            // 长按收藏时，整颗胶囊的外环由虚变实
            Capsule(style: .continuous)
                .strokeBorder(palette.accentC.opacity(flash ? 0.85 : 0), lineWidth: 1)
                .shadow(color: palette.accentC.opacity(flash ? 0.7 : 0), radius: 12)
        )
        .contentShape(Capsule())
        .onTapGesture(perform: onOpen)
        .onLongPressGesture(minimumDuration: 0.40) {
            if let song = engine.current {
                _ = Library.shared.toggleFavorite(song)
                SFHaptic.tap()
                withAnimation(.easeOut(duration: 0.18)) { flash = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
                    withAnimation(.easeIn(duration: 0.35)) { flash = false }
                }
            }
        }
        .gesture(
            DragGesture(minimumDistance: 10)
                .onChanged { v in
                    drag = v.translation.width
                    // 左滑切歌：滑过 60 就切一次，切完锁住，避免一路滑一路跳
                    if v.translation.width < -60, !didSwipe {
                        didSwipe = true
                        engine.next()
                        SFHaptic.soft()
                    }
                }
                .onEnded { v in
                    let up = v.translation.height < -26
                    let left = v.translation.width < -40
                    drag = 0
                    didSwipe = false
                    if up { onOpen() } else if left { engine.next() }
                }
        )
    }

    private var subtitle: String {
        guard let s = engine.current else { return "SEARCH · 搜索一首歌" }
        return s.artist.isEmpty ? "未知艺术家" : s.artist
    }
}

// MARK: - 曲库光轨
//
// 3D 环：近大远小，拖一下带惯性。

struct SFOrbitItem: Identifiable {
    let id: String
    let title: String
    let sub: String
    let a: Color
    let b: Color
}

struct SFOrbit: View {
    var items: [SFOrbitItem]
    @Binding var angle: Double
    var palette: SFPalette
    var onPick: (Int) -> Void

    @State private var dragging = false
    @State private var last = 0.0

    private var count: Int { max(items.count, 1) }
    private var current: Int {
        let n = Double(count)
        var idx = Int(((-angle).truncatingRemainder(dividingBy: 2 * .pi) / (2 * .pi)) * n)
        idx = ((idx % count) + count) % count
        return idx
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                TimelineView(.animation(minimumInterval: 1 / 30)) { tl in
                    let t = tl.date.timeIntervalSinceReferenceDate
                    Canvas { ctx, size in
                        var ctx = ctx
                        let c = CGPoint(x: size.width / 2, y: size.height * 0.5)
                        let rx = min(size.width * 0.33, size.height * 0.26)
                        let ry = rx * 0.34
                        let n = count

                        var order: [(Int, Double, CGPoint, Double)] = []
                        for i in 0..<n {
                            // 少于三张时不要对半摆到屏幕两端，走一段弧更像「一排唱片」
                            let spread = n <= 2 ? 0.62 : 1.0
                            let th = angle + Double(i) / Double(n) * 2 * .pi * spread
                            let depth = sin(th)
                            let x = c.x + cos(th) * rx
                            let y = c.y + depth * ry
                            let scale = 0.52 + 0.48 * (depth + 1) / 2
                            order.append((i, depth, CGPoint(x: x, y: y), scale))
                        }
                        order.sort { $0.1 < $1.1 }

                        // 三条同心光轨：唱片是「挂在轨道上」，不是浮在空气里
                        for k in 0..<3 {
                            let rr = rx * (0.72 + 0.16 * Double(k))
                            let rect = CGRect(x: c.x - rr, y: c.y - ry * (0.72 + 0.16 * Double(k)),
                                              width: rr * 2, height: ry * (0.72 + 0.16 * Double(k)) * 2)
                            ctx.stroke(Path(ellipseIn: rect),
                                       with: .linearGradient(
                                        Gradient(colors: [palette.accentC.opacity(0.0),
                                                          palette.accentC.opacity(0.10 - 0.02 * Double(k)),
                                                          palette.accent2C.opacity(0.0)]),
                                        startPoint: CGPoint(x: rect.minX, y: rect.midY),
                                        endPoint: CGPoint(x: rect.maxX, y: rect.midY)),
                                       lineWidth: 0.6)
                        }

                        for (i, depth, p, scale) in order {
                            let item = items[i]
                            let rad = rx * 0.34 * scale
                            let alpha = 0.34 + 0.66 * (depth + 1) / 2
                            // 地面倒影
                            if depth > -0.2 {
                                ctx.fill(Path(ellipseIn: CGRect(x: p.x - rad * 0.8, y: p.y + rad * 0.55,
                                                                width: rad * 1.6, height: rad * 0.26)),
                                         with: .radialGradient(
                                            Gradient(colors: [item.a.opacity(0.22 * alpha), .clear]),
                                            center: CGPoint(x: p.x, y: p.y + rad * 0.68),
                                            startRadius: 0, endRadius: rad * 0.9))
                            }
                            // 外辉：让唱片有一点「亮在暗里」的扩散
                            let halo = rad * 1.7
                            ctx.fill(Path(ellipseIn: CGRect(x: p.x - halo, y: p.y - halo,
                                                            width: halo * 2, height: halo * 2)),
                                     with: .radialGradient(
                                        Gradient(colors: [item.a.opacity(0.20 * alpha), .clear]),
                                        center: p, startRadius: rad * 0.6, endRadius: halo))
                            ctx.fill(Path(ellipseIn: CGRect(x: p.x - rad, y: p.y - rad, width: rad * 2, height: rad * 2)),
                                     with: .radialGradient(
                                        Gradient(colors: [item.a.opacity(0.72 * alpha),
                                                          item.b.opacity(0.52 * alpha),
                                                          item.b.opacity(0.10 * alpha),
                                                          .clear]),
                                        center: CGPoint(x: p.x - rad * 0.18, y: p.y - rad * 0.22),
                                        startRadius: 0, endRadius: rad * 1.12))
                            // 外圈极细的边，只勾一个轮廓
                            ctx.stroke(Path(ellipseIn: CGRect(x: p.x - rad * 0.99, y: p.y - rad * 0.99,
                                                              width: rad * 1.98, height: rad * 1.98)),
                                       with: .color(Color.white.opacity(0.10 * alpha)), lineWidth: 0.5)
                            // 唱片纹：三层，越外越淡
                            for g in 0..<3 {
                                let gr = rad * (0.48 + 0.17 * Double(g))
                                ctx.stroke(Path(ellipseIn: CGRect(x: p.x - gr, y: p.y - gr,
                                                                  width: gr * 2, height: gr * 2)),
                                           with: .color(Color.white.opacity((0.11 - 0.03 * Double(g)) * alpha)),
                                           lineWidth: 0.5)
                            }
                            // 中心孔
                            ctx.fill(Path(ellipseIn: CGRect(x: p.x - rad * 0.10, y: p.y - rad * 0.10,
                                                            width: rad * 0.20, height: rad * 0.20)),
                                     with: .color(Color.white.opacity(0.55 * alpha)))
                            // 高光边
                            var hi = Path()
                            hi.addArc(center: p, radius: rad * 0.98, startAngle: .degrees(200), endAngle: .degrees(300), clockwise: false)
                            ctx.stroke(hi, with: .color(Color.white.opacity(0.30 * alpha)), lineWidth: 1)
                        }
                        _ = t
                    }
                }
                .frame(width: w, height: h)

                // 当前项标题
                if items.indices.contains(current) {
                    VStack(spacing: 6) {
                        Text(items[current].title)
                            .font(SFType.serif(27))
                            .tracking(3.2)
                            .foregroundStyle(palette.inkC)
                            .lineLimit(1)
                        Text(items[current].sub)
                            .font(SFType.mono(8.5))
                            .tracking(3.6)
                            .foregroundStyle(palette.ink2C.opacity(0.7))
                    }
                    .offset(y: h * 0.30)
                    .animation(.easeOut(duration: 0.2), value: current)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        if !dragging { dragging = true; last = 0 }
                        let dx = Double(v.translation.width)
                        angle += (dx - last) * 0.010
                        if abs(dx - last) > 42 { SFHaptic.soft() }
                        last = dx
                    }
                    .onEnded { v in
                        dragging = false
                        let moved = abs(v.translation.width) + abs(v.translation.height)
                        if moved < 8 {
                            // 没动就算点：直接进这张唱片
                            onPick(current)
                            return
                        }
                        let inertia = Double(v.predictedEndTranslation.width - v.translation.width) * 0.0045
                        withAnimation(.easeOut(duration: 0.9)) { angle += inertia }
                    }
            )
        }
    }
}
