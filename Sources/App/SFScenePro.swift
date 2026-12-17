import SwiftUI

// MARK: - 声场球（pro）
//
// 设计稿里那颗球不是「一个发光圆」，是三层东西叠出来的：
// 1) 球面上密到能看出面积的一层粒子（斐波那契分布 + 自转 + 透视）
// 2) 球内部几缕缓慢游动的丝状光
// 3) 一层只有边缘发亮的玻璃壳，和外环唱片轨道
// converge 0→1 让粒子从远处收拢成球，首启动画就是它。

private func pr(_ i: Int, _ salt: Double = 0) -> Double {
    let x = sin(Double(i) * 12.9898 + salt * 78.233) * 43758.5453
    return x - floor(x)
}

struct SFParticleSphere: View {
    var accent: Color
    var accent2: Color
    var playing: Bool = true
    var level: Double = 0.45
    var showRing: Bool = true
    /// 0 = 粒子散在远处，1 = 收成一颗球
    var converge: Double = 1
    var spin: Double = 1

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 40.0)) { tl in
            Canvas { g, size in
                draw(g, size: size, t: tl.date.timeIntervalSinceReferenceDate)
            }
        }
        .drawingGroup(opaque: false)
    }

    private func draw(_ g: GraphicsContext, size: CGSize, t: Double) {
        var ctx = g
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        let base = min(size.width, size.height) * 0.30
        let breathe = playing ? (0.5 + 0.5 * sin(t * 1.1)) : 0.2
        let cv = max(0.001, min(1, converge))
        let r = base * (0.55 + 0.45 * cv) * (1 + 0.02 * breathe + 0.015 * level)
        let fade = 0.15 + 0.85 * cv

        ctx.blendMode = .plusLighter

        // 远处的尘（不收拢，负责氛围）
        for i in 0..<140 {
            let a = pr(i, 1) * 2 * .pi + t * (0.008 + 0.02 * pr(i, 7))
            let d = (0.55 + 1.15 * pr(i, 2)) * base
            let p = CGPoint(x: c.x + cos(a) * d, y: c.y + sin(a) * d * 0.84)
            let s = 0.5 + 1.3 * pr(i, 3)
            ctx.fill(Path(ellipseIn: CGRect(x: p.x, y: p.y, width: s, height: s)),
                     with: .color(accent.opacity((0.06 + 0.22 * pr(i, 4)) * fade)))
        }

        // 雾
        for i in 0..<3 {
            let off = CGPoint(x: c.x + (pr(i, 11) - 0.5) * r * 1.4,
                              y: c.y + (pr(i, 12) - 0.5) * r * 1.2)
            let rad = r * (0.9 + 0.6 * pr(i, 13))
            ctx.fill(Path(ellipseIn: CGRect(x: off.x - rad, y: off.y - rad, width: rad * 2, height: rad * 2)),
                     with: .radialGradient(
                        Gradient(colors: [accent.opacity(0.09 * fade), accent.opacity(0.03 * fade), .clear]),
                        center: off, startRadius: 0, endRadius: rad))
        }

        // 球体底光
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                 with: .radialGradient(
                    Gradient(colors: [accent.opacity(0.22 * fade), accent2.opacity(0.10 * fade), .clear]),
                    center: c, startRadius: 0, endRadius: r))

        // 1 · 球面粒子
        let n = 380
        let spinA = t * 0.16 * spin
        let tiltA = 0.38
        var dots: [(CGPoint, Double, Double)] = []
        dots.reserveCapacity(n)
        for i in 0..<n {
            let yy = 1 - (Double(i) / Double(n - 1)) * 2
            let ring = (1 - yy * yy).squareRoot()
            let th = Double(i) * 2.399963229728653
            var x = cos(th) * ring
            var z = sin(th) * ring
            // 绕 Y 轴自转
            let x1 = x * cos(spinA) - z * sin(spinA)
            let z1 = x * sin(spinA) + z * cos(spinA)
            x = x1
            z = z1
            // 轻微倾斜
            let y2 = yy * cos(tiltA) - z * sin(tiltA)
            let z2 = yy * sin(tiltA) + z * cos(tiltA)
            let persp = 1.55 / (1.55 + z2 * 0.85)
            let rr = r * cv
            let px = c.x + x * rr * persp
            let py = c.y + y2 * rr * persp
            let depth = (z2 + 1) / 2
            dots.append((CGPoint(x: px, y: py), depth, persp))
        }
        dots.sort { $0.1 < $1.1 }
        for (p, depth, persp) in dots {
            let s = (0.5 + 1.9 * depth) * (0.8 + 0.3 * persp)
            let alpha = (0.05 + 0.55 * depth) * fade
            ctx.fill(Path(ellipseIn: CGRect(x: p.x, y: p.y, width: s, height: s)),
                     with: .color(accent.opacity(alpha)))
            if depth > 0.86 {
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - s, y: p.y - s, width: s * 3, height: s * 3)),
                         with: .radialGradient(
                            Gradient(colors: [Color.white.opacity(0.30 * fade), .clear]),
                            center: p, startRadius: 0, endRadius: s * 1.5))
            }
        }

        // 2 · 丝状光流
        for i in 0..<18 {
            let baseA = Double(i) / 18 * 2 * .pi
            let spin2 = t * (0.12 + 0.07 * pr(i, 21)) + baseA
            let len = 0.7 + 0.5 * pr(i, 22)
            let wob = 0.34 + 0.2 * pr(i, 23)
            let p0 = CGPoint(x: c.x + cos(spin2) * r * 0.94,
                             y: c.y + sin(spin2) * r * 0.94 * wob)
            let p3 = CGPoint(x: c.x + cos(spin2 + len) * r * 0.88,
                             y: c.y + sin(spin2 + len) * r * 0.88 * wob)
            let p1 = CGPoint(x: c.x + cos(spin2 + 0.9) * r * (0.30 + 0.30 * pr(i, 24)),
                             y: c.y + sin(spin2 + 0.9) * r * 0.48)
            let p2 = CGPoint(x: c.x + cos(spin2 + len - 0.6) * r * (0.45 + 0.30 * pr(i, 25)),
                             y: c.y + sin(spin2 + len - 0.6) * r * 0.52)
            var path = Path()
            path.move(to: p0)
            path.addCurve(to: p3, control1: p1, control2: p2)
            let strong = (0.05 + 0.15 * pr(i, 26)) * fade * (0.6 + 0.4 * breathe)
            ctx.stroke(path,
                       with: .linearGradient(
                        Gradient(colors: [.clear, accent.opacity(strong),
                                          Color.white.opacity(strong * 0.8), .clear]),
                        startPoint: p0, endPoint: p3),
                       lineWidth: 0.5 + 0.9 * pr(i, 27))
        }

        // 3 · 玻璃壳
        let shellRect = CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)
        ctx.stroke(Path(ellipseIn: shellRect),
                   with: .linearGradient(
                    Gradient(colors: [Color.white.opacity(0.52 * fade),
                                      Color.white.opacity(0.06 * fade),
                                      accent.opacity(0.26 * fade),
                                      Color.white.opacity(0.03 * fade)]),
                    startPoint: CGPoint(x: shellRect.minX, y: shellRect.minY),
                    endPoint: CGPoint(x: shellRect.maxX, y: shellRect.maxY)),
                   lineWidth: 0.9)
        var top = Path()
        top.addArc(center: c, radius: r * 0.985, startAngle: .degrees(198), endAngle: .degrees(288), clockwise: false)
        ctx.stroke(top, with: .color(Color.white.opacity(0.5 * fade)), lineWidth: 1.5)
        var bottom = Path()
        bottom.addArc(center: c, radius: r * 0.90, startAngle: .degrees(18), endAngle: .degrees(84), clockwise: false)
        ctx.stroke(bottom, with: .color(accent2.opacity(0.32 * fade)), lineWidth: 2.2)

        // 核
        let coreR = r * (0.10 + 0.03 * breathe)
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - coreR * 3.4, y: c.y - coreR * 3.4,
                                        width: coreR * 6.8, height: coreR * 6.8)),
                 with: .radialGradient(Gradient(colors: [Color.white.opacity(0.5 * fade), .clear]),
                                       center: c, startRadius: 0, endRadius: coreR * 3.4))
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - coreR, y: c.y - coreR,
                                        width: coreR * 2, height: coreR * 2)),
                 with: .color(Color.white.opacity(0.9 * fade)))

        // 4 · 外环唱片轨道 + 彗尾
        guard showRing else { return }
        let ringR = r * 1.24
        let tilt: CGFloat = 0.30
        var ring = Path()
        ring.addEllipse(in: CGRect(x: c.x - ringR, y: c.y - ringR * tilt,
                                   width: ringR * 2, height: ringR * 2 * tilt))
        ctx.stroke(ring, with: .color(accent.opacity(0.13 * fade)), lineWidth: 0.6)

        let head = t * 0.34
        let squash = CGAffineTransform(translationX: c.x, y: c.y)
            .scaledBy(x: 1, y: tilt)
            .translatedBy(x: -c.x, y: -c.y)
        for k in 0..<26 {
            let a0 = head - Double(k) * 0.03
            var seg = Path()
            seg.addArc(center: c, radius: ringR, startAngle: .radians(a0),
                       endAngle: .radians(a0 + 0.032), clockwise: false)
            seg = seg.applying(squash)
            ctx.stroke(seg, with: .color(Color.white.opacity(0.5 * (1 - Double(k) / 26.0) * fade)),
                       lineWidth: 1.5)
        }
        let hp = CGPoint(x: c.x + cos(head) * ringR, y: c.y + sin(head) * ringR * tilt)
        ctx.fill(Path(ellipseIn: CGRect(x: hp.x - 4, y: hp.y - 4, width: 8, height: 8)),
                 with: .radialGradient(Gradient(colors: [Color.white, accent.opacity(0.25), .clear]),
                                       center: hp, startRadius: 0, endRadius: 6))
    }
}

