import SwiftUI

// MARK: - 播放页
//
// 参考图：一颗球、一句大字、一条液面。控制全部是细线图标。

struct SFPlayerView: View {
    var palette: SFPalette
    @ObservedObject private var engine = MusicEngine.shared
    @ObservedObject private var chrome = SFChrome.shared

    @State private var dragY: CGFloat = 0
    @State private var showControls = false

    private var liveAccent: Color {
        if let v = UInt32(engine.accentHex, radix: 16) { return SFColor.blend(palette.accentC, Color(hex: v), t: 0.12) }
        return palette.accentC
    }

    var body: some View {
        ZStack {
            SFBackdrop(palette: palette, energy: engine.isPlaying ? 1 : 0.3)

            if chrome.immersiveLyric {
                SFLyricView(palette: palette)
                    .transition(.opacity)
            } else {
                playerBody
                    .transition(.opacity)
            }
        }
        .gesture(
            DragGesture(minimumDistance: 12)
                .onChanged { v in dragY = v.translation.height }
                .onEnded { v in
                    dragY = 0
                    let dx = v.translation.width, dy = v.translation.height
                    if !chrome.immersiveLyric, abs(dx) > abs(dy), abs(dx) > 80 {
                        SFHaptic.soft()
                        if dx < 0 { engine.next() } else { engine.previous() }
                        return
                    }
                    if v.translation.height > 110 {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.9)) {
                            chrome.playerOpen = false
                        }
                    } else if v.translation.height < -90 {
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                            chrome.queueOpen = true
                        }
                    }
                }
        )
        .offset(y: dragY > 0 ? dragY * 0.35 : 0)
        .sheet(isPresented: $showControls) {
            SFPlaybackSheet(palette: palette)
        }
    }

    private var playerBody: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.9)) { chrome.playerOpen = false }
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 14, weight: .ultraLight))
                        .foregroundStyle(palette.ink2C)
                        .frame(width: 40, height: 34)
                }
                .buttonStyle(.plain)

                Spacer()

                Text("N O W   P L A Y I N G")
                    .font(SFType.mono(8))
                    .tracking(3.0)
                    .foregroundStyle(palette.ink2C.opacity(0.65))

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) { chrome.queueOpen = true }
                } label: {
                    Image(systemName: "list.bullet")
                        .font(.system(size: 13, weight: .ultraLight))
                        .foregroundStyle(palette.ink2C)
                        .frame(width: 40, height: 34)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .padding(.top, 6)

            Spacer(minLength: 0)

            SFMetalOrb(a: liveAccent, b: palette.accent2C,
                       level: engine.isPlaying ? 1.0 : 0.5,
                       diameter: 258, rings: true)
                .frame(height: 330)
                .animation(.easeInOut(duration: 0.9), value: engine.accentHex)
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.35)) { chrome.immersiveLyric = true }
                }

            Spacer(minLength: 0)

            VStack(spacing: 9) {
                Text(engine.current?.name ?? "还没有在放")
                    .font(SFType.serif(30))
                    .tracking(3.0)
                    .foregroundStyle(palette.inkC)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                Text(engine.current == nil ? "—" : "歌手：\(engine.current!.artist)")
                    .font(SFType.sans(11, .ultraLight))
                    .tracking(1.8)
                    .foregroundStyle(palette.ink2C.opacity(0.85))
                    .lineLimit(1)
            }
            .padding(.horizontal, 30)
            .padding(.bottom, 20)

            // 液面进度
            VStack(spacing: 2) {
                SFWaveLine(palette: palette, progress: engine.progress, height: 30, amplitude: 4.5) { f in
                    engine.seek(to: f * engine.duration)
                }
                HStack {
                    Text(SFTime.mmss(engine.time))
                    Spacer()
                    Text(SFTime.mmss(max(0, engine.duration - engine.time)))
                }
                .font(SFType.mono(9.5))
                .foregroundStyle(palette.ink2C.opacity(0.7))
            }
            .padding(.horizontal, 26)

            // 传输：三个细图标
            HStack(spacing: 54) {
                Button { engine.previous(); SFHaptic.soft() } label: {
                    Image(systemName: "backward.end")
                        .font(.system(size: 17, weight: .ultraLight))
                        .foregroundStyle(palette.inkC.opacity(0.9))
                }
                .buttonStyle(.plain)

                Button { engine.toggle(); SFHaptic.tap() } label: {
                    ZStack {
                        Circle()
                            .fill(.ultraThinMaterial)
                            .frame(width: 62, height: 62)
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.6))
                            .shadow(color: palette.accentC.opacity(0.25), radius: 16)
                        Image(systemName: engine.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 19, weight: .light))
                            .foregroundStyle(palette.inkC)
                    }
                }
                .buttonStyle(.plain)

                Button { engine.next(); SFHaptic.soft() } label: {
                    Image(systemName: "forward.end")
                        .font(.system(size: 17, weight: .ultraLight))
                        .foregroundStyle(palette.inkC.opacity(0.9))
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 22)

            // 四个细字入口
            HStack(spacing: 0) {
                if let song = engine.current {
                    let fav = Library.shared.isFavorite(song)
                    Button {
                        _ = Library.shared.toggleFavorite(song)
                        SFHaptic.tap()
                    } label: {
                        Text(fav ? "已收藏" : "收藏")
                            .font(SFType.sans(9.5, .ultraLight))
                            .tracking(2.4)
                            .foregroundStyle(fav ? palette.accentC : palette.ink2C)
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity)
                }

                Button { showControls = true } label: {
                    Text(engine.sleepDeadline == nil ? "定时" : "定时中")
                        .font(SFType.sans(9.5, .ultraLight))
                        .tracking(2.4)
                        .foregroundStyle(engine.sleepDeadline == nil ? palette.ink2C : palette.accentC)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)

                Button { showControls = true } label: {
                    Text(rateText)
                        .font(SFType.mono(9.5))
                        .foregroundStyle(abs(engine.rate - 1) < 0.01 ? palette.ink2C : palette.accentC)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)

                Button {
                    withAnimation(.easeInOut(duration: 0.35)) { chrome.immersiveLyric = true }
                } label: {
                    Text("歌词")
                        .font(SFType.sans(9.5, .ultraLight))
                        .tracking(2.4)
                        .foregroundStyle(palette.ink2C)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)

                Button {
                    let all = PlayMode.allCases
                    let i = all.firstIndex(of: engine.mode) ?? 0
                    engine.mode = all[(i + 1) % all.count]
                    SFHaptic.soft()
                } label: {
                    Text(engine.mode.label)
                        .font(SFType.sans(9.5, .ultraLight))
                        .tracking(2.0)
                        .foregroundStyle(palette.ink2C)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 25)
            .padding(.top, 24)
            .padding(.bottom, 40)
        }
    }

    private var rateText: String {
        let r = engine.rate
        let t = r == r.rounded() ? String(format: "%.1f", r) : String(format: "%.2f", r)
        return t + "x"
    }
}

