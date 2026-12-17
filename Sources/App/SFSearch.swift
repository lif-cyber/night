import SwiftUI

@MainActor
final class SFStore: ObservableObject {
    @Published var query = ""
    @Published var results: [Song] = []
    @Published var running = false
    @Published var sourceDone = 0
    @Published var sourceTotal = 1

    private var token = 0
    private var auditioned = false

    /// 流式搜索：谁先回谁先上屏，用不着等最慢的那个源
    func run(_ raw: String) {
        let kw = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !kw.isEmpty else { return }
        token += 1
        let my = token
        query = kw
        results = []
        running = true
        sourceDone = 0
        auditioned = false
        Library.shared.recordSearch(kw)

        let sources = Library.shared.prefs.enabledSources
        sourceTotal = max(1, sources.count)

        Task { [weak self] in
            var seen = Set<String>()
            var acc: [Song] = []
            await withTaskGroup(of: [Song].self) { group in
                for s in sources {
                    group.addTask {
                        await SourceRegistry.search(kw, sources: [s], useFallback: false)
                    }
                }
                for await part in group {
                    guard let self else { return }
                    if self.token != my { return }
                    self.sourceDone += 1
                    for song in part where seen.insert(song.dedupeKey).inserted {
                        acc.append(song)
                    }
                    self.results = acc
                    // 搜索即试听：第一批结果到，原地就开播
                    if !self.auditioned, !acc.isEmpty {
                        self.auditioned = true
                        MusicEngine.shared.play(acc, startAt: 0)
                    }
                }
            }
            guard let self else { return }
            if self.token != my { return }
            if acc.isEmpty {
                let fallback = await SourceRegistry.search(kw, sources: sources)
                if self.token == my { self.results = fallback }
            }
            if self.token == my { self.running = false }
        }
    }
}

struct SFSearchView: View {
    var palette: SFPalette
    @Binding var route: SFRoute
    @ObservedObject var store: SFStore

