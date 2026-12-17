import SwiftUI

struct SFPlayerView: View {
    var palette: SFPalette
    @ObservedObject private var engine = MusicEngine.shared
    @ObservedObject private var chrome = SFChrome.shared

    @State private var dragY: CGFloat = 0
    @State private var showControls = false

    private var sleepLabel: String {
        guard engine.sleepDeadline != nil else { return "定时" }
        return "定时中"
    }

    private var rateText: String {
        let r = engine.rate
        let t = r == r.rounded() ? String(format: "%.1f", r) : String(format: "%.2f", r)
        return t + "x"
    }

    /// 用当前封面的主色养这颗球
    private var liveAccent: Color {
        if let v = UInt32(engine.accentHex, radix: 16) { return Color(hex: v) }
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
            // 顶栏
            HStack {
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.9)) {
                        chrome.playerOpen = false
                    }
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 14, weight: .light))
                        .foregroundStyle(palette.ink2C)
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(.plain)
                Spacer()
                Text("NOW PLAYING").sfLabel(palette.ink2C, size: 9.5)
                Spacer()
                Button {
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                        chrome.queueOpen = true
                    }
                } label: {
                    Image(systemName: "list.bullet")
                        .font(.system(size: 14, weight: .light))
                        .foregroundStyle(palette.ink2C)
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            Spacer(minLength: 0)

            // 声场
            ZStack {
                SFParticleSphere(accent: liveAccent, accent2: palette.accent2C,
                             playing: engine.isPlaying, level: min(1, engine.progress + 0.35))
                    .animation(.easeInOut(duration: 0.8), value: engine.accentHex)
                    .frame(height: 330)
                if engine.isLoading {
                    ProgressView().tint(palette.accentC).scaleEffect(0.8)
                }
            }
            .frame(height: 340)
            .onTapGesture {
                withAnimation(.easeInOut(duration: 0.35)) { chrome.immersiveLyric = true }
            }

            Spacer(minLength: 0)

            VStack(spacing: 6) {
                Text(engine.current?.name ?? "还没有在放")
                    .font(SFType.serif(27))
                    .tracking(2.0)
                    .foregroundStyle(palette.inkC)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                Text(engine.current?.artist ?? "—")
                    .font(SFType.sans(10.5, .ultraLight))
                    .tracking(2.6)
                    .foregroundStyle(palette.ink2C)
                    .lineLimit(1)
            }
            .padding(.horizontal, 34)
            .padding(.bottom, 22)

            // 液态进度
            VStack(spacing: 6) {
                SFLiquidProgress(value: engine.progress, palette: palette) { f in
                    engine.seek(to: f * engine.duration)
                }
                HStack {
                    Text(SFTime.mmss(engine.time))
                    Spacer()
                    Text(SFTime.mmss(max(0, engine.duration - engine.time)))
                }
                .font(SFType.mono(9.5))
                .foregroundStyle(palette.ink2C.opacity(0.8))
            }
            .padding(.horizontal, 30)

            // 传输
            HStack(spacing: 40) {
                Button { engine.previous() } label: {
                    Image(systemName: "backward.end")
                        .font(.system(size: 18, weight: .light))
                        .foregroundStyle(palette.inkC)
                }
                .buttonStyle(.plain)

                Button { engine.toggle() } label: {
                    ZStack {
                        Circle()
                            .fill(palette.glassFill)
                            .frame(width: 66, height: 66)
                            .overlay(Circle().strokeBorder(palette.glassStroke, lineWidth: 0.8))
                        Image(systemName: engine.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 22, weight: .regular))
                            .foregroundStyle(palette.inkC)
                    }
                }
                .buttonStyle(.plain)

                Button { engine.next() } label: {
                    Image(systemName: "forward.end")
                        .font(.system(size: 18, weight: .light))
                        .foregroundStyle(palette.inkC)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 26)

            // 底栏：三件可点的东西 + 一个不可点的模式。不加框，只有细字
            HStack(spacing: 0) {
                if let song = engine.current {
                    let fav = Library.shared.isFavorite(song)
                    Button {
                        _ = Library.shared.toggleFavorite(song)
                        SFHaptic.tap()
                    } label: {
                        VStack(spacing: 5) {
                            Image(systemName: fav ? "heart.fill" : "heart")
                                .font(.system(size: 12, weight: .ultraLight))
                                .foregroundStyle(fav ? palette.accentC : palette.ink2C)
                            Text(fav ? "已收藏" : "收藏")
                                .font(SFType.sans(9, .ultraLight))
                                .tracking(1.6)
                                .foregroundStyle(fav ? palette.accentC : palette.ink2C.opacity(0.8))
                        }
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity)
                }

                Button { showControls = true } label: {
                    VStack(spacing: 5) {
                        Image(systemName: "moon.zzz")
                            .font(.system(size: 12, weight: .ultraLight))
                            .foregroundStyle(engine.sleepDeadline == nil ? palette.ink2C : palette.accentC)
                        Text(sleepLabel)
                            .font(SFType.sans(9, .ultraLight))
                            .tracking(1.6)
                            .foregroundStyle(engine.sleepDeadline == nil ? palette.ink2C.opacity(0.8) : palette.accentC)
                    }
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)

                Button { showControls = true } label: {
                    VStack(spacing: 5) {
                        Text(rateText)
                            .font(SFType.mono(11))
                            .foregroundStyle(abs(engine.rate - 1) < 0.01 ? palette.ink2C : palette.accentC)
                        Text("倍速")
                            .font(SFType.sans(9, .ultraLight))
                            .tracking(1.6)
                            .foregroundStyle(palette.ink2C.opacity(0.8))
                    }
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)

                Button {
                    let all = PlayMode.allCases
                    let i = all.firstIndex(of: engine.mode) ?? 0
                    engine.mode = all[(i + 1) % all.count]
                    SFHaptic.soft()
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: engine.mode.icon)
                            .font(.system(size: 12, weight: .ultraLight))
                            .foregroundStyle(palette.ink2C)
                        Text(engine.mode.label)
                            .font(SFType.sans(9, .ultraLight))
                            .tracking(1.6)
                            .foregroundStyle(palette.ink2C.opacity(0.8))
                    }
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 30)
            .padding(.top, 22)
            .padding(.bottom, 34)
        }
    }
}

