import SwiftUI
import WidgetKit
import ActivityKit

// MARK: - NIGHT 系统分身
//
// 锁屏实时活动参考图：一整块深色玻璃，右侧一颗带环行星，
// 左上 Now Playing 胶囊，中间大标题，液面进度，三个细线控制键。
// 桌面小组件参考图：圆角玻璃方卡，中央发光星球 + 波线。
//
// 注意：Widget / Live Activity 不能跑 App 里的 TimelineView 动画，
// 也不能引用 App target 的 SFGlass，这里全部静态绘制一帧。

private func nightDeep() -> Color { Color(red: 0.02, green: 0.03, blue: 0.06) }
private func nightBlue() -> Color { Color(red: 0.36, green: 0.78, blue: 0.95) }
private func nightGold() -> Color { Color(red: 0.98, green: 0.80, blue: 0.52) }

private func mmss(_ t: Double) -> String {
    guard t.isFinite, t > 0 else { return "0:00" }
    return String(format: "%d:%02d", Int(t) / 60, Int(t) % 60)
}

private func nightURL(_ host: String) -> URL { URL(string: "night://\(host)")! }

// MARK: - 行星（玻璃球 + 倾斜光环）

struct NightPlanet: View {
    var accent: Color
    var size: CGFloat
    var ring: Bool = true

    var body: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [accent.opacity(0.50),
                                              Color(red: 0.16, green: 0.12, blue: 0.34).opacity(0.55),
                                              Color.black.opacity(0.85)],
                                     center: UnitPoint(x: 0.38, y: 0.32),
                                     startRadius: 1, endRadius: size * 0.62))
            // 内部云丝
            Ellipse()
                .stroke(Color.white.opacity(0.22), lineWidth: size * 0.02)
                .frame(width: size * 0.9, height: size * 0.42)
                .rotationEffect(.degrees(-24))
                .blur(radius: size * 0.05)
            Ellipse()
                .stroke(accent.opacity(0.40), lineWidth: size * 0.016)
                .frame(width: size * 0.72, height: size * 0.58)
                .rotationEffect(.degrees(36))
                .blur(radius: size * 0.05)
            Circle()
                .fill(RadialGradient(colors: [Color.white.opacity(0.5), .clear],
                                     center: .center, startRadius: 0, endRadius: size * 0.15))
                .frame(width: size * 0.3, height: size * 0.3)
            // 镜面高光
            Ellipse()
                .fill(Color.white.opacity(0.5))
                .frame(width: size * 0.32, height: size * 0.17)
                .rotationEffect(.degrees(-32))
                .offset(x: -size * 0.2, y: -size * 0.28)
                .blur(radius: size * 0.02)
            Circle()
                .strokeBorder(LinearGradient(colors: [Color.white.opacity(0.8),
                                                       Color.white.opacity(0.08),
                                                       accent.opacity(0.4)],
                                              startPoint: .topLeading, endPoint: .bottomTrailing),
                              lineWidth: max(0.8, size * 0.008))
            if ring {
                Ellipse()
                    .stroke(LinearGradient(colors: [.clear, nightGold().opacity(0.75),
                                                    accent.opacity(0.55), .clear],
                                           startPoint: .leading, endPoint: .trailing),
                            lineWidth: 1.1)
                    .frame(width: size * 1.42, height: size * 0.52)
                    .rotation3DEffect(.degrees(72), axis: (x: 1, y: 0, z: 0), perspective: 0.4)
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - 液面进度（静态一帧）

struct NightWave: View {
    var progress: Double
    var accent: Color
    var width: CGFloat
    var height: CGFloat = 22

    var body: some View {
        let p = max(0, min(1, progress))
        ZStack(alignment: .leading) {
            Canvas { ctx, sz in
                var c = ctx
                let mid = sz.height / 2
                func path(_ amp: CGFloat, _ phase: Double) -> Path {
                    var pa = Path()
                    pa.move(to: CGPoint(x: 0, y: mid))
                    var x: CGFloat = 0
                    while x <= sz.width {
                        let y = mid + sin(Double(x) / 40.0 + phase) * Double(amp)
                        pa.addLine(to: CGPoint(x: x, y: y))
                        x += 3
                    }
                    return pa
                }
                c.stroke(path(3.2, 0), with: .color(Color.white.opacity(0.14)), lineWidth: 1)
                let lit = CGRect(x: 0, y: 0, width: sz.width * p, height: sz.height)
                c.clip(to: Path(lit))
                c.stroke(path(3.2, 0),
                         with: .linearGradient(Gradient(colors: [accent, .white, nightGold()]),
                                               startPoint: .zero,
                                               endPoint: CGPoint(x: sz.width, y: 0)),
                         lineWidth: 1.8)
            }
            .frame(width: width, height: height)

            Circle()
                .fill(Color.white)
                .frame(width: 4, height: 4)
                .shadow(color: accent, radius: 5)
                .offset(x: max(0, width * p - 2))
        }
        .frame(width: width, height: height)
    }
}

// MARK: - 锁屏实时活动

struct NightLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: NowPlayingAttributes.self) { context in
            LockCard(state: context.state)
                .activityBackgroundTint(nightDeep())
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let accent = Color.accent(context.state.accent)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    NightPlanet(accent: accent, size: 38)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Link(destination: nightURL("toggle")) {
                        Image(systemName: context.state.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 15, weight: .light))
                            .foregroundStyle(.white)
                            .frame(width: 30, height: 30)
                    }
                }
                DynamicIslandExpandedRegion(.center) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(context.state.title)
                            .font(.system(size: 14, weight: .light))
                            .lineLimit(1)
                        Text(context.state.artist)
                            .font(.system(size: 9))
                            .foregroundStyle(.white.opacity(0.55))
                            .lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 5) {
                        NightWave(progress: context.state.progress, accent: accent, width: 280, height: 16)
                        HStack {
                            Text(mmss(context.state.elapsed)).font(.system(size: 9, design: .monospaced))
                            Spacer()
                            Text(mmss(context.state.total)).font(.system(size: 9, design: .monospaced))
                        }
                        .foregroundStyle(.white.opacity(0.5))
                    }
                    .padding(.horizontal, 8)
                }
            } compactLeading: {
                NightPlanet(accent: accent, size: 20, ring: false)
            } compactTrailing: {
                Image(systemName: context.state.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 11, weight: .light))
                    .foregroundStyle(accent)
            } minimal: {
                NightPlanet(accent: accent, size: 18, ring: false)
            }
            .keylineTint(accent)
        }
    }
}

