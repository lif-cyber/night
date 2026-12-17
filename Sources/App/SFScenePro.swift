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
        let base = min(size.width, size.height) * 0.315
        let breathe = playing ? (0.5 + 0.5 * sin(t * 0.85)) : 0.15
        let cv = max(0.001, min(1, converge))
        let R = base * (0.62 + 0.38 * cv) * (1 + 0.014 * breathe + 0.012 * level)
        let fade = pow(cv, 0.7)

        ctx.blendMode = .plusLighter

        // ── 0 · 大气：一层很淡的球外辉光，让球「坐在」暗场里而不是贴在背景上
        let haloR = R * 2.55
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - haloR, y: c.y - haloR, width: haloR * 2, height: haloR * 2)),
                 with: .radialGradient(
                    Gradient(colors: [accent.opacity(0.055 * fade), accent2.opacity(0.022 * fade), .clear]),
                    center: c, startRadius: R * 0.5, endRadius: haloR))

        // ── 1 · 星尘：两层，远处的先画，慢转
        for i in 0..<190 {
            let a = pr(i, 1) * 2 * .pi + t * (0.006 + 0.014 * pr(i, 7))
            let d = (1.05 + 0.85 * pr(i, 2)) * R
            let p = CGPoint(x: c.x + cos(a) * d, y: c.y + sin(a) * d * 0.78)
            let sz = 0.4 + 1.0 * pr(i, 3)
            ctx.fill(Path(ellipseIn: CGRect(x: p.x, y: p.y, width: sz, height: sz)),
                     with: .color(accent.opacity((0.03 + 0.16 * pr(i, 4)) * fade)))
        }

        // ── 2 · 球体：内层很淡的体积光（不是实心，只是让粒子有「里」）
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - R * 0.92, y: c.y - R * 0.92,
                                        width: R * 1.84, height: R * 1.84)),
                 with: .radialGradient(
                    Gradient(colors: [accent.opacity(0.16 * fade), accent2.opacity(0.07 * fade), .clear]),
                    center: c, startRadius: 0, endRadius: R * 0.92))

        // ── 3 · 唱片轨道：两条同心的倾斜细环，先画在球后面，几乎只是一道呼吸
        let tilt: Double = 0.17
        for k in 0..<2 {
            let rr = R * (1.20 + 0.085 * Double(k))
            let rect = CGRect(x: c.x - rr, y: c.y - rr * tilt, width: rr * 2, height: rr * 2 * tilt)
            ctx.stroke(Path(ellipseIn: rect),
                       with: .linearGradient(
                        Gradient(colors: [accent.opacity(0.0),
                                          Color.white.opacity(0.13 * Double(k == 0 ? 1 : 0.55) * fade),
                                          accent.opacity(0.0)]),
                        startPoint: CGPoint(x: rect.minX, y: rect.midY),
                        endPoint: CGPoint(x: rect.maxX, y: rect.midY)),
                       lineWidth: 0.6)
        }

        // ── 4 · 球面粒子：斐波那契分布，越靠前越亮越大；三层景深
        let n = 900
        let spinA = t * 0.13 * spin
        let tiltA: Double = 0.40
        struct Dot { var p: CGPoint; var d: Double; var s: Double }
        var dots: [Dot] = []
        dots.reserveCapacity(n)
        for i in 0..<n {
            let yy = 1 - (Double(i) + 0.5) / Double(n) * 2
            let ring = (1 - yy * yy).squareRoot()
            let th = Double(i) * 2.399963229728653
            var x = cos(th) * ring
            var z = sin(th) * ring
            let x1 = x * cos(spinA) - z * sin(spinA)
            let z1 = x * sin(spinA) + z * cos(spinA)
            x = x1; z = z1
            let y2 = yy * cos(tiltA) - z * sin(tiltA)
            let z2 = yy * sin(tiltA) + z * cos(tiltA)
            // 呼吸：球面沿法线轻微起伏，像被声音推着
            let ripple = 1 + 0.012 * sin(t * 1.6 + yy * 4.2) * (playing ? 1 : 0.3)
            let persp = 2.35 / (2.35 - z2 * 0.62)
            let rr = R * cv * ripple
            let p = CGPoint(x: c.x + x * rr * persp, y: c.y + y2 * rr * persp)
            let depth = (z2 + 1) / 2
            let sz = (0.32 + 1.15 * pow(depth, 2.2)) * (0.75 + 0.35 * persp)
            dots.append(Dot(p: p, d: depth, s: sz))
        }
        dots.sort { $0.d < $1.d }
        for dot in dots {
            let d = dot.d
            let col = d > 0.52 ? accent : accent2
            let alpha = (0.04 + 0.66 * pow(d, 1.9)) * fade
            let s = dot.s
            if d > 0.90 {
                // 最前面那几十颗：给一点小小的光晕，像真的在发光
                ctx.fill(Path(ellipseIn: CGRect(x: dot.p.x - s * 1.9, y: dot.p.y - s * 1.9,
                                                width: s * 3.8, height: s * 3.8)),
                         with: .radialGradient(
                            Gradient(colors: [col.opacity(0.42 * fade), .clear]),
                            center: dot.p, startRadius: 0, endRadius: s * 1.9))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: dot.p.x - s / 2, y: dot.p.y - s / 2, width: s, height: s)),
                     with: .color(col.opacity(alpha)))
        }

        // ── 5 · 丝：八缕极细的光流，穿过球体内部又绕出去
        for i in 0..<9 {
            let a0 = Double(i) / 9 * 2 * .pi + t * (0.10 + 0.05 * pr(i, 21))
            let span = 1.05 + 0.55 * pr(i, 22)
            let wob = 0.22 + 0.14 * pr(i, 23)
            let p0 = CGPoint(x: c.x + cos(a0) * R * 1.02, y: c.y + sin(a0) * R * 1.02 * wob)
            let p3 = CGPoint(x: c.x + cos(a0 + span) * R * 0.98, y: c.y + sin(a0 + span) * R * 0.98 * wob)
            let p1 = CGPoint(x: c.x + cos(a0 + 0.75) * R * (0.18 + 0.22 * pr(i, 24)),
                             y: c.y + sin(a0 + 0.75) * R * 0.52)
            let p2 = CGPoint(x: c.x + cos(a0 + span - 0.55) * R * (0.30 + 0.26 * pr(i, 25)),
                             y: c.y + sin(a0 + span - 0.55) * R * 0.58)
            var path = Path()
            path.move(to: p0)
            path.addCurve(to: p3, control1: p1, control2: p2)
            let strong = (0.05 + 0.12 * pr(i, 26)) * fade * (0.55 + 0.45 * breathe)
            ctx.stroke(path,
                       with: .linearGradient(
                        Gradient(colors: [.clear, accent.opacity(strong),
                                          Color.white.opacity(strong * 1.25), .clear]),
                        startPoint: p0, endPoint: p3),
                       lineWidth: 0.45 + 0.55 * pr(i, 27))
        }

        // ── 6 · 玻璃壳：一整圈极淡的边 + 左上 90° 高光弧 + 右下 60° 冷弧
        let shellR = R * cv
        let shellRect = CGRect(x: c.x - shellR, y: c.y - shellR, width: shellR * 2, height: shellR * 2)
        ctx.stroke(Path(ellipseIn: shellRect),
                   with: .color(Color.white.opacity(0.055 * fade)), lineWidth: 0.6)
        var hi = Path()
        hi.addArc(center: c, radius: shellR * 0.995,
                  startAngle: .degrees(196), endAngle: .degrees(290), clockwise: false)
        ctx.stroke(hi,
                   with: .linearGradient(
                    Gradient(colors: [Color.white.opacity(0.0), Color.white.opacity(0.62 * fade),
                                      Color.white.opacity(0.0)]),
                    startPoint: CGPoint(x: c.x - shellR, y: c.y - shellR),
                    endPoint: CGPoint(x: c.x, y: c.y + shellR * 0.4)),
                   lineWidth: 1.1)
        var cool = Path()
        cool.addArc(center: c, radius: shellR * 0.985,
                    startAngle: .degrees(20), endAngle: .degrees(78), clockwise: false)
        ctx.stroke(cool, with: .color(accent2.opacity(0.30 * fade)), lineWidth: 1.6)

        // ── 7 · 核：一小颗白，外面裹一圈很薄的光
        let coreR = R * (0.030 + 0.006 * breathe)
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - coreR * 7, y: c.y - coreR * 7,
                                        width: coreR * 14, height: coreR * 14)),
                 with: .radialGradient(
                    Gradient(colors: [Color.white.opacity(0.30 * fade),
                                      accent.opacity(0.10 * fade), .clear]),
                    center: c, startRadius: 0, endRadius: coreR * 7))
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - coreR, y: c.y - coreR,
                                        width: coreR * 2, height: coreR * 2)),
                 with: .color(Color.white.opacity(0.92 * fade)))

        // ── 8 · 彗尾：只在外环上跑一小段，很细，顶端一颗更小的光
        guard showRing else { return }
        let ringR = R * 1.30
        let head = t * 0.30
        let squash = CGAffineTransform(translationX: c.x, y: c.y)
            .scaledBy(x: 1, y: tilt)
            .translatedBy(x: -c.x, y: -c.y)
        for k in 0..<30 {
            let a0 = head - Double(k) * 0.028
            var seg = Path()
            seg.addArc(center: c, radius: ringR, startAngle: .radians(a0),
                       endAngle: .radians(a0 + 0.030), clockwise: false)
            seg = seg.applying(squash)
            let a = pow(1 - Double(k) / 30.0, 1.6)
            ctx.stroke(seg, with: .color(Color.white.opacity(0.34 * a * fade)),
                       lineWidth: 0.9)
        }
        let hp = CGPoint(x: c.x + cos(head) * ringR, y: c.y + sin(head) * ringR * tilt)
        ctx.fill(Path(ellipseIn: CGRect(x: hp.x - 5, y: hp.y - 5, width: 10, height: 10)),
                 with: .radialGradient(
                    Gradient(colors: [Color.white.opacity(0.75 * fade), accent.opacity(0.18 * fade), .clear]),
                    center: hp, startRadius: 0, endRadius: 5))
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
