import SwiftUI

// MARK: - 声场 · 主题
//
// 六套配色只换「光」的颜色，不换版式：
// 背景永远是一层会呼吸的暗光，字永远是细宋体，控件永远是浮在光上的玻璃。

struct SFPalette: Identifiable, Equatable {
    let id: String
    let name: String
    let note: String
    let night: Bool
    let bg0: UInt32
    let bg1: UInt32
    let accent: UInt32
    let accent2: UInt32
    let ink: UInt32
    let ink2: UInt32

    var inkC: Color { Color(hex: ink) }
    var ink2C: Color { Color(hex: ink2) }
    var accentC: Color { Color(hex: accent) }
    var accent2C: Color { Color(hex: accent2) }
    var bgTop: Color { Color(hex: bg0) }
    var bgBottom: Color { Color(hex: bg1) }
    var isLight: Bool { !night }

    /// 玻璃上的描边：暗色主题取白，浅色主题取墨
    var glassStroke: Color { isLight ? Color.black.opacity(0.10) : Color.white.opacity(0.14) }
    var glassFill: Color { isLight ? Color.white.opacity(0.55) : Color.white.opacity(0.045) }
    var hair: Color { isLight ? Color.black.opacity(0.10) : Color.white.opacity(0.10) }
}

enum SFThemes {
    static let all: [SFPalette] = [
        SFPalette(id: "moye", name: "暮蓝", note: "冷光 · 默认", night: true,
                  bg0: 0x04060B, bg1: 0x0A1420, accent: 0x7FE3E8, accent2: 0xC8A6FF,
                  ink: 0xEDF0F6, ink2: 0x8B95A8),
        SFPalette(id: "yezi", name: "夜紫", note: "紫雾 · 深", night: true,
                  bg0: 0x06040D, bg1: 0x150B26, accent: 0xB79CFF, accent2: 0xE86ACF,
                  ink: 0xF0ECFA, ink2: 0x9A8FB8),
        SFPalette(id: "hupo", name: "琥珀", note: "暖光 · 旧金", night: true,
                  bg0: 0x080503, bg1: 0x1B1007, accent: 0xFFC98A, accent2: 0xFF8C4B,
                  ink: 0xF7EFE4, ink2: 0xA89279),
        SFPalette(id: "jidi", name: "极地", note: "冰绿 · 极昼", night: true,
                  bg0: 0x03080A, bg1: 0x081A20, accent: 0x9FF0E4, accent2: 0x6FD1FF,
                  ink: 0xE8F5F5, ink2: 0x84A3A8),
        SFPalette(id: "xueyue", name: "血月", note: "赤霞 · 低", night: true,
                  bg0: 0x0A0405, bg1: 0x1D080C, accent: 0xFF6B6B, accent2: 0xFF3B6B,
                  ink: 0xF7E8E8, ink2: 0xA88387),
        SFPalette(id: "yuebai", name: "月白", note: "湿润的纸 · 唯一浅色", night: false,
                  bg0: 0xF6F3EC, bg1: 0xE7E2D7, accent: 0x2F6F6A, accent2: 0xB08A55,
                  ink: 0x1D1B18, ink2: 0x6E6A62)
    ]

    static func of(_ id: String) -> SFPalette {
        all.first { $0.id == id } ?? all[0]
    }
}

/// 全局外观状态：主题 + 是否看过首启。都写进 UserDefaults，重开还在。
@MainActor
final class SFChrome: ObservableObject {
    static let shared = SFChrome()

    @Published var themeID: String {
        didSet { UserDefaults.standard.set(themeID, forKey: "sf.theme") }
    }
    @Published var launchSeen: Bool {
        didSet { UserDefaults.standard.set(launchSeen, forKey: "sf.launch") }
    }
    /// 沉浸歌词：整屏只剩文字
    @Published var immersiveLyric = false
    /// 播放页是否展开
    @Published var playerOpen = false
    /// 队列是否展开
    @Published var queueOpen = false

    private init() {
        let d = UserDefaults.standard
        themeID = d.string(forKey: "sf.theme") ?? "moye"
        launchSeen = d.bool(forKey: "sf.launch")
    }

    var palette: SFPalette { SFThemes.of(themeID) }
}

// MARK: - 字

enum SFType {
    static func serif(_ size: CGFloat, _ weight: Font.Weight = .light) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
    static func sans(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }
    static func mono(_ size: CGFloat) -> Font {
        .system(size: size, weight: .regular, design: .monospaced)
    }
}

extension View {
    /// 拉开字距的极小号大写标签，例如「S E A R C H」
    func sfLabel(_ color: Color, size: CGFloat = 10) -> some View {
        self.font(SFType.sans(size, .medium))
            .tracking(size * 0.42)
            .foregroundStyle(color)
    }
    func sfHair() -> some View { self.frame(height: 0.5) }
}
