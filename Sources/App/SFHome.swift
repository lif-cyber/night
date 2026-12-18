import SwiftUI

// MARK: - 今日
//
// 参考图第一屏：最上是日期，中间一句问候，再往下是一颗玻璃球。
// 没有任何列表、没有卡片，所有字都居中，只有底部胶囊常驻。

struct SFHomeView: View {
    var palette: SFPalette
    @Binding var route: SFRoute
    @ObservedObject var store: SFStore

    @ObservedObject private var lib = Library.shared
    @ObservedObject private var engine = MusicEngine.shared

    private var liveAccent: Color {
        // 封面取色常常发灰发脏，只借 25%，主色仍走当前光主题
        if let v = UInt32(engine.accentHex, radix: 16) {
            return SFColor.blend(palette.accentC, Color(hex: v), t: 0.25)
        }
        return palette.accentC
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 0..<5: return "夜深了"
        case 5..<9: return "早上好"
        case 9..<12: return "上午好"
        case 12..<14: return "中午好"
        case 14..<18: return "下午好"
        case 18..<21: return "傍晚好"
        default: return "晚上好"
        }
    }

    private var dateCN: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy年M月d日 EEEE"
        return f.string(from: Date())
    }

    private var subtitle: String {
        if let s = engine.current { return s.artist.isEmpty ? s.name : s.artist }
        let h = Calendar.current.component(.hour, from: Date())
        return h >= 18 || h < 5 ? "让音乐，融入你的夜晚" : "让音乐，跟得上今天"
    }

    /// 今日声场的种子词：按时段取，白天不推深夜的歌
    private var todaySeed: String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 0..<5: return "深夜 安静 华语"
        case 5..<9: return "清晨 民谣"
        case 9..<12: return "上午 轻音乐"
        case 12..<14: return "午后 慵懒"
        case 14..<18: return "下午 独立"
        case 18..<21: return "傍晚 城市"
        default: return "夜里 安静 华语"
        }
    }

    /// 三个情绪入口：颜色、名字、种子词
    private let moods: [(String, String, String, UInt32, UInt32)] = [
        ("深夜", "NIGHT", "深夜 华语", 0x9FE8C8, 0x4B8FA8),
        ("雨天", "RAIN", "雨天 民谣", 0xFF8FA0, 0xD05A6E),
        ("通勤", "DRIVE", "通勤 流行", 0xB79CFF, 0x6B5BD6)
    ]

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: 26)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    Text(dateCN)
                        .font(SFType.sans(11, .ultraLight))
                        .tracking(3.0)
                        .foregroundStyle(palette.ink2C.opacity(0.8))
                        .padding(.top, 4)

                    Text(greeting)
                        .font(SFType.serif(54))
                        .tracking(7.0)
                        .foregroundStyle(palette.inkC)
                        .padding(.top, 14)

                    // 声场球
                    ZStack {
                        SFGlassOrb(a: liveAccent, b: palette.accent2C, size: 252)
                            .scaleEffect(engine.isPlaying ? 1.0 : 0.985)
                            .animation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true),
                                       value: engine.isPlaying)
                        if engine.isLoading {
                            ProgressView().tint(palette.accentC).scaleEffect(0.7)
                        }
                    }
                    .frame(height: 320)
                    .padding(.top, 26)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if engine.current != nil {
                            withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                                SFChrome.shared.playerOpen = true
                            }
                        } else {
                            store.run(todaySeed)
                        }
                    }

                    Text("今 日 声 场")
                        .font(SFType.serif(17))
                        .tracking(5.0)
                        .foregroundStyle(palette.inkC.opacity(0.92))

                    Text(subtitle)
                        .font(SFType.sans(11.5, .ultraLight))
                        .tracking(2.2)
                        .foregroundStyle(palette.ink2C.opacity(0.8))
                        .padding(.top, 9)
                        .lineLimit(1)
                        .padding(.horizontal, 30)

                    // 三个情绪入口
                    HStack(spacing: 18) {
                        ForEach(0..<moods.count, id: \.self) { i in
                            let m = moods[i]
                            Button {
                                store.run(m.2)
                                withAnimation { route = .search }
                            } label: {
                                VStack(spacing: 10) {
                                    SFGlassOrb(a: Color(hex: m.3), b: Color(hex: m.4),
                                               size: 72, rings: false, inner: 1.35)
                                        .frame(width: 86, height: 86)
                                    Text(m.0)
                                        .font(SFType.serif(11.5))
                                        .tracking(4.0)
                                        .foregroundStyle(palette.inkC.opacity(0.62))
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 34)
                    .padding(.bottom, 160)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

/// 一行歌：序号 / 歌名 / 艺人 / 右侧光谱（或时长）
struct SFSongLine: View {
    var song: Song
    var palette: SFPalette
    var index: Int? = nil
    var showIndex: Bool = true
    var active: Bool = false
    /// 搜索结果行用可拖的光谱条，普通列表给时长
    var scrub: ((Double) -> Void)? = nil
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                if showIndex, let i = index {
                    Text(String(format: "%02d", i + 1))
                        .font(SFType.mono(11))
                        .foregroundStyle(active ? palette.accentC : palette.ink2C.opacity(0.55))
                        .frame(width: 24, alignment: .leading)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(song.name)
                        .font(SFType.serif(16))
                        .tracking(0.8)
                        .foregroundStyle(active ? palette.accentC : palette.inkC)
                        .lineLimit(1)
                    Text(song.artist.isEmpty ? "未知" : song.artist)
                        .font(SFType.sans(10.5, .ultraLight))
                        .tracking(0.8)
                        .foregroundStyle(palette.ink2C.opacity(0.85))
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                if let scrub {
                    SFRainbowSpectrum(song: song, palette: palette, onSeek: scrub)
                } else {
                    Text(SFTime.mmss(song.duration))
                        .font(SFType.mono(10.5))
                        .foregroundStyle(palette.ink2C.opacity(0.65))
                }
            }
            .padding(.vertical, 15)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