/// 锁屏上的大玻璃卡
struct LockCard: View {
    var state: NowPlayingAttributes.ContentState

    private var accent: Color { Color.accent(state.accent) }

    var body: some View {
        ZStack {
            // 深空底
            LinearGradient(colors: [Color(red: 0.05, green: 0.08, blue: 0.14),
                                     Color(red: 0.015, green: 0.02, blue: 0.04)],
                            startPoint: .topLeading, endPoint: .bottomTrailing)

            // 右侧行星
            HStack {
                Spacer()
                NightPlanet(accent: accent, size: 150)
                    .opacity(0.9)
                    .offset(x: 34, y: -18)
            }

            // 左侧内容
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    Text("Now Playing")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white)
                    HStack(spacing: 2) {
                        ForEach(0..<4, id: \.self) { i in
                            Capsule()
                                .fill(nightBlue())
                                .frame(width: 2, height: 5 + 9 * bar(i))
                        }
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(nightBlue().opacity(0.18)))
                    Spacer()
                }

                Spacer(minLength: 14)

                Text(state.title.isEmpty ? "NIGHT" : state.title)
                    .font(.system(size: 30, weight: .ultraLight))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(state.artist.isEmpty ? "sound, given shape" : state.artist)
                    .font(.system(size: 11, weight: .light))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(1)
                    .padding(.top, 5)

                Spacer(minLength: 12)