    @ObservedObject private var lib = Library.shared
    @ObservedObject private var engine = MusicEngine.shared
    @State private var text = ""
    @State private var ripple = false
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: 26)

            // 液态横线，没有输入框
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 10) {
                    TextField("", text: $text, prompt: Text("想听什么").foregroundStyle(palette.ink2C.opacity(0.55)))
                        .textFieldStyle(.plain)
                        .font(SFType.serif(31))
                        .tracking(2.0)
                        .foregroundStyle(palette.inkC)
                        .focused($focused)
                        .submitLabel(.search)
                        .onSubmit {
                            store.run(text)
                            ripple = true
                            withAnimation(.easeOut(duration: 0.55)) { ripple = false }
                        }
                        .onChange(of: text) { v in
                            if v.isEmpty { store.results = [] }
                        }
                    if !text.isEmpty {
                        Button {
                            text = ""
                            store.results = []
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(palette.ink2C)
                                .frame(width: 26, height: 26)
                                .background(Circle().fill(palette.glassFill))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.bottom, 12)

                // 会亮的一条线
                ZStack(alignment: .leading) {
                    Rectangle().fill(palette.hair).frame(height: 1)
                    Rectangle()
                        .fill(LinearGradient(colors: [palette.accentC, palette.accent2C],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: ripple ? 190 : (focused ? 96 : 34), height: 1)
                        .shadow(color: palette.accentC, radius: 6)
                        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: focused)
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 16)
            .padding(.bottom, 18)

            if store.results.isEmpty {
                emptyState
            } else {
                resultList
            }
        }
        .onAppear {
            if text.isEmpty, !store.query.isEmpty { text = store.query }
        }
    }

    // MARK: 空态：意图气泡

    private var emptyState: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 26) {
                if store.running {
                    HStack(spacing: 8) {
                        ProgressView().tint(palette.accentC).scaleEffect(0.7)
                        Text("正在听 \(store.sourceDone)/\(store.sourceTotal) 个音源")
                            .sfLabel(palette.ink2C, size: 9.5)
                    }
                }

                if !lib.topSearchWords(10).isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("你最近找过").sfLabel(palette.ink2C, size: 9.5)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 118), spacing: 9)],
                                  alignment: .leading, spacing: 9) {
                            ForEach(lib.topSearchWords(10), id: \.self) { w in
                                bubble(w)
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("也可以试试").sfLabel(palette.ink2C, size: 9.5)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 118), spacing: 9)],
                              alignment: .leading, spacing: 9) {
                        ForEach(["深夜 爵士", "八九十年代 粤语", "钢琴 无人声", "雨天 民谣", "城市 电子"], id: \.self) { w in
                            bubble(w)
                        }
                    }
                }

                if !store.query.isEmpty {
                    Text("「\(store.query)」没有找到结果")
                        .font(SFType.serif(14))
                        .foregroundStyle(palette.ink2C)
                }
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 140)
        }
    }

    private func bubble(_ w: String) -> some View {
        Button {
            text = w
            store.run(w)
        } label: {
            Text(w)
                .font(SFType.serif(13))
                .tracking(1.2)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .foregroundStyle(palette.inkC.opacity(0.92))
                .padding(.horizontal, 15)
                .padding(.vertical, 9)
                .background(Capsule().fill(palette.glassFill))
                .overlay(
                    Capsule().strokeBorder(
                        LinearGradient(colors: [Color.white.opacity(0.22),
                                                palette.accentC.opacity(0.10),
                                                Color.white.opacity(0.03)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 0.6)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: 结果

    private var resultList: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                // 最佳匹配：先给一首能立刻放
                if let best = store.results.first {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("最佳匹配").sfLabel(palette.ink2C, size: 9.5)
                            Spacer()
                            Text(store.running ? "仍在继续听…" : "\(store.results.count) 条")
                                .sfLabel(palette.ink2C.opacity(0.7), size: 9)
                        }
                        Text(best.name)
                            .font(SFType.serif(30))
                            .foregroundStyle(palette.inkC)
                            .lineLimit(2)
                        Text(best.artist.isEmpty ? "未知艺术家" : best.artist)
                            .font(SFType.sans(11.5))
                            .tracking(1.6)
                            .foregroundStyle(palette.ink2C)

                        Button {
                            engine.play(store.results, startAt: 0)
                            withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                                SFChrome.shared.playerOpen = true
                            }
                        } label: {
                            HStack(spacing: 9) {
                                Image(systemName: "play.fill").font(.system(size: 11))
                                Text("就放这首").font(SFType.serif(13.5))
                            }
                            .foregroundStyle(palette.isLight ? Color.white : palette.bgTop)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 11)
                            .background(Capsule().fill(
                                LinearGradient(colors: [palette.accentC, palette.accent2C.opacity(0.85)],
                                               startPoint: .leading, endPoint: .trailing)))
                            .shadow(color: palette.accentC.opacity(0.35), radius: 16, y: 6)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.bottom, 26)
                    SFLine(palette: palette)
                }

                ForEach(1..<max(1, store.results.count), id: \.self) { i in
                    let song = store.results[i]
                    SFSongLine(song: song, palette: palette, index: i,
                               active: engine.current?.dedupeKey == song.dedupeKey,
                               scrub: { f in
                                   let t = f * max(1, song.duration)
                                   if engine.current?.dedupeKey == song.dedupeKey {
                                       engine.seek(to: t)
                                   } else {
                                       engine.play([song], startAt: 0)
                                       Task { @MainActor in
                                           for _ in 0..<20 {
                                               try? await Task.sleep(nanoseconds: 300_000_000)
                                               if engine.current?.dedupeKey == song.dedupeKey,
                                                  engine.duration > 1 { break }
                                           }
                                           engine.seek(to: t)
                                       }
                                   }
                               }) {
                        engine.play(store.results, startAt: i)
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                            SFChrome.shared.playerOpen = true
                        }
                    }
                    SFLine(palette: palette)
                }
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 140)
        }
    }
}
