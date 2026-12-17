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

    /// route ↔ 分页下标，两个方向都能走
    private var pageIndex: Binding<Int> {
        Binding(
            get: {
                switch route {
                case .home: return 0
                case .search: return 1
                case .library, .playlist: return 2
                case .me: return 3
                }
            },
            set: { i in
                let target: SFRoute
                switch i {
                case 1: target = .search
                case 2: target = .library
                case 3: target = .me
                default: target = .home
                }
                if target != route { route = target }
            }
        )
    }

    var body: some View {
        ZStack {
            SFBackdrop(palette: p, energy: engine.isPlaying ? 1 : 0.35)

            // 内容层：一次只有一个页面，左右拨动翻页，带阻尼
            TabView(selection: pageIndex) {
                SFHomeView(palette: p, route: $route, store: store).tag(0)
                SFSearchView(palette: p, route: $route, store: store).tag(1)
                SFLibraryView(palette: p, route: $route, store: store).tag(2)
                SFMeView(palette: p, route: $route, store: store).tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut(duration: 0.3), value: chrome.themeID)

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

            // 歌单详情：一整层盖上来的页面
            if case .playlist(let pid) = route {
                ZStack {
                    SFBackdrop(palette: p, energy: 0.35)
                    SFPlaylistView(palette: p, route: $route, playlistID: pid)
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
                .zIndex(2)
            }

            // 播放页
            if chrome.playerOpen {
                SFPlayerView(palette: p)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(3)
            }

            // 队列
            if chrome.queueOpen {
                SFQueueView(palette: p)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(4)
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
        .onOpenURL { url in
            // 锁屏实时活动 / 桌面组件的控制链接：night://toggle|next|prev|player
            guard url.scheme == "night" else { return }
            switch url.host {
            case "toggle":
                if MusicEngine.shared.current == nil {
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                        chrome.playerOpen = true
                    }
                } else {
                    MusicEngine.shared.toggle()
                }
            case "next": MusicEngine.shared.next()
            case "prev": MusicEngine.shared.previous()
            case "player":
                withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                    chrome.playerOpen = true
                }
            default: break
            }
        }
    }
}

// MARK: - 顶部导航
//
// 不是一个 tab bar：只有四个词，字距拉开，选中的那个亮着、旁边一颗呼吸的微光点。
// 没有底框、没有下划线、没有图标 —— 它更像书页上的页码，不像控件。

struct SFPageRail: View {
    var index: Int
    var count: Int
    var palette: SFPalette
    var onPick: (Int) -> Void

    var body: some View {
        HStack(spacing: 7) {
            ForEach(0..<count, id: \.self) { i in
                let on = i == index
                Capsule()
                    .fill(on ? palette.accentC : palette.ink2C.opacity(0.28))
                    .frame(width: on ? 18 : 7, height: 1.6)
                    .shadow(color: palette.accentC.opacity(on ? 0.8 : 0), radius: 5)
                    .frame(height: 22)
                    .contentShape(Rectangle())
                    .onTapGesture { onPick(i) }
                    .animation(.spring(response: 0.35, dampingFraction: 0.85), value: index)
            }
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