// MARK: - 逐字歌词
//
// 有逐字时间轴就用遮罩一点点擦亮，没有就整行亮。

struct SFKaraokeLine: View {
    var text: String
    var chars: [LyricChar]?
    var lineStart: Double
    var active: Bool
    var size: CGFloat
    var palette: SFPalette

    var body: some View {
        if active {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { _ in
                row(now: MusicEngine.shared.lyricNowLive, active: true)
            }
        } else {
            row(now: 0, active: false)
        }
    }

    private func frac(_ now: Double) -> Double {
        guard active else { return 0 }
        guard let chars, !chars.isEmpty else { return 1 }
        let end = chars.last?.end ?? (lineStart + 4)
        guard end > lineStart else { return 1 }
        return max(0, min(1, (now - lineStart) / (end - lineStart)))
    }

    private func row(now: Double, active: Bool) -> some View {
        let f = frac(now)
        let base = Text(text)
            .font(SFType.serif(size, active ? .regular : .light))
            .foregroundStyle(active ? palette.inkC.opacity(0.26) : palette.ink2C.opacity(0.42))
            .lineSpacing(6)

        return base.overlay(alignment: .leading) {
            if active {
                Text(text)
                    .font(SFType.serif(size, .regular))
                    .foregroundStyle(palette.inkC)
                    .lineSpacing(6)
                    .shadow(color: palette.accentC.opacity(0.30), radius: 8)
                    .mask(alignment: .leading) {
                        GeometryReader { g in
                            Rectangle().frame(width: g.size.width * f, alignment: .leading)
                        }
                    }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - 首启：星尘汇聚

struct SFConverge: View {
    var palette: SFPalette
    @State private var p: Double = 0

    var body: some View {
        SFParticleSphere(accent: palette.accentC, accent2: palette.accent2C,
                         playing: true, level: 0.5, showRing: false, converge: p)
            .onAppear {
                withAnimation(.easeInOut(duration: 2.4)) { p = 1 }
            }
    }
}
