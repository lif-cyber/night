import SwiftUI
import UIKit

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
//
// 未来感有一半来自字：中文标题必须是真宋体的细字（STSongti-SC-Light），
// 不能用 system serif —— CJK 上 system serif 会掉回黑体，一下就变土。
// 英文与数字走 Avenir Next Ultra Light，字距拉开，像仪表盘。

enum SFType {
    /// 内嵌的思源宋体（PostScript 名）。动态歌名也不会缺字。
    private static let bundledSerif = "NotoSerifSC-Light"

    /// iOS 自带但可能按需下载的宋体，作为第二道回退
    private static let systemSerifCandidates = [
        "STSongti-SC-Light", "STSongti-SC-Regular",
        "SongtiSC-Light", "SongtiSC-Regular"
    ]

    private static let resolvedSerif: String? = {
        if UIFont(name: bundledSerif, size: 12) != nil { return bundledSerif }
        for n in systemSerifCandidates where UIFont(name: n, size: 12) != nil { return n }
        return nil
    }()

    /// 中文标题：细宋。所有字重都用同一支细宋，靠透明度/字号拉开层次。
    static func serif(_ size: CGFloat, _ weight: Font.Weight = .light) -> Font {
        if let name = resolvedSerif {
            return .custom(name, size: size)
        }
        // 最后兜底：系统 serif（中文可能回退黑体，但不至于崩）
        return .system(size: size, weight: .light, design: .serif)
    }

    /// 中文正文：细黑（苹方超细），不用 Regular，Regular 在暗底上会糊成一团灰
    static func sans(_ size: CGFloat, _ weight: Font.Weight = .light) -> Font {
        let name: String
        switch weight {
        case .ultraLight, .thin, .light: name = "PingFangSC-Ultralight"
        case .medium: name = "PingFangSC-Thin"
        case .semibold, .bold, .heavy, .black: name = "PingFangSC-Regular"
        default: name = "PingFangSC-Ultralight"
        }
        return .custom(name, size: size)
    }

    /// 数字与英文小标：Avenir Next Ultra Light，等宽数字
    static func mono(_ size: CGFloat) -> Font {
        .custom("AvenirNext-UltraLight", size: size)
    }

    /// 英文展示字：极细 + 大字号
    static func en(_ size: CGFloat, _ weight: Font.Weight = .ultraLight) -> Font {
        let name = (weight == .light || weight == .ultraLight || weight == .thin)
            ? "AvenirNext-UltraLight" : "AvenirNext-Regular"
        return .custom(name, size: size)
    }
}

enum SFColor {
    /// 跨版本颜色混合（t=0 取 a，t=1 取 b）
    static func blend(_ a: Color, _ b: Color, t: CGFloat) -> Color {
        let ua = UIColor(a), ub = UIColor(b)
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        ua.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        ub.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let k = max(0, min(1, t))
        return Color(red: Double(r1 + (r2 - r1) * k),
                     green: Double(g1 + (g2 - g1) * k),
                     blue: Double(b1 + (b2 - b1) * k),
                     opacity: Double(a1 + (a2 - a1) * k))
    }
}

extension View {
    /// 液态玻璃：iOS 26 用系统 Liquid Glass，旧系统降级为材质+描边。
    /// 只负责「底」，高光/描边可继续用 overlay 叠加。
    @ViewBuilder
    func nightGlass(cornerRadius: CGFloat = 999,
                    tint: Color = Color.white.opacity(0.06)) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(
                Glass.regular.tint(tint).interactive(),
                in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            )
        } else {
            self.background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(tint)
                    )
            }
        }
    }

    /// 拉开字距的极小号标签，例如「S E A R C H」
    func sfLabel(_ color: Color, size: CGFloat = 10) -> some View {
        self.font(SFType.mono(size))
            .tracking(size * 0.62)
            .foregroundStyle(color)
    }
    /// 中文小标：比英文更紧一点，否则会散
    func sfCNLabel(_ color: Color, size: CGFloat = 10) -> some View {
        self.font(SFType.sans(size, .ultraLight))
            .tracking(size * 0.30)
            .foregroundStyle(color)
    }
    func sfHair() -> some View { self.frame(height: 0.5) }
}
