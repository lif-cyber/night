import SwiftUI

@main
struct NightApp: App {
    var body: some Scene {
        WindowGroup {
            SFRoot()
        }
    }
}

enum SFRoute: Equatable {
    case home
    case search
    case library
    case me
    case playlist(String)
}

struct SFRoot: View {
    @ObservedObject private var chrome = SFChrome.shared
    @ObservedObject private var engine = MusicEngine.shared
    @StateObject private var store = SFStore()

    @State private var route: SFRoute = .home
    @State private var showLaunch: Bool = !SFChrome.shared.launchSeen

    private var p: SFPalette { chrome.palette }

    var body: some View {
        ZStack {
            SFBackdrop(palette: p, energy: engine.isPlaying ? 1 : 0.35)

            Group {
                switch route {
                case .home:
                    SFHomeView(palette: p, route: $route, store: store)
                case .search:
                    SFSearchView(palette: p, route: $route, store: store)
                case .library:
                    SFLibraryView(palette: p, route: $route, store: store)
                case .me:
                    SFMeView(palette: p, route: $route, store: store)
                case .playlist(let id):
                    SFPlaylistView(palette: p, route: $route, playlistID: id)
                }
            }
            .transition(.opacity)

            // 底部胶囊：全局唯一常驻控件
            VStack {
                Spacer()
                SFCapsule(palette: p,
                          onOpen: { withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) { chrome.playerOpen = true } },
                          onLyric: { withAnimation(.easeInOut(duration: 0.35)) { chrome.playerOpen = true; chrome.immersiveLyric = true } })
                    .padding(.horizontal, 18)
                    .padding(.bottom, 10)
            }
            .ignoresSafeArea(.keyboard)

            // 播放页
            if chrome.playerOpen {
                SFPlayerView(palette: p)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(2)
            }

            // 队列
            if chrome.queueOpen {
                SFQueueView(palette: p)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(3)
            }

            // 首启
            if showLaunch {
                SFLaunchView(palette: p) {
                    withAnimation(.easeInOut(duration: 0.6)) { showLaunch = false }
                    SFChrome.shared.launchSeen = true
                }
                .transition(.opacity)
                .zIndex(5)
            }
        }
        .tint(p.accentC)
        .preferredColorScheme(p.isLight ? .light : .dark)
        .task {
            // 首启自动收起
            if showLaunch {
                try? await Task.sleep(nanoseconds: 3_600_000_000)
                await MainActor.run {
                    withAnimation(.easeInOut(duration: 0.6)) { showLaunch = false }
                    SFChrome.shared.launchSeen = true
                }
            }
        }
    }
}

// MARK: - 顶部导航
//
// 不是一个 tab bar：只有四个词，字距拉开，选中的那个亮着、旁边一颗呼吸的微光点。
// 没有底框、没有下划线、没有图标 —— 它更像书页上的页码，不像控件。

struct SFNavRow: View {
    var palette: SFPalette
    @Binding var route: SFRoute

    private let items: [(String, SFRoute)] = [
        ("今日", .home),
        ("搜索", .search),
        ("曲库", .library),
        ("我的", .me)
    ]

    var body: some View {
        HStack(spacing: 26) {
            ForEach(0..<items.count, id: \.self) { idx in
                let item = items[idx]
                let active = isActive(item.1)
                Button {
                    withAnimation(.easeInOut(duration: 0.30)) { route = item.1 }
                } label: {
                    HStack(alignment: .center, spacing: 5) {
                        Text(item.0)
                            .font(SFType.sans(11.5, active ? .medium : .ultraLight))
                            .tracking(2.6)
                            .foregroundStyle(active ? palette.inkC : palette.ink2C.opacity(0.42))
                        Circle()
                            .fill(palette.accentC)
                            .frame(width: active ? 3 : 0, height: active ? 3 : 0)
                            .shadow(color: palette.accentC.opacity(0.9), radius: active ? 5 : 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 22)
        .padding(.top, 4)
        .padding(.bottom, 2)
    }

    private func isActive(_ r: SFRoute) -> Bool {
        switch (route, r) {
        case (.home, .home), (.search, .search), (.library, .library), (.me, .me): return true
        case (.playlist, .library): return true
        default: return false
        }
    }
}

// MARK: - 首启

struct SFLaunchView: View {
    var palette: SFPalette
    var done: () -> Void

    @State private var grow: CGFloat = 0.45
    @State private var textIn = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [palette.bgTop, palette.bgBottom],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()

            SFConverge(palette: palette)
                .scaleEffect(grow)
                .frame(width: 460, height: 460)
                .blur(radius: 0.6)
                .opacity(textIn ? 1 : 0.75)

            VStack(spacing: 18) {
                Text("N I G H T")
                    .font(SFType.serif(34))
                    .tracking(8)
                    .foregroundStyle(palette.inkC)
                Text("sound, given shape")
                    .font(SFType.serif(13))
                    .tracking(4)
                    .foregroundStyle(palette.ink2C)
            }
            .offset(y: 168)
            .opacity(textIn ? 1 : 0)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: done)
        .onAppear {
            withAnimation(.easeOut(duration: 1.6)) { grow = 1.0 }
            withAnimation(.easeIn(duration: 1.0).delay(0.7)) { textIn = true }
        }
    }
}
