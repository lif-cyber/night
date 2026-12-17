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
                SFNavRow(palette: palette, route: $route)

                Text("我的")
                    .font(SFType.serif(46))
                    .foregroundStyle(palette.inkC)
                    .padding(.horizontal, 22)
                    .padding(.top, 16)

                // 三个数字，用一条光带串起来
                VStack(spacing: 0) {
                    ZStack {
                        HStack(spacing: 0) {
                            stat("\(lib.favorites.count)", "收藏")
                            stat("\(lib.playlists.count)", "歌单")
                            stat("\(lib.recent.count)", "听过")
                        }
                        .padding(.vertical, 24)
                        .background(
                            Rectangle().fill(
                                LinearGradient(colors: [.clear, palette.accentC.opacity(0.16), palette.accent2C.opacity(0.12), .clear],
                                               startPoint: .leading, endPoint: .trailing))
                                .frame(height: 1)
                                .offset(y: 30)
                        )
                    }
                }
                .padding(.top, 10)

                // 主题
                VStack(alignment: .leading, spacing: 12) {
                    Text("光 的 颜 色").sfLabel(palette.ink2C, size: 9.5)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(SFThemes.all) { t in
                                Button {
                                    chrome.themeID = t.id
                                } label: {
                                    VStack(spacing: 8) {
                                        ZStack {
                                            Circle()
                                                .fill(LinearGradient(colors: [t.accentC, t.accent2C],
                                                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                                                .frame(width: 40, height: 40)
                                                .shadow(color: t.accentC.opacity(chrome.themeID == t.id ? 0.7 : 0), radius: 12)
                                            if chrome.themeID == t.id {
                                                Circle().strokeBorder(Color.white.opacity(0.85), lineWidth: 1)
                                                    .frame(width: 46, height: 46)
                                            }
                                        }
                                        .frame(width: 48, height: 48)
                                        Text(t.name)
                                            .font(SFType.serif(11.5))
                                            .foregroundStyle(chrome.themeID == t.id ? palette.inkC : palette.ink2C)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 34)

                // 音质
                settingBlock(title: "音质", caption: "取不到会自动降级") {
                    HStack(spacing: 8) {
                        ForEach(0..<qualities.count, id: \.self) { qi in
                            let q = qualities[qi]
                            let on = lib.prefs.quality == q.0
                            Button {
                                lib.prefs.quality = q.0
                                lib.flush()
                            } label: {
                                Text(q.1)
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
                }

                // 音源
                settingBlock(title: "音源", caption: "只影响搜索与取链，关了就不再问它") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 62), spacing: 8)],
                              alignment: .leading, spacing: 8) {
                        ForEach(0..<sourceNames.count, id: \.self) { si in
                            let s = sourceNames[si]
                            let on = lib.prefs.enabledSources.contains(s.0)
                            Button {
                                if on {
                                    lib.prefs.enabledSources.removeAll { $0 == s.0 }
                                } else {
                                    lib.prefs.enabledSources.append(s.0)
                                }
                                lib.flush()
                            } label: {
                                Text(s.1)
                                    .font(SFType.serif(12.5))
                                    .foregroundStyle(on ? palette.inkC : palette.ink2C.opacity(0.6))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(Capsule().fill(on ? palette.accentC.opacity(0.16) : palette.glassFill))
                                    .overlay(Capsule().strokeBorder(on ? palette.accentC.opacity(0.5) : palette.glassStroke,
                                                                    lineWidth: 0.5))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // 行
                VStack(spacing: 0) {
                    Button {
                        showOffline = true
                    } label: {
                        row("离线音乐", detail: cache.sortedEntries.isEmpty ? "还没有" : "\(cache.sortedEntries.count) 首")
                    }
                    .buttonStyle(.plain)
                    SFLine(palette: palette)
                    Button {
                        lib.prefs.showTranslation.toggle()
                        lib.flush()
                        engine.reloadLyricsTranslation()
                        SFHaptic.soft()
                    } label: {
                        row("歌词翻译", detail: lib.prefs.showTranslation ? "开" : "关")
                    }
                    .buttonStyle(.plain)
                    SFLine(palette: palette)
                    Button {
                        lib.prefs.dynamicBackground.toggle()
                        lib.flush()
                        SFHaptic.soft()
                    } label: {
                        row("动态背景", detail: lib.prefs.dynamicBackground ? "开" : "关")
                    }
                    .buttonStyle(.plain)
                    SFLine(palette: palette)
                    row("版本", detail: "NIGHT 1.0.0")
                }
                .padding(.horizontal, 22)
                .padding(.top, 30)
                .padding(.bottom, 130)
            }
        }
        .sheet(isPresented: $showOffline) {
            SFOfflineSheet(palette: palette)
        }
    }

    private func stat(_ n: String, _ label: String) -> some View {
        VStack(spacing: 6) {
            Text(n)
                .font(SFType.serif(30))
                .foregroundStyle(palette.inkC)
            Text(label).sfLabel(palette.ink2C, size: 9)
        }
        .frame(maxWidth: .infinity)
    }

    private func settingBlock<C: View>(title: String, caption: String,
                                       @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).sfLabel(palette.ink2C, size: 9.5)
            content()
            Text(caption)
                .font(SFType.sans(9.5))
                .foregroundStyle(palette.ink2C.opacity(0.6))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 22)
        .padding(.top, 30)
    }

    private func row(_ title: String, detail: String) -> some View {
        HStack {
            Text(title)
                .font(SFType.serif(15))
                .foregroundStyle(palette.inkC)
            Spacer()
            Text(detail)
                .font(SFType.sans(11))
                .foregroundStyle(palette.ink2C)
        }
        .padding(.vertical, 15)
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
