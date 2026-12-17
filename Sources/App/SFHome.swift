import SwiftUI

struct SFHomeView: View {
    var palette: SFPalette
    @Binding var route: SFRoute
    @ObservedObject var store: SFStore

    @ObservedObject private var lib = Library.shared
    @ObservedObject private var engine = MusicEngine.shared

    private var liveAccent: Color {
        if let v = UInt32(engine.accentHex, radix: 16) { return Color(hex: v) }
        return palette.accentC
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 0..<5: return "夜深了，还醒着"
        case 5..<9: return "天刚亮"
        case 9..<12: return "上午好"
        case 12..<14: return "正午"
        case 14..<18: return "下午的光在斜"
        case 18..<21: return "傍晚了"
        default: return "夜里安静"
        }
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

    private var dateLine: String {
        let now = Date()
        let cal = Calendar.current
        let m = cal.component(.month, from: now)
        let d = cal.component(.day, from: now)
        let months = ["JAN","FEB","MAR","APR","MAY","JUN","JUL","AUG","SEP","OCT","NOV","DEC"]
        return "\(months[max(0, min(11, m - 1))]) \(d)"
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                Color.clear.frame(height: 26)

                VStack(alignment: .leading, spacing: 8) {
                    Text(greeting)
                        .font(SFType.serif(32))
                        .tracking(2.2)
                        .foregroundStyle(palette.inkC)
                    Text(dateLine)
                        .font(SFType.mono(9))
                        .tracking(3.4)
                        .foregroundStyle(palette.ink2C.opacity(0.7))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 22)
                .padding(.top, 18)

                // 今日声场：球在上，字在下，不压在一起
                VStack(spacing: 0) {
                    ZStack {
                        SFParticleSphere(accent: liveAccent, accent2: palette.accent2C,
                                         playing: engine.isPlaying, level: 0.55)
                            .frame(height: 316)
                        Text("今 日 声 场")
                            .font(SFType.mono(8.5))
                            .tracking(3.0)
                            .foregroundStyle(palette.ink2C.opacity(0.55))
                            .offset(y: -128)
                    }
                    .frame(height: 330)

                    VStack(spacing: 9) {
                        Text(engine.current?.name ?? "等你放进第一首歌")
                            .font(SFType.serif(24))
                            .tracking(1.6)
                            .foregroundStyle(palette.inkC)
                            .lineLimit(1)
                            .padding(.horizontal, 36)
                        if let s = engine.current {
                            Text(s.artist)
                                .font(SFType.sans(10.5, .ultraLight))
                                .tracking(2.4)
                                .foregroundStyle(palette.ink2C)
                                .lineLimit(1)
                        } else {
                            Text("搜一首歌，或者从曲库里拨一张唱片")
                                .font(SFType.sans(10.5, .ultraLight))
                                .tracking(1.4)
                                .foregroundStyle(palette.ink2C.opacity(0.65))
                        }
                    }
                    .padding(.bottom, 10)
                }
                .frame(height: 400)
                .contentShape(Rectangle())
                .onTapGesture {
                    if engine.current != nil {
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                            SFChrome.shared.playerOpen = true
                        }
                    } else {
                        // 今日声场：点进去直接开播（搜完第一批就自动放）
                        store.run(todaySeed)
                        withAnimation { route = .search }
                    }
                }

                // 三个情绪入口
                HStack(spacing: 16) {
                    SFMoodOrb(title: "深夜", sub: "NIGHT", a: palette.accent2C, b: palette.accentC,
                              palette: palette) {
                        store.run("深夜 华语")
                        withAnimation { route = .search }
                    }
                    SFMoodOrb(title: "雨天", sub: "RAIN", a: palette.accentC, b: palette.accent2C,
                              palette: palette) {
                        store.run("雨天 民谣")
                        withAnimation { route = .search }
                    }
                    SFMoodOrb(title: "通勤", sub: "DRIVE", a: palette.ink2C, b: palette.accentC,
                              palette: palette) {
                        store.run("通勤 流行")
                        withAnimation { route = .search }
                    }
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 26)

                // 最近
                if !lib.recent.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack {
                            Text("最近听过").sfLabel(palette.ink2C, size: 9.5)
                            Spacer()
                            Text("\(lib.recent.count)")
                                .font(SFType.serif(12))
                                .foregroundStyle(palette.ink2C)
                        }
                        .padding(.bottom, 10)

                        ForEach(0..<min(6, lib.recent.count), id: \.self) { i in
                            let song = lib.recent[i]
                            SFSongLine(song: song, palette: palette, index: i,
                                       active: engine.current?.dedupeKey == song.dedupeKey) {
                                engine.play(lib.recent, startAt: i)
                                withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                                    SFChrome.shared.playerOpen = true
                                }
                            }
                            SFLine(palette: palette)
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.bottom, 150)
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("还没有听过什么").font(SFType.serif(16)).foregroundStyle(palette.inkC)
                        Text("搜一首歌，或者从曲库里拨一张唱片。")
                            .font(SFType.sans(12))
                            .foregroundStyle(palette.ink2C)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 22)
                    .padding(.bottom, 150)
                }
            }
        }
    }
}

/// 一行歌：序号 / 频谱指纹 / 细宋体歌名 / 时长
struct SFSongLine: View {
    var song: Song
    var palette: SFPalette
    var index: Int? = nil
    var showIndex: Bool = true
    var active: Bool = false
    /// 搜索结果行用可拖的光谱条，普通列表用静态指纹
    var scrub: ((Double) -> Void)? = nil
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                if showIndex, let i = index {
                    Text(String(format: "%02d", i + 1))
                        .font(SFType.mono(9.5))
                        .foregroundStyle(palette.ink2C.opacity(0.6))
                        .frame(width: 20, alignment: .leading)
                }
                if active {
                    Circle()
                        .fill(palette.accentC)
                        .frame(width: 3.5, height: 3.5)
                        .shadow(color: palette.accentC, radius: 6)
                }
                if let scrub {
                    SFSpectralBar(song: song, palette: palette, onSeek: scrub)
                } else {
                    SFFingerprint(seed: song.name, color: palette.accentC)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(song.name)
                        .font(SFType.serif(14.5))
                        .foregroundStyle(active ? palette.accentC : palette.inkC)
                        .lineLimit(1)
                    Text(song.artist.isEmpty ? "未知" : song.artist)
                        .font(SFType.sans(10.5))
                        .foregroundStyle(palette.ink2C)
                        .lineLimit(1)
                }
                Spacer(minLength: 6)
                Text(SFTime.mmss(song.duration))
                    .font(SFType.mono(9.5))
                    .foregroundStyle(palette.ink2C.opacity(0.7))
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
