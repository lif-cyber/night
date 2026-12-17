import SwiftUI

struct SFMeView: View {
    var palette: SFPalette
    @Binding var route: SFRoute
    @ObservedObject var store: SFStore

    @ObservedObject private var lib = Library.shared
    @ObservedObject private var chrome = SFChrome.shared
    @ObservedObject private var engine = MusicEngine.shared
    @ObservedObject private var cache = AudioCache.shared
    @State private var showOffline = false

    private let qualities: [(String, String)] = [("128", "标准"), ("320", "高品"), ("flac", "无损")]
    private let sourceNames: [(String, String)] = [
        (SourceID.kuwo, "酷我"), (SourceID.netease, "网易"), (SourceID.qq, "QQ"),
        (SourceID.kugou, "酷狗"), (SourceID.migu, "咪咕"), (SourceID.apple, "Apple")
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                Color.clear.frame(height: 26)

                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("我的")
                            .font(SFType.serif(54))
                            .tracking(7.0)
                            .foregroundStyle(palette.inkC)
                        Text("音 乐 ， 是 另 一 种 自 己")
                            .font(SFType.sans(11, .ultraLight))
                            .tracking(3.6)
                            .foregroundStyle(palette.ink2C.opacity(0.75))
                    }
                    Spacer()
                    Button { } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 15, weight: .ultraLight))
                            .foregroundStyle(palette.ink2C)
                            .frame(width: 38, height: 38)
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.6))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 10)
                }
                .padding(.horizontal, 26)

                // 一条光带，串起三个数字
                VStack(spacing: 0) {
                    ZStack(alignment: .top) {
                        LinearGradient(colors: [.clear, Color.white.opacity(0.55), palette.accentC.opacity(0.5), .clear],
                                       startPoint: .leading, endPoint: .trailing)
                            .frame(height: 1)
                            .shadow(color: palette.accentC.opacity(0.7), radius: 6)
                        HStack(spacing: 0) {
                            SFStatBeam(value: "\(lib.favorites.count)", label: "收藏", palette: palette)
                            SFStatBeam(value: "\(lib.playlists.count)", label: "歌单", palette: palette)
                            SFStatBeam(value: "\(lib.recent.count)", label: "历史", palette: palette)
                        }
                        .padding(.top, 0)
                    }
                }
                .padding(.horizontal, 26)
                .padding(.top, 40)

                // 条目：只有字和一颗点
                VStack(spacing: 0) {
                    navRow("最近播放", detail: "\(lib.recent.count)") { }
                    navRow("创建的歌单", detail: "\(lib.playlists.count)") { }
                    navRow("我的收藏", detail: "\(lib.favorites.count)") {
                        withAnimation(.easeInOut(duration: 0.25)) { route = .playlist("sys.fav") }
                    }
                    navRow("离线音乐", detail: cache.sortedEntries.isEmpty ? "还没有" : "\(cache.sortedEntries.count) 首") {
                        showOffline = true
                    }
                    navRow("本地音乐", detail: "\(lib.localSongs.count)") { }
                }
                .padding(.horizontal, 26)
                .padding(.top, 26)

                // 主题
                VStack(alignment: .leading, spacing: 14) {
                    Text("光 的 颜 色")
                        .font(SFType.sans(9.5, .ultraLight))
                        .tracking(3.4)
                        .foregroundStyle(palette.ink2C.opacity(0.7))
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 16) {
                            ForEach(SFThemes.all) { t in
                                Button {
                                    chrome.themeID = t.id
                                } label: {
                                    VStack(spacing: 9) {
                                        SFGlassOrb(a: t.accentC, b: t.accent2C, size: 46, rings: false,
                                                   inner: chrome.themeID == t.id ? 1.3 : 0.85)
                                            .frame(width: 54, height: 54)
                                        Text(t.name)
                                            .font(SFType.sans(10, .ultraLight))
                                            .tracking(2.0)
                                            .foregroundStyle(chrome.themeID == t.id ? palette.inkC : palette.ink2C.opacity(0.65))
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
                .padding(.horizontal, 26)
                .padding(.top, 34)

                // 音质
                VStack(alignment: .leading, spacing: 14) {
                    Text("音 质")
                        .font(SFType.sans(9.5, .ultraLight))
                        .tracking(3.4)
                        .foregroundStyle(palette.ink2C.opacity(0.7))
                    HStack(spacing: 10) {
                        ForEach(0..<qualities.count, id: \.self) { qi in
                            let q = qualities[qi]
                            let on = lib.prefs.quality == q.0
                            Button {
                                lib.prefs.quality = q.0
                                lib.flush()
                            } label: {
                                Text(q.1)
                                    .font(SFType.serif(12.5))
                                    .tracking(1.6)
                                    .foregroundStyle(on ? palette.inkC : palette.ink2C.opacity(0.6))
                                    .padding(.horizontal, 17)
                                    .padding(.vertical, 9)
                                    .background(Capsule().fill(on ? palette.accentC.opacity(0.12) : palette.glassFill))
                                    .overlay(Capsule().strokeBorder(on ? palette.accentC.opacity(0.55) : palette.glassStroke,
                                                                    lineWidth: 0.5))
                                    .shadow(color: on ? palette.accentC.opacity(0.28) : .clear, radius: 10)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 26)
                .padding(.top, 30)

                // 音源
                VStack(alignment: .leading, spacing: 14) {
                    Text("音 源")
                        .font(SFType.sans(9.5, .ultraLight))
                        .tracking(3.4)
                        .foregroundStyle(palette.ink2C.opacity(0.7))
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 10)],
                              alignment: .leading, spacing: 10) {
                        ForEach(0..<sourceNames.count, id: \.self) { si in
                            let s = sourceNames[si]
                            let on = lib.prefs.enabledSources.contains(s.0)
                            Button {
                                if on { lib.prefs.enabledSources.removeAll { $0 == s.0 } }
                                else { lib.prefs.enabledSources.append(s.0) }
                                lib.flush()
                            } label: {
                                Text(s.1)
                                    .font(SFType.serif(12.5))
                                    .tracking(1.4)
                                    .lineLimit(1)
                                    .foregroundStyle(on ? palette.accentC : palette.ink2C.opacity(0.5))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .background(Capsule().fill(on ? palette.accentC.opacity(0.10) : palette.glassFill))
                                    .overlay(Capsule().strokeBorder(on ? palette.accentC.opacity(0.5) : palette.glassStroke,
                                                                    lineWidth: 0.5))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 26)
                .padding(.top, 30)

                // 开关
                VStack(spacing: 0) {
                    navRow("歌词翻译", detail: lib.prefs.showTranslation ? "开" : "关") {
                        lib.prefs.showTranslation.toggle()
                        lib.flush()
                        engine.reloadLyricsTranslation()
                        SFHaptic.soft()
                    }
                    navRow("动态背景", detail: lib.prefs.dynamicBackground ? "开" : "关") {
                        lib.prefs.dynamicBackground.toggle()
                        lib.flush()
                        SFHaptic.soft()
                    }
                    navRow("版本", detail: "NIGHT 1.5.1") { }
                }
                .padding(.horizontal, 26)
                .padding(.top, 26)

                Text("更 沉 浸 的 自 己\n在 音 乐 里")
                    .font(SFType.sans(11, .ultraLight))
                    .tracking(3.0)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(palette.ink2C.opacity(0.5))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 44)
                    .padding(.bottom, 160)
            }
        }
        .sheet(isPresented: $showOffline) {
            SFOfflineSheet(palette: palette)
        }
    }

    private func navRow(_ title: String, detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .font(SFType.serif(16))
                    .tracking(2.0)
                    .foregroundStyle(palette.inkC.opacity(0.92))
                Spacer()
                Text(detail)
                    .font(SFType.sans(10, .ultraLight))
                    .tracking(1.4)
                    .foregroundStyle(palette.ink2C.opacity(0.7))
                Circle()
                    .fill(palette.ink2C.opacity(0.55))
                    .frame(width: 2.5, height: 2.5)
                    .padding(.leading, 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .ultraLight))
                    .foregroundStyle(palette.ink2C.opacity(0.6))
            }
            .padding(.vertical, 17)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 离线音乐

struct SFOfflineSheet: View {
    var palette: SFPalette
    @ObservedObject private var cache = AudioCache.shared
    @ObservedObject private var engine = MusicEngine.shared
    @Environment(\.dismiss) private var dismiss

    private var songs: [Song] { cache.sortedEntries.map { $0.song } }

    var body: some View {
        ZStack {
            SFBackdrop(palette: palette, energy: 0.2)
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("离线音乐").font(SFType.serif(26)).foregroundStyle(palette.inkC)
                    Spacer()
                    Button("关闭") { dismiss() }
                        .font(SFType.sans(12))
                        .foregroundStyle(palette.ink2C)
                }
                .padding(.horizontal, 22)
                .padding(.top, 24)

                Text("\(cache.sortedEntries.count) 首 · \(byteText)")
                    .sfLabel(palette.ink2C, size: 9.5)
                    .padding(.horizontal, 22)
                    .padding(.top, 6)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        ForEach(0..<songs.count, id: \.self) { i in
                            let song = songs[i]
                            HStack(spacing: 12) {
                                Button {
                                    engine.play(songs, startAt: i)
                                    dismiss()
                                } label: {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(song.name).font(SFType.serif(14.5))
                                            .foregroundStyle(palette.inkC).lineLimit(1)
                                        Text(song.artist).font(SFType.sans(10.5))
                                            .foregroundStyle(palette.ink2C).lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                Button {
                                    cache.remove(song)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 11, weight: .light))
                                        .foregroundStyle(palette.ink2C)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 13)
                            SFLine(palette: palette)
                        }
                        if songs.isEmpty {
                            Text("还没有离线的歌")
                                .font(SFType.serif(14))
                                .foregroundStyle(palette.ink2C)
                                .padding(.top, 30)
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.bottom, 40)
                }
            }
        }
    }

    private var byteText: String {
        let total = cache.sortedEntries.reduce(Int64(0)) { $0 + $1.bytes }
        return ByteCountFormatter.string(fromByteCount: total, countStyle: .file)
    }
}