// MARK: - 沉浸歌词
//
// 参考图：整屏只剩字，唱到那行是白的，上下都埋进黑里。

struct SFLyricView: View {
    var palette: SFPalette
    @ObservedObject private var engine = MusicEngine.shared
    @ObservedObject private var chrome = SFChrome.shared

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    withAnimation(.easeInOut(duration: 0.3)) { chrome.immersiveLyric = false }
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 14, weight: .ultraLight))
                        .foregroundStyle(palette.ink2C)
                        .frame(width: 44, height: 34)
                }
                .buttonStyle(.plain)
                Spacer()
                Text("L Y R I C S")
                    .font(SFType.mono(8))
                    .tracking(3.2)
                    .foregroundStyle(palette.ink2C.opacity(0.6))
                Spacer()
                Color.clear.frame(width: 44, height: 34)
            }
            .padding(.horizontal, 14)
            .padding(.top, 6)

            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 30) {
                        Color.clear.frame(height: 200)
                        ForEach(0..<engine.lyricLines.count, id: \.self) { i in
                            let line = engine.lyricLines[i]
                            let active = i == engine.lineIndex
                            VStack(spacing: 7) {
                                SFKaraokeLine(text: line.text,
                                              chars: line.chars,
                                              lineStart: line.time,
                                              active: active,
                                              size: active ? 23 : 19,
                                              palette: palette)
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity)
                                if let tr = line.translation, !tr.isEmpty {
                                    Text(tr)
                                        .font(SFType.serif(12.5))
                                        .foregroundStyle(palette.ink2C.opacity(active ? 0.8 : 0.28))
                                        .multilineTextAlignment(.center)
                                }
                            }
                            .id(i)
                        }
                        Color.clear.frame(height: 240)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 34)
                }
                .mask(
                    LinearGradient(stops: [.init(color: .clear, location: 0),
                                           .init(color: .black, location: 0.16),
                                           .init(color: .black, location: 0.72),
                                           .init(color: .clear, location: 1)],
                                   startPoint: .top, endPoint: .bottom)
                )
                .onChange(of: engine.lineIndex) { idx in
                    guard idx >= 0 else { return }
                    withAnimation(.easeOut(duration: 0.5)) { proxy.scrollTo(idx, anchor: .center) }
                }
            }

            HStack(spacing: 46) {
                Button { engine.previous() } label: {
                    Image(systemName: "backward.end")
                        .font(.system(size: 15, weight: .ultraLight))
                        .foregroundStyle(palette.ink2C)
                }
                .buttonStyle(.plain)
                Button { engine.toggle() } label: {
                    Image(systemName: engine.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 17, weight: .light))
                        .foregroundStyle(palette.inkC)
                }
                .buttonStyle(.plain)
                Button { engine.next() } label: {
                    Image(systemName: "forward.end")
                        .font(.system(size: 15, weight: .ultraLight))
                        .foregroundStyle(palette.ink2C)
                }
                .buttonStyle(.plain)
            }
            .padding(.bottom, 44)
        }
    }
}

