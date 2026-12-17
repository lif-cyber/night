import SwiftUI
import WidgetKit
import ActivityKit

// MARK: - 小组件与实时活动
//
// 这一层只做「同一颗球在系统里的三个分身」：
// 锁屏卡片、灵动岛、桌面小组件。它们不播动画，只画一帧最像的静态。

private func nightDeep() -> Color { Color(red: 0.02, green: 0.025, blue: 0.045) }

/// 一颗静态的声场球（小组件里不能跑 TimelineView，画一帧就够）
struct NightOrb: View {
    var accent: Color
    var size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [accent.opacity(0.55), accent.opacity(0.12), .clear],
                                     center: UnitPoint(x: 0.42, y: 0.36),
                                     startRadius: 0, endRadius: size * 0.55))
            // 球面粒子
            ForEach(0..<26, id: \.self) { i in
                let a = Double(i) * 2.399963
                let rr = (0.18 + 0.30 * ((Double(i) * 0.618).truncatingRemainder(dividingBy: 1))) * size
                Circle()
                    .fill(Color.white.opacity(0.18 + 0.35 * ((Double(i) * 0.37).truncatingRemainder(dividingBy: 1))))
                    .frame(width: 1.4, height: 1.4)
                    .offset(x: cos(a) * rr, y: sin(a) * rr * 0.92)
            }
            Circle()
                .strokeBorder(
                    LinearGradient(colors: [Color.white.opacity(0.45), Color.white.opacity(0.04), accent.opacity(0.35)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 0.8)
            Circle()
                .fill(Color.white.opacity(0.85))
                .frame(width: size * 0.10, height: size * 0.10)
                .blur(radius: 1.2)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - 锁屏 / 灵动岛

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
                    NightOrb(accent: accent, size: 34)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    HStack(spacing: 3) {
                        ForEach(0..<4, id: \.self) { i in
                            Capsule()
                                .fill(accent.opacity(0.85))
                                .frame(width: 2.5, height: max(4, 18 * bars(context.state.bars, i)))
                        }
                    }
                    .frame(height: 20, alignment: .bottom)
                    .padding(.trailing, 6)
                }
                DynamicIslandExpandedRegion(.center) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(context.state.title)
                            .font(.system(size: 13, weight: .regular, design: .serif))
                            .lineLimit(1)
                        Text(context.state.artist)
                            .font(.system(size: 9))
                            .foregroundStyle(.white.opacity(0.55))
                            .lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 4) {
                        if !context.state.lyric.isEmpty {
                            Text(context.state.lyric)
                                .font(.system(size: 11, design: .serif))
                                .foregroundStyle(.white.opacity(0.8))
                                .lineLimit(1)
                        }
                        ProgressLine(progress: context.state.progress, accent: accent)
                    }
                    .padding(.horizontal, 6)
                }
            } compactLeading: {
                NightOrb(accent: accent, size: 20)
            } compactTrailing: {
                HStack(spacing: 2) {
                    ForEach(0..<3, id: \.self) { i in
                        Capsule()
                            .fill(accent)
                            .frame(width: 2, height: max(3, 12 * bars(context.state.bars, i)))
                    }
                }
                .frame(height: 14, alignment: .bottom)
            } minimal: {
                NightOrb(accent: accent, size: 18)
            }
            .keylineTint(accent)
        }
    }

    private func bars(_ list: [Double], _ i: Int) -> Double {
        guard list.indices.contains(i) else { return 0.2 }
        return max(0.1, min(1, list[i]))
    }
}

struct LockCard: View {
    var state: NowPlayingAttributes.ContentState

    private var accent: Color { Color.accent(state.accent) }

    var body: some View {
        HStack(spacing: 14) {
            NightOrb(accent: accent, size: 54)
            VStack(alignment: .leading, spacing: 4) {
                Text(state.title)
                    .font(.system(size: 15, weight: .regular, design: .serif))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(state.lyric.isEmpty ? state.artist : state.lyric)
                    .font(.system(size: 11, design: .serif))
                    .foregroundStyle(.white.opacity(0.62))
                    .lineLimit(1)
                ProgressLine(progress: state.progress, accent: accent)
                    .padding(.top, 2)
            }
            Spacer(minLength: 0)
            HStack(spacing: 3) {
                ForEach(0..<4, id: \.self) { i in
                    Capsule()
                        .fill(accent.opacity(0.9))
                        .frame(width: 2.5,
                               height: max(4, 20 * (state.bars.indices.contains(i) ? state.bars[i] : 0.2)))
                }
            }
            .frame(height: 22, alignment: .bottom)
        }
        .padding(14)
    }
}

struct ProgressLine: View {
    var progress: Double
    var accent: Color

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.14)).frame(height: 1.5)
                Capsule()
                    .fill(LinearGradient(colors: [accent, accent.opacity(0.5)],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(0, min(1, progress)) * g.size.width, height: 1.5)
            }
            .frame(maxHeight: .infinity, alignment: .center)
        }
        .frame(height: 6)
    }
}

// MARK: - 桌面小组件

struct NightEntry: TimelineEntry {
    let date: Date
}

struct NightProvider: TimelineProvider {
    func placeholder(in context: Context) -> NightEntry { NightEntry(date: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (NightEntry) -> Void) {
        completion(NightEntry(date: Date()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<NightEntry>) -> Void) {
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
        completion(Timeline(entries: [NightEntry(date: Date())], policy: .after(next)))
    }
}

struct NightNowWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NightNow", provider: NightProvider()) { entry in
            GeometryReader { g in
                let s = min(g.size.width, g.size.height)
                ZStack {
                    LinearGradient(colors: [nightDeep(), Color(red: 0.04, green: 0.08, blue: 0.12)],
                                   startPoint: .top, endPoint: .bottom)
                    NightOrb(accent: Color(red: 0.5, green: 0.89, blue: 0.91), size: s * 0.62)
                    VStack {
                        Spacer()
                        HStack {
                            Text("N I G H T")
                                .font(.system(size: 9, weight: .medium))
                                .tracking(2.4)
                                .foregroundStyle(.white.opacity(0.5))
                            Spacer()
                            Text(entry.date, format: .dateTime.hour().minute())
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.35))
                        }
                    }
                    .padding(12)
                }
            }
            .containerBackground(for: .widget) { nightDeep() }
        }
        .configurationDisplayName("NIGHT")
        .description("一颗会呼吸的声场球。")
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