                GeometryReader { g in
                    NightWave(progress: state.progress, accent: accent, width: g.size.width, height: 20)
                }
                .frame(height: 20)

                HStack {
                    Text(mmss(state.elapsed))
                    Spacer()
                    Text(mmss(state.total))
                }
                .font(.system(size: 9.5, design: .monospaced))
                .foregroundStyle(.white.opacity(0.5))
                .padding(.top, 1)

                HStack(spacing: 34) {
                    Link(destination: nightURL("prev")) {
                        Image(systemName: "backward.end")
                            .font(.system(size: 15, weight: .ultraLight))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    Link(destination: nightURL("toggle")) {
                        ZStack {
                            Circle()
                                .fill(.white.opacity(0.12))
                                .frame(width: 44, height: 44)
                                .overlay(Circle().strokeBorder(.white.opacity(0.25), lineWidth: 0.7))
                            Image(systemName: state.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 16, weight: .light))
                                .foregroundStyle(.white)
                        }
                    }
                    Link(destination: nightURL("next")) {
                        Image(systemName: "forward.end")
                            .font(.system(size: 15, weight: .ultraLight))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                }
                .padding(.top, 10)
            }
            .padding(18)
        }
        .frame(height: 230)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(LinearGradient(colors: [.white.opacity(0.28), .white.opacity(0.05)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing),
                              lineWidth: 0.8)
        )
    }

    private func bar(_ i: Int) -> Double {
        guard state.bars.indices.contains(i) else { return 0.3 }
        return max(0.15, min(1, state.bars[i]))
    }
}

// MARK: - 桌面小组件

struct NightEntry: TimelineEntry { let date: Date }

struct NightProvider: TimelineProvider {
    func placeholder(in context: Context) -> NightEntry { NightEntry(date: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (NightEntry) -> Void) {
        completion(NightEntry(date: Date()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<NightEntry>) -> Void) {
        completion(Timeline(entries: [NightEntry(date: Date())], policy: .after(Date().addingTimeInterval(1800))))
    }
}

struct NightNowWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NightNow", provider: NightProvider()) { entry in
            GeometryReader { g in
                let s = min(g.size.width, g.size.height)
                ZStack {
                    LinearGradient(colors: [Color(red: 0.06, green: 0.10, blue: 0.17), nightDeep()],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    // 背景星尘
                    ForEach(0..<18, id: \.self) { i in
                        Circle()
                            .fill(.white.opacity(0.10 + 0.12 * Double(i % 3) / 2))
                            .frame(width: 1.2, height: 1.2)
                            .offset(x: CGFloat(((i * 53) % 100) - 50) / 100 * g.size.width,
                                    y: CGFloat(((i * 37) % 100) - 50) / 100 * g.size.height)
                    }

                    VStack(spacing: 0) {
                        HStack {
                            Text("NIGHT")
                                .font(.system(size: 11, weight: .light))
                                .tracking(4)
                                .foregroundStyle(.white.opacity(0.75))
                            Spacer()
                        }
                        Spacer()
                        NightPlanet(accent: nightBlue(), size: s * 0.40)
                        Spacer()
                        NightWave(progress: 0.38, accent: nightBlue(), width: g.size.width - 36, height: 16)
                            .padding(.bottom, 8)
                        HStack {
                            Text("sound, given shape")
                                .font(.system(size: 9, weight: .ultraLight))
                                .tracking(1.4)
                                .foregroundStyle(.white.opacity(0.5))
                            Spacer()
                            Image(systemName: "play.fill")
                                .font(.system(size: 9, weight: .light))
                                .foregroundStyle(.white.opacity(0.7))
                        }
                    }
                    .padding(16)
                }
            }
            .containerBackground(for: .widget) { nightDeep() }
        }
        .configurationDisplayName("NIGHT")
        .description("一颗会呼吸的星球。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - 入口

@main
struct NightWidgets: WidgetBundle {
    var body: some Widget {
        NightNowWidget()
        NightLiveActivity()
    }
}