// MARK: - 沉浸歌词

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
                        .font(.system(size: 14, weight: .light))
                        .foregroundStyle(palette.ink2C)
                        .frame(width: 40, height: 34)
                }
                .buttonStyle(.plain)
                Spacer()
                Text("LYRICS").sfLabel(palette.ink2C, size: 9.5)
                Spacer()
                Color.clear.frame(width: 40, height: 34)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 26) {
                        Color.clear.frame(height: 160)
                        ForEach(0..<engine.lyricLines.count, id: \.self) { i in
                            let line = engine.lyricLines[i]
                            let active = i == engine.lineIndex
                            VStack(alignment: .leading, spacing: 6) {
                                SFKaraokeLine(text: line.text,
                                              chars: line.chars,
                                              lineStart: line.time,
                                              active: active,
                                              size: active ? 22 : 18,
                                              palette: palette)
                                    .blur(radius: active ? 0 : 0.4)
                                if let tr = line.translation, !tr.isEmpty {
                                    Text(tr)
                                        .font(SFType.serif(12.5))
                                        .foregroundStyle(palette.ink2C.opacity(active ? 0.85 : 0.35))
                                }
                            }
                            .id(i)
                        }
                        Color.clear.frame(height: 220)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 30)
                }
                .onChange(of: engine.lineIndex) { idx in
                    guard idx >= 0 else { return }
                    withAnimation(.easeOut(duration: 0.45)) { proxy.scrollTo(idx, anchor: .center) }
                }
            }

            HStack(spacing: 30) {
                Button { engine.previous() } label: {
                    Image(systemName: "backward.end").font(.system(size: 15, weight: .light))
                        .foregroundStyle(palette.ink2C)
                }
                .buttonStyle(.plain)
                Button { engine.toggle() } label: {
                    Image(systemName: engine.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 17))
                        .foregroundStyle(palette.inkC)
                }
                .buttonStyle(.plain)
                Button { engine.next() } label: {
                    Image(systemName: "forward.end").font(.system(size: 15, weight: .light))
                        .foregroundStyle(palette.ink2C)
                }
                .buttonStyle(.plain)
            }
            .padding(.bottom, 42)
        }
    }
}

// MARK: - 队列：几片浮起来的玻璃

