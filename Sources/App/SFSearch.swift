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
    @State private var typed = false
    @FocusState private var focused: Bool

    private var suggestions: [String] {
        ["雨天", "深夜开车", "想安静一会", "来点复古的", "八九十年代 粤语"]
    }

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: 26)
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

    // MARK: 空态：一句大标题 + 一条液面 + 几团飘着的意图

    private var emptyState: some View {
        VStack(spacing: 0) {
            TextField("", text: $text, prompt: Text("想听什么").foregroundStyle(palette.inkC.opacity(0.85)))
                .textFieldStyle(.plain)
                .multilineTextAlignment(.center)
                .font(SFType.serif(46))
                .tracking(6)
                .foregroundStyle(palette.inkC)
                .focused($focused)
                .submitLabel(.search)
                .padding(.horizontal, 26)
                .padding(.top, 26)
                .onSubmit {
                    store.run(text)
                    typed = true
                }
                .onChange(of: text) { v in
                    if v.isEmpty { store.results = [] }
                }

            SFWaveLine(palette: palette, progress: focused ? 1 : 0.22, height: 30, amplitude: 6)
                .padding(.horizontal, 18)
                .padding(.top, 4)
                .allowsHitTesting(false)

            if store.running {
                HStack(spacing: 8) {
                    ProgressView().tint(palette.accentC).scaleEffect(0.65)
                    Text("正在听 \(store.sourceDone)/\(store.sourceTotal) 个音源")
                        .font(SFType.sans(10, .ultraLight))
                        .tracking(1.6)
                        .foregroundStyle(palette.ink2C)
                }
                .padding(.top, 18)
            }

            GeometryReader { geo in
                let w = geo.size.width
                ZStack {
                    // 参考图里气泡是斜着散开的，不是网格
                    bubble(suggestions[0], wide: false)
                        .offset(x: -w * 0.18, y: -110)
                    bubble(suggestions[1], wide: true)
                        .offset(x: w * 0.14, y: -18)
                    bubble(suggestions[2], wide: true)
                        .offset(x: -w * 0.10, y: 86)
                    bubble(suggestions[3], wide: true)
                        .offset(x: w * 0.12, y: 186)
                    if !lib.topSearchWords(4).isEmpty {
                        bubble(lib.topSearchWords(4)[0], wide: false)
                            .offset(x: w * 0.26, y: -170)
                            .opacity(0.85)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(.bottom, 150)

            if !store.query.isEmpty {
                Text("「\(store.query)」没有找到结果")
                    .font(SFType.serif(13))
                    .foregroundStyle(palette.ink2C)
                    .padding(.bottom, 120)
            }
        }
    }

    private func bubble(_ w: String, wide: Bool) -> some View {
        SFNebulaBubble(text: w, palette: palette, wide: wide) {
            text = w
            store.run(w)
            typed = true
        }
    }

    // MARK: 结果

    private var resultList: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                if !store.query.isEmpty {
                    Text("搜索关键词：\(store.query)")
                        .font(SFType.sans(10, .ultraLight))
                        .tracking(1.8)
                        .foregroundStyle(palette.ink2C.opacity(0.7))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 2)
                }

                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("搜索结果")
                            .font(SFType.serif(34))
                            .tracking(3.0)
                            .foregroundStyle(palette.inkC)
                        Text(store.running ? "仍在继续听…" : "共 \(store.results.count) 首歌曲")
                            .font(SFType.sans(10.5, .ultraLight))
                            .tracking(1.6)
                            .foregroundStyle(palette.ink2C.opacity(0.8))
                    }
                    Spacer()
                    Button {
                        text = ""
                        store.results = []
                    } label: {
                        Text("重搜")
                            .font(SFType.sans(10, .ultraLight))
                            .tracking(2)
                            .foregroundStyle(palette.ink2C)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 24)
                .padding(.top, 14)

                // 最佳匹配：一颗球 + 标题 + 一句词，就在原地开播
                if let best = store.results.first {
                    Button {
                        engine.play(store.results, startAt: 0)
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                            SFChrome.shared.playerOpen = true
                        }
                    } label: {
                        ZStack {
                            SFMetalOrb(a: palette.accentC, b: palette.accent2C, diameter: 112, rings: true)
                                .frame(width: 190, height: 150)
                                .offset(x: -78)
                            VStack(alignment: .leading, spacing: 7) {
                                Text(best.name)
                                    .font(SFType.serif(30))
                                    .tracking(1.6)
                                    .foregroundStyle(palette.inkC)
                                    .lineLimit(2)
                                Text(best.artist.isEmpty ? "未知艺术家" : best.artist)
                                    .font(SFType.sans(11, .ultraLight))
                                    .tracking(2.0)
                                    .foregroundStyle(palette.ink2C)
                                Text("轻点，就在这里放")
                                    .font(SFType.sans(9.5, .ultraLight))
                                    .tracking(1.4)
                                    .foregroundStyle(palette.accentC.opacity(0.75))
                            }
                            .padding(.leading, 96)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(height: 170)
                        .padding(.horizontal, 10)
                    }
                    .buttonStyle(.plain)

                    Text("最 佳 匹 配")
                        .font(SFType.serif(11))
                        .tracking(3.0)
                        .foregroundStyle(palette.ink2C.opacity(0.8))
                        .padding(.horizontal, 24)
                        .padding(.top, 4)
                        .padding(.bottom, 8)
                }

                ForEach(0..<store.results.count, id: \.self) { i in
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
                    Rectangle().fill(palette.hair).frame(height: 0.5)
                }
            }
            .padding(.bottom, 150)
        }
    }
}
