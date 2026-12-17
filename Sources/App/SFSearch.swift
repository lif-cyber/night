import SwiftUI

@MainActor
final class SFStore: ObservableObject {
    @Published var query = ""
    @Published var results: [Song] = []
    @Published var running = false
    @Published var sourceDone = 0
    @Published var sourceTotal = 1

    private var token = 0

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
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 0) {
            SFNavRow(palette: palette, route: $route)

            // 液态横线，没有输入框
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 10) {
                    TextField("", text: $text, prompt: Text("想听什么").foregroundStyle(palette.ink2C.opacity(0.55)))
                        .textFieldStyle(.plain)
                        .font(SFType.serif(30))
                        .foregroundStyle(palette.inkC)
                        .focused($focused)
                        .submitLabel(.search)
                        .onSubmit { store.run(text) }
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
                        .frame(width: focused ? 96 : 34, height: 1)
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
                        FlowWrap(spacing: 8, lineSpacing: 8) {
                            ForEach(lib.topSearchWords(10), id: \.self) { w in
                                bubble(w)
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("也可以试试").sfLabel(palette.ink2C, size: 9.5)
                    FlowWrap(spacing: 8, lineSpacing: 8) {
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
                .foregroundStyle(palette.inkC)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Capsule().fill(palette.glassFill))
                .overlay(Capsule().strokeBorder(palette.glassStroke, lineWidth: 0.5))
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

                ForEach(Array(store.results.dropFirst().enumerated()), id: \.element.id) { i, song in
                    SFSongLine(song: song, palette: palette, index: i + 1) {
                        engine.play(store.results, startAt: i + 1)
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

// MARK: - 简单流式布局（气泡换行）

struct FlowWrap: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? 320
        var x: CGFloat = 0, y: CGFloat = 0, lineH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > maxW, x > 0 {
                x = 0
                y += lineH + lineSpacing
                lineH = 0
            }
            x += s.width + spacing
            lineH = max(lineH, s.height)
        }
        return CGSize(width: maxW, height: y + lineH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, lineH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += lineH + lineSpacing
                lineH = 0
            }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            lineH = max(lineH, s.height)
        }
    }
}