struct SFQueueView: View {
    var palette: SFPalette
    @ObservedObject private var engine = MusicEngine.shared
    @ObservedObject private var chrome = SFChrome.shared

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.opacity(palette.isLight ? 0.18 : 0.45)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.9)) { chrome.queueOpen = false }
                }

            VStack(spacing: 0) {
                Capsule().fill(Color.white.opacity(0.16)).frame(width: 34, height: 2.5).padding(.top, 9)
                HStack(alignment: .firstTextBaseline) {
                    Text("队列")
                        .font(SFType.serif(26))
                        .tracking(3.4)
                        .foregroundStyle(palette.inkC)
                    Spacer()
                    Text("\(engine.queue.count) 首")
                        .font(SFType.mono(9))
                        .tracking(2.0)
                        .foregroundStyle(palette.ink2C.opacity(0.7))
                    Button {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.9)) { chrome.queueOpen = false }
                    } label: {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 13, weight: .light))
                            .foregroundStyle(palette.ink2C)
                    }
                    .buttonStyle(.plain)
                    .padding(.leading, 12)
                }
                .padding(.horizontal, 22)
                .padding(.top, 16)
                .padding(.bottom, 10)

                // 标题下面一条会被伸缩的细线，替代那几片空壳
                LinearGradient(colors: [palette.accentC.opacity(0.0),
                                        palette.accentC.opacity(0.45),
                                        palette.accent2C.opacity(0.0)],
                               startPoint: .leading, endPoint: .trailing)
                    .frame(height: 0.7)
                    .padding(.horizontal, 22)
                    .padding(.top, 8)
                    .padding(.bottom, 6)

                if engine.queue.isEmpty {
                    VStack(spacing: 12) {
                        Text("队列是空的")
                            .font(SFType.serif(17))
                            .tracking(2.0)
                            .foregroundStyle(palette.inkC.opacity(0.8))
                        Text("去搜索一首，或者从曲库拨一张唱片")
                            .font(SFType.sans(10.5, .ultraLight))
                            .tracking(1.4)
                            .foregroundStyle(palette.ink2C.opacity(0.65))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 44)
                    .padding(.bottom, 54)
                }

                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 8) {
                        ForEach(0..<engine.queue.count, id: \.self) { i in
                            let song = engine.queue[i]
                            let active = i == engine.index
                            Button {
                                engine.jump(to: i)
                            } label: {
                                HStack(spacing: 12) {
                                    Text(String(format: "%02d", i + 1))
                                        .font(SFType.mono(9.5))
                                        .foregroundStyle(active ? palette.accentC : palette.ink2C.opacity(0.5))
                                        .frame(width: 22, alignment: .leading)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(song.name)
                                            .font(SFType.serif(14))
                                            .foregroundStyle(active ? palette.inkC : palette.inkC.opacity(0.78))
                                            .lineLimit(1)
                                        Text(song.artist.isEmpty ? "未知" : song.artist)
                                            .font(SFType.sans(10))
                                            .foregroundStyle(palette.ink2C)
                                            .lineLimit(1)
                                    }
                                    Spacer(minLength: 4)
                                    if active {
                                        Text("在放")
                                            .sfLabel(palette.accentC, size: 8.5)
                                    } else {
                                        Text(SFTime.mmss(song.duration))
                                            .font(SFType.mono(9))
                                            .foregroundStyle(palette.ink2C.opacity(0.6))
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 13)
                                .background(
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .fill(palette.glassFill)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .strokeBorder(active ? palette.accentC.opacity(0.35) : palette.glassStroke,
                                                      lineWidth: 0.6)
                                )
                                .rotation3DEffect(.degrees(active ? 0 : 0.6), axis: (x: 1, y: 0, z: 0))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 30)
                }
            }
            .frame(maxHeight: engine.queue.isEmpty ? 300 : 560)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 34, style: .continuous))
            .background(
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .fill(palette.bgBottom.opacity(palette.isLight ? 0.55 : 0.72))
            )
            .overlay(alignment: .top) {
                LinearGradient(colors: [palette.accentC.opacity(0.14), .clear],
                               startPoint: .top, endPoint: .bottom)
                    .frame(height: 90)
                    .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
                    .allowsHitTesting(false)
            }
            .overlay(
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .strokeBorder(palette.glassStroke, lineWidth: 0.7)
            )
            .padding(.horizontal, 10)
            .padding(.bottom, 10)
            .transition(.move(edge: .bottom))
        }
    }
}
