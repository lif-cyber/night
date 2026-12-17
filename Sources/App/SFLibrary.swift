import SwiftUI

struct SFAlbum: Identifiable, Equatable {
    let id: String
    let title: String
    let sub: String
    let songs: [Song]
    let a: Color
    let b: Color

    static func == (l: SFAlbum, r: SFAlbum) -> Bool { l.id == r.id }
}

enum SFAlbums {
    @MainActor
    static func list() -> [SFAlbum] {
        let lib = Library.shared
        var out: [SFAlbum] = []
        out.append(SFAlbum(id: "sys.fav", title: "收藏", sub: "FAVORITES",
                           songs: lib.favorites, a: Color(hex: 0xFF6B8A), b: Color(hex: 0x8A2BE2)))
        out.append(SFAlbum(id: "sys.recent", title: "最近", sub: "RECENT",
                           songs: lib.recent, a: Color(hex: 0x7FE3E8), b: Color(hex: 0x2A6BE2)))
        if !lib.localSongs.isEmpty {
            out.append(SFAlbum(id: "sys.local", title: "本机", sub: "LOCAL",
                               songs: lib.localSongs, a: Color(hex: 0xFFC98A), b: Color(hex: 0xE2632A)))
        }
        let palette: [(UInt32, UInt32)] = [
            (0xB79CFF, 0x3B2A8A), (0x7FE3E8, 0x1F5C6B), (0xFF9E7A, 0x7A2A2A),
            (0x9FF0E4, 0x226B5E), (0xFFD36B, 0x6B4A18), (0xC8A6FF, 0x4A2A6B)
        ]
        for (i, pl) in lib.playlists.enumerated() {
            let c = palette[i % palette.count]
            out.append(SFAlbum(id: pl.id, title: pl.name, sub: "PLAYLIST",
                               songs: pl.songs, a: Color(hex: c.0), b: Color(hex: c.1)))
        }
        return out
    }
}

struct SFLibraryView: View {
    var palette: SFPalette
    @Binding var route: SFRoute
    @ObservedObject var store: SFStore
    @ObservedObject private var lib = Library.shared

    @State private var angle: Double = -0.55

    private var albums: [SFAlbum] { SFAlbums.list() }

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: 26)

            HStack {
                Text("曲库")
                    .font(SFType.serif(44))
                    .tracking(3.5)
                    .foregroundStyle(palette.inkC)
                Spacer()
                Text("\(albums.count) 张")
                    .font(SFType.mono(9.5))
                    .tracking(2.4)
                    .foregroundStyle(palette.ink2C.opacity(0.7))
            }
            .padding(.horizontal, 22)
            .padding(.top, 14)

            SFOrbit(items: albums.map { SFOrbitItem(id: $0.id, title: $0.title, sub: $0.sub, a: $0.a, b: $0.b) },
                    angle: $angle, palette: palette) { idx in
                guard albums.indices.contains(idx) else { return }
                withAnimation(.easeInOut(duration: 0.28)) { route = .playlist(albums[idx].id) }
            }
            .frame(maxHeight: .infinity)

            Text("拨 动 唱 片 · 轻 点 进 入")
                .font(SFType.sans(9, .ultraLight))
                .tracking(3.4)
                .foregroundStyle(palette.ink2C.opacity(0.5))
                .padding(.bottom, 118)
        }
    }
}

// MARK: - 歌单详情

struct SFPlaylistView: View {
    var palette: SFPalette
    @Binding var route: SFRoute
    var playlistID: String

    @ObservedObject private var engine = MusicEngine.shared
    @State private var album: SFAlbum?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Button {
                        withAnimation(.easeInOut(duration: 0.25)) { route = .library }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .light))
                            .foregroundStyle(palette.ink2C)
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }
                .padding(.horizontal, 22)
                .padding(.top, 18)

                if let album {
                    // 无边界发光雾封面
                    ZStack {
                        Circle()
                            .fill(RadialGradient(colors: [album.a.opacity(0.55), album.b.opacity(0.22), .clear],
                                                 center: .center, startRadius: 0, endRadius: 150))
                            .frame(width: 300, height: 300)
                            .blur(radius: 24)
                        Circle()
                            .fill(LinearGradient(colors: [album.a.opacity(0.85), album.b.opacity(0.55)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 168, height: 168)
                            .blur(radius: 0.4)
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.22), lineWidth: 0.8))
                            .overlay(
                                Circle().strokeBorder(Color.white.opacity(0.06), lineWidth: 22)
                                    .padding(10)
                            )
                    }
                    .frame(height: 300)
                    .frame(maxWidth: .infinity)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(album.sub).sfLabel(palette.ink2C, size: 9.5)
                        Text(album.title)
                            .font(SFType.serif(34))
                            .foregroundStyle(palette.inkC)
                        Text("\(album.songs.count) 首")
                            .font(SFType.sans(11))
                            .tracking(1.2)
                            .foregroundStyle(palette.ink2C)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 22)

                    Button {
                        guard !album.songs.isEmpty else { return }
                        engine.play(album.songs, startAt: 0)
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                            SFChrome.shared.playerOpen = true
                        }
                    } label: {
                        HStack(spacing: 9) {
                            Image(systemName: "play.fill").font(.system(size: 11))
                            Text("播放全部").font(SFType.serif(13.5))
                        }
                        .foregroundStyle(palette.isLight ? Color.white : palette.bgTop)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 12)
                        .background(Capsule().fill(
                            LinearGradient(colors: [palette.accentC, palette.accent2C.opacity(0.85)],
                                           startPoint: .leading, endPoint: .trailing)))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 22)
                    .padding(.top, 18)
                    .padding(.bottom, 26)

                    VStack(spacing: 0) {
                        ForEach(0..<album.songs.count, id: \.self) { i in
                            let song = album.songs[i]
                            SFSongLine(song: song, palette: palette, index: i,
                                       active: engine.current?.dedupeKey == song.dedupeKey) {
                                engine.play(album.songs, startAt: i)
                                withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                                    SFChrome.shared.playerOpen = true
                                }
                            }
                            SFLine(palette: palette)
                        }
                        if album.songs.isEmpty {
                            Text("这里还是空的")
                                .font(SFType.serif(14))
                                .foregroundStyle(palette.ink2C)
                                .padding(.top, 20)
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.bottom, 130)
                }
            }
        }
        .onAppear { album = SFAlbums.list().first { $0.id == playlistID } }
    }
}
