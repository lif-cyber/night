import SwiftUI

@main
struct SoundfieldApp: App {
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
        .onChange(of: chrome.themeID) { _ in
            SFChrome.shared.objectWillChange.send()
        }
    }
}

// MARK: - 顶部导航（四条极细的线，不是 tab bar）

struct SFNavRow: View {
    var palette: SFPalette
    @Binding var route: SFRoute

    private let items: [(String, String, SFRoute)] = [
        ("TODAY", "今日", .home),
        ("SEARCH", "搜索", .search),
        ("LIBRARY", "曲库", .library),
        ("MINE", "我的", .me)
    ]

    var body: some View {
        HStack(spacing: 18) {
            ForEach(items, id: \.0) { item in
                let active = isActive(item.2)
                Button {
                    withAnimation(.easeInOut(duration: 0.28)) { route = item.2 }
                } label: {
                    VStack(spacing: 4) {
                        Text(item.1)
                            .font(SFType.serif(12.5, active ? .regular : .light))
                            .foregroundStyle(active ? palette.inkC : palette.ink2C.opacity(0.75))
                        Rectangle()
                            .fill(active ? palette.accentC : Color.clear)
                            .frame(width: active ? 14 : 0, height: 1)
                            .shadow(color: palette.accentC, radius: active ? 4 : 0)
                    }
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 22)
        .padding(.top, 6)
        .padding(.bottom, 2)
    }

    private func isActive(_ r: SFRoute) -> Bool {
        if case .playlist = route { return r == .library }
        return r == route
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

            SFSoundField(accent: palette.accentC, accent2: palette.accent2C,
                         playing: true, level: 0.5)
                .scaleEffect(grow)
                .frame(width: 420, height: 420)
                .blur(radius: 1)
                .opacity(textIn ? 1 : 0.4)

            VStack(spacing: 18) {
                Text("声 场")
                    .font(SFType.serif(38))
                    .tracking(10)
                    .foregroundStyle(palette.inkC)
                Text("声音，本来就有形状")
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
