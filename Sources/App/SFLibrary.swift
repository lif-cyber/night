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

    @State private var angle: Double = -0.35
    @State private var dragging = false
    @State private var last: Double = 0

    private var albums: [SFAlbum] { SFAlbums.list() }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Color.clear.frame(height: 26)

            VStack(alignment: .leading, spacing: 10) {
                Text("曲库")
                    .font(SFType.serif(54))
                    .tracking(7.0)
                    .foregroundStyle(palette.inkC)
                Text("音 乐 ， 凝 练 成 光")
                    .font(SFType.sans(11, .ultraLight))
                    .tracking(4.0)
                    .foregroundStyle(palette.ink2C.opacity(0.75))
            }
            .padding(.horizontal, 26)
            .padding(.top, 6)

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                ZStack {
                    // 地面：一整片反光的暗色台面 + 椭圆光晕
                    floorSurface(w: w, h: h)
                        .allowsHitTesting(false)

                    // 光带：三条同心的弧，把唱片串成一圈
                    ribbon(size: CGSize(width: w, height: h))
                        .allowsHitTesting(false)

                    // 唱片：沿着环摆开，近大远小
                    let n = max(1, albums.count)
                    let baseR = min(w * 0.40, 188)
                    let cy = h * 0.44
                    ForEach(0..<n, id: \.self) { i in
                        let th = angle + Double(i) / Double(n) * 2 * .pi
                        let depth = sin(th)
                        let x = cos(th) * baseR
                        let y = depth * baseR * 0.40
                        let scale = 0.62 + 0.38 * (depth + 1) / 2
                        let album = albums[i]
                        let coverURL: URL? = {
                            guard let c = album.songs.first(where: { !$0.cover.isEmpty })?.cover,
                                  let u = URL(string: c) else { return nil }
                            return u
                        }()
                        ZStack {
                            // 台面上的投影
                            Ellipse()
                                .fill(Color.black.opacity(0.55 * (0.4 + depth * 0.4)))
                                .frame(width: 84 * scale, height: 16 * scale)
                                .blur(radius: 10)
                                .offset(y: 52 * scale + 10)
                            // 倒影：球的镜像，压扁、渐隐
                            if depth > 0.15 {
                                SFGlassOrb(a: album.a, b: album.b, size: 96 * scale,
                                           rings: false, inner: 0.5, cover: coverURL)
                                    .scaleEffect(x: 1, y: -0.42)
                                    .opacity(0.10 * depth)
                                    .mask(
                                        LinearGradient(colors: [.black, .clear],
                                                       startPoint: .top, endPoint: .bottom)
                                    )
                                    .offset(y: 58 * scale)
                            }
                            Button {
                                withAnimation(.easeInOut(duration: 0.28)) { route = .playlist(album.id) }
                            } label: {
                                ZStack {
                                    SFGlassOrb(a: album.a, b: album.b, size: 96 * scale,
                                               rings: depth > 0.55, inner: 1.2, cover: coverURL)
                                    Text(album.title)
                                        .font(SFType.serif(13 * scale))
                                        .tracking(2.0)
                                        .foregroundStyle(palette.inkC.opacity(0.95))
                                        .shadow(color: .black.opacity(0.75), radius: 6)
                                }
                                .opacity(0.45 + 0.55 * (depth + 1) / 2)
                                .blur(radius: depth < -0.3 ? (1 - depth) * 0.7 : 0)
                            }
                            .buttonStyle(.plain)
                        }
                        .offset(x: x, y: cy - h * 0.46 + y)
                        .zIndex(depth)
                    }

                    // 当前这张的名字
                    if albums.indices.contains(current) {
                        VStack(spacing: 6) {
                            Text(albums[current].title)
                                .font(SFType.serif(22))
                                .tracking(4.0)
                                .foregroundStyle(palette.inkC.opacity(0.9))
                            Text("\(albums[current].songs.count) 首")
                                .font(SFType.mono(8.5))
                                .tracking(2.4)
                                .foregroundStyle(palette.ink2C.opacity(0.7))
                        }
                        .offset(y: h * 0.38)
                    }
                }
                .frame(width: w, height: h)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 4)
                        .onChanged { v in
                            if !dragging { dragging = true; last = 0 }
                            let dx = Double(v.translation.width)
                            angle += (dx - last) * 0.009
                            if abs(dx - last) > 40 { SFHaptic.soft() }
                            last = dx
                        }
                        .onEnded { v in
                            dragging = false
                            let inertia = Double(v.predictedEndTranslation.width - v.translation.width) * 0.0042
                            withAnimation(.easeOut(duration: 0.9)) { angle += inertia }
                        }
                )
            }

            Text("拨 动 光 带 · 轻 点 唱 片")
                .font(SFType.sans(9.5, .ultraLight))
                .tracking(3.4)
                .foregroundStyle(palette.ink2C.opacity(0.5))
                .frame(maxWidth: .infinity)
                .padding(.bottom, 128)
        }
    }

    private var current: Int {
        let n = max(1, albums.count)
        var idx = Int(((-angle).truncatingRemainder(dividingBy: 2 * .pi) / (2 * .pi)) * Double(n))
        idx = ((idx % n) + n) % n
        return idx
    }

    /// 反光台面：参考图底部那种光滑地面，光带在上面有一层朦胧倒影
    private func floorSurface(w: CGFloat, h: CGFloat) -> some View {
        let baseR = min(w * 0.40, 188)
        let floorY = h * 0.44 + baseR * 0.46
        return ZStack {
            Ellipse()
                .fill(RadialGradient(colors: [palette.accentC.opacity(0.13),
                                              palette.accent2C.opacity(0.07),
                                              .clear],
                                     center: .center, startRadius: 0, endRadius: w * 0.5))
                .frame(width: w * 1.05, height: 130)
                .position(x: w / 2, y: floorY)
                .blur(radius: 18)
            Rectangle()
                .fill(LinearGradient(colors: [.clear,
                                              Color.white.opacity(0.05),
                                              palette.accentC.opacity(0.05),
                                              .clear],
                                     startPoint: .leading, endPoint: .trailing))
                .frame(width: w * 0.9, height: 1)
                .position(x: w / 2, y: floorY - 30)
                .blur(radius: 1.5)
        }
    }

    /// 光带：几条弧线叠出来的「星系带」
    private func ribbon(size: CGSize) -> some View {
        Canvas { ctx, sz in
            var c = ctx
            let center = CGPoint(x: sz.width / 2, y: sz.height * 0.46)
            let maxR = min(sz.width * 0.47, 224)
            c.blendMode = .plusLighter

            // 多层椭圆光轨：先宽辉光，再细亮芯
            for k in 0..<11 {
                let f = 0.82 + Double(k) * 0.035
                let r = maxR * f
                let ry = r * 0.42
                let rect = CGRect(x: center.x - r, y: center.y - ry, width: r*2, height: ry*2)
                let alpha = 0.05 + Double(10-k) * 0.014
                var path = Path()
                path.addEllipse(in: rect)
                c.stroke(path,
                         with: .linearGradient(
                            Gradient(colors: [.clear,
                                              palette.accentC.opacity(alpha),
                                              Color.white.opacity(alpha*1.15),
                                              palette.accent2C.opacity(alpha*0.9),
                                              .clear]),
                            startPoint: CGPoint(x: rect.minX, y: rect.midY),
                            endPoint: CGPoint(x: rect.maxX, y: rect.midY)),
                         lineWidth: k % 3 == 0 ? 2.4 : 0.9)
                if k % 3 == 0 {
                    c.stroke(path,
                             with: .color(palette.accentC.opacity(0.05)),
                             lineWidth: 7)
                }
            }

            // 一条从内向外旋出的主光带，打破同心椭圆的呆板
            var spiral = Path()
            let turns = 2.35
            let steps = 220
            for i in 0...steps {
                let f = Double(i) / Double(steps)
                let a = -0.6 + f * turns * 2 * .pi
                let r = 34 + f * maxR * 0.92
                let pt = CGPoint(x: center.x + cos(a)*r,
                                 y: center.y + sin(a)*r*0.42)
                if i == 0 { spiral.move(to: pt) } else { spiral.addLine(to: pt) }
            }
            c.stroke(spiral,
                     with: .linearGradient(
                        Gradient(colors: [palette.accentC.opacity(0.05),
                                          Color.white.opacity(0.34),
                                          palette.accent2C.opacity(0.22),
                                          .clear]),
                        startPoint: CGPoint(x: center.x-maxR, y: center.y),
                        endPoint: CGPoint(x: center.x+maxR, y: center.y)),
                     lineWidth: 1.5)
            c.stroke(spiral, with: .color(palette.accentC.opacity(0.06)), lineWidth: 6)

            // 光尘
            for i in 0..<130 {
                let a = Double(i) * 0.417 + Double(i%7) * 0.13
                let r = maxR * (0.82 + Double(i % 11) * 0.018)
                let p = CGPoint(x: center.x + cos(a)*r, y: center.y + sin(a)*r*0.42)
                let s = 0.7 + Double(i % 4) * 0.55
                let warm = i % 9 == 0
                let col = warm ? Color(hex: 0xFFE0B0).opacity(0.5)
                               : Color.white.opacity(0.16 + Double(i%5)*0.05)
                c.fill(Path(ellipseIn: CGRect(x: p.x, y: p.y, width: s, height: s)),
                       with: .color(col))
            }
        }
    }

}

