import SwiftUI

/// 播放设置：睡眠定时 + 倍速。玻璃浮层，不占页面。
struct SFPlaybackSheet: View {
    var palette: SFPalette
    @ObservedObject private var engine = MusicEngine.shared
    @Environment(\.dismiss) private var dismiss
    @State private var sleepIndex = 0

    private let sleeps: [(String, Int?)] = [("关", nil), ("15 分", 15), ("30 分", 30), ("45 分", 45), ("60 分", 60), ("播完这首", 0)]
    private let rates: [Double] = [0.75, 1.0, 1.25, 1.5, 2.0]

    var body: some View {
        ZStack {
            SFBackdrop(palette: palette, energy: 0.25)
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("播放").font(SFType.serif(26)).foregroundStyle(palette.inkC)
                    Spacer()
                    Button("关闭") { dismiss() }
                        .font(SFType.sans(12))
                        .foregroundStyle(palette.ink2C)
                }
                .padding(.horizontal, 22)
                .padding(.top, 24)

                // 睡眠定时
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        Text("睡 眠 定 时").sfLabel(palette.ink2C, size: 9.5)
                        if engine.sleepDeadline != nil {
                            TimelineView(.periodic(from: .now, by: 1)) { _ in
                                Text(countdown)
                                    .font(SFType.mono(9.5))
                                    .foregroundStyle(palette.accentC)
                            }
                        }
                    }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 68), spacing: 8)],
                              alignment: .leading, spacing: 8) {
                        ForEach(0..<sleeps.count, id: \.self) { i in
                            let item = sleeps[i]
                            chip(item.0, on: sleepIndex == i) {
                                sleepIndex = i
                                engine.setSleep(after: item.1)
                                SFHaptic.soft()
                            }
                        }
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 24)

                // 倍速
                VStack(alignment: .leading, spacing: 12) {
                    Text("播 放 速 度").sfLabel(palette.ink2C, size: 9.5)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 58), spacing: 8)],
                              alignment: .leading, spacing: 8) {
                        ForEach(0..<rates.count, id: \.self) { i in
                            let r = rates[i]
                            chip(rateText(r), on: abs(engine.rate - r) < 0.01) {
                                engine.rate = r
                                SFHaptic.soft()
                            }
                        }
                    }
                    Text("改变速度会保持音高，语音、播客也能用。")
                        .font(SFType.sans(9.5))
                        .foregroundStyle(palette.ink2C.opacity(0.6))
                }
                .padding(.horizontal, 22)
                .padding(.top, 26)

                Spacer(minLength: 20)
            }
        }
    }

    private var countdown: String {
        guard let s = engine.sleepRemaining else { return "—" }
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    private func rateText(_ r: Double) -> String {
        let t = r == r.rounded() ? String(format: "%.1f", r) : String(format: "%.2f", r)
        return t + "x"
    }

    private func chip(_ title: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(SFType.serif(12.5))
                .foregroundStyle(on ? palette.bgTop : palette.ink2C)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Capsule().fill(on ? palette.accentC : palette.glassFill))
                .overlay(Capsule().strokeBorder(palette.glassStroke, lineWidth: 0.5))
        }
        .buttonStyle(.plain)
    }
}