// MARK: - 队列
//
// 参考图：一个巨大的 Queue，几片玻璃牌斜着浮在暗场里。

struct SFQueueView: View {
    var palette: SFPalette
    @ObservedObject private var engine = MusicEngine.shared
    @ObservedObject private var chrome = SFChrome.shared

    private var upcoming: [Int] {
        let n = engine.queue.count
        guard n > 1 else { return [] }
        var out: [Int] = []
        for k in 1...min(3, n - 1) { out.append((engine.index + k) % n) }
        return out
    }

    var body: some View {
        ZStack {
            Rectangle().fill(.ultraThinMaterial).ignoresSafeArea()
                .background(palette.bgTop.opacity(0.9).ignoresSafeArea())

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Queue")
                            .font(SFType.serif(58))
                            .tracking(1.0)
                            .foregroundStyle(palette.inkC)
                        Text("Now Playing · \(engine.queue.count) songs")
                            .font(SFType.sans(11, .ultraLight))
                            .tracking(1.6)
                            .foregroundStyle(palette.ink2C)
                    }
                    Spacer()
                    Button {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.9)) { chrome.queueOpen = false }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .ultraLight))
                            .foregroundStyle(palette.ink2C)
                            .frame(width: 36, height: 36)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 24)
                .padding(.top, 26)

                if engine.queue.isEmpty {
                    Spacer()
                    VStack(spacing: 12) {
                        Text("队列是空的")
                            .font(SFType.serif(20))
                            .tracking(3)
                            .foregroundStyle(palette.inkC.opacity(0.85))
                        Text("搜一首，或者从曲库里拨一张唱片")
                            .font(SFType.sans(10.5, .ultraLight))
                            .tracking(1.6)
                            .foregroundStyle(palette.ink2C.opacity(0.7))
                    }
                    .frame(maxWidth: .infinity)
                    Spacer()
                } else {
                    // 三片玻璃牌，越靠前越大越亮
                    ZStack {
                        ForEach(0..<upcoming.count, id: \.self) { k in
                            let idx = upcoming[k]
                            let song = engine.queue[idx]
                            card(song: song, depth: k)
                                .offset(y: CGFloat(k) * -34)
                                .zIndex(Double(3 - k))
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 46)
                    .onTapGesture {
                        if let first = upcoming.first {
                            engine.jump(to: first)
                            SFHaptic.soft()
                        }
                    }

                    Spacer()

                    // 底部一排小点：队列进度
                    HStack(spacing: 7) {
                        ForEach(0..<min(9, max(1, engine.queue.count)), id: \.self) { i in
                            Circle()
                                .fill(i == engine.index % 9 ? palette.accentC : Color.white.opacity(0.22))
                                .frame(width: i == engine.index % 9 ? 5 : 3,
                                       height: i == engine.index % 9 ? 5 : 3)
                                .shadow(color: palette.accentC.opacity(i == engine.index % 9 ? 0.9 : 0), radius: 4)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 34)
                }
            }
        }
    }

    private func card(song: Song, depth: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(song.name)
                .font(SFType.serif(26))
                .tracking(1.0)
                .foregroundStyle(palette.inkC.opacity(depth == 0 ? 1 : 0.75))
                .lineLimit(1)
            Text(song.artist.isEmpty ? "未知" : song.artist)
                .font(SFType.sans(11, .ultraLight))
                .tracking(1.6)
                .foregroundStyle(palette.ink2C.opacity(0.9))
            Rectangle()
                .fill(LinearGradient(colors: [Color.white.opacity(0.5), .clear],
                                     startPoint: .leading, endPoint: .trailing))
                .frame(width: 28, height: 1)
                .padding(.top, 6)
        }
        .padding(24)
        .frame(width: 300, height: 150, alignment: .bottomLeading)
        .background {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(palette.glassFill))
        }
        .overlay(
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .strokeBorder(LinearGradient(colors: [Color.white.opacity(0.45),
                                                      Color.white.opacity(0.06),
                                                      palette.accent2C.opacity(0.25)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing),
                              lineWidth: 0.7)
        )
        .shadow(color: .black.opacity(0.5), radius: 26, y: 16)
        .rotation3DEffect(.degrees(-14 + Double(depth) * 3),
                          axis: (x: 1, y: 0.35, z: 0), perspective: 0.42)
        .offset(x: CGFloat(depth) * 14)
    }
}