// MARK: - 歌单详情
//
// 参考图：标题压在一团星云雾上，下面是编号曲目，底部一颗玻璃胶囊「播放全部」。

struct SFPlaylistView: View {
    var palette: SFPalette
    @Binding var route: SFRoute
    var playlistID: String

    @ObservedObject private var engine = MusicEngine.shared
    @State private var album: SFAlbum?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    withAnimation(.easeInOut(duration: 0.25)) { route = .library }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .light))
                        .foregroundStyle(palette.inkC.opacity(0.85))
                        .frame(width: 44, height: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    if let album {
                        // 星云雾封面：没有边框，就是一团云，底部化进背景
                        ZStack {
                            ZStack {
                                if #available(iOS 18.0, *) {
                                    MeshGradient(
                                        width: 3, height: 3,
                                        points: [
                                            .init(0, 0), .init(0.5, 0), .init(1, 0),
                                            .init(0, 0.5), .init(0.5, 0.42), .init(1, 0.5),
                                            .init(0, 1), .init(0.5, 1), .init(1, 1)
                                        ],
                                        colors: [
                                            Color.black, album.b.opacity(0.5), Color.black,
                                            album.a.opacity(0.34), album.b.opacity(0.55), album.a.opacity(0.30),
                                            Color.black, album.b.opacity(0.22), Color.black
                                        ]
                                    )
                                    .blur(radius: 26)
                                }
                                Circle()
                                    .fill(RadialGradient(colors: [album.b.opacity(0.5),
                                                                  album.a.opacity(0.28),
                                                                  .clear],
                                                         center: UnitPoint(x: 0.5, y: 0.46),
                                                         startRadius: 0, endRadius: 240))
                                    .frame(width: 520, height: 420)
                                    .blur(radius: 34)
                                    .blendMode(.plusLighter)
                            }
                            .frame(height: 300)
                            .mask(
                                LinearGradient(stops: [.init(color: .black, location: 0),
                                                       .init(color: .black, location: 0.62),
                                                       .init(color: .clear, location: 1)],
                                               startPoint: .top, endPoint: .bottom)
                            )

                            VStack(spacing: 12) {
                                Text(album.title)
                                    .font(SFType.serif(40))
                                    .tracking(5.0)
                                    .foregroundStyle(palette.inkC)
                                    .multilineTextAlignment(.center)
                                    .shadow(color: .black.opacity(0.5), radius: 12)
                                Text("\(album.sub) · \(album.songs.count) 首")
                                    .font(SFType.sans(10.5, .ultraLight))
                                    .tracking(3.0)
                                    .foregroundStyle(palette.ink2C.opacity(0.85))
                            }
                        }
                        .frame(height: 280)
                        .frame(maxWidth: .infinity)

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
                                Rectangle().fill(palette.hair).frame(height: 0.5)
                            }
                            if album.songs.isEmpty {
                                Text("这里还是空的")
                                    .font(SFType.serif(14))
                                    .foregroundStyle(palette.ink2C)
                                    .frame(maxWidth: .infinity)
                                    .padding(.top, 30)
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, 6)

                        Button {
                            guard !album.songs.isEmpty else { return }
                            engine.play(album.songs, startAt: 0)
                            withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                                SFChrome.shared.playerOpen = true
                            }
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "play.fill").font(.system(size: 11, weight: .light))
                                Text("播放全部")
                                    .font(SFType.serif(15))
                                    .tracking(2.0)
                            }
                            .foregroundStyle(palette.inkC)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .nightGlass(tint: album.a.opacity(0.14))
                            .overlay(
                                Capsule().strokeBorder(
                                    LinearGradient(colors: [Color.white.opacity(0.45),
                                                            Color.white.opacity(0.06),
                                                            palette.accentC.opacity(0.25)],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                                    lineWidth: 0.7)
                            )
                            .shadow(color: .black.opacity(0.45), radius: 22, y: 10)
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 40)
                        .padding(.top, 26)
                        .padding(.bottom, 150)
                    }
                }
            }
        }
        .onAppear { album = SFAlbums.list().first { $0.id == playlistID } }
    }
}
