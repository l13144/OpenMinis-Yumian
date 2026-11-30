//
//  ChatColors.swift
//  Minis - chat page (AIChatView)
//
//  ChatColors: the chat UI's color palette (system colors, light / dark).
//
//  Anime theme: when `AnimeTheme` is enabled (Settings → Appearance →
//  Anime Theme), every palette entry switches to a kawaii pastel palette
//  (sakura pink by default, with lavender / mint accent variants). The
//  switch is zero-cost when the theme is off — the original system colors
//  are returned unchanged.
//
//  Map of the AIChatView files: AIChatView/AIChatView.swift.
//

import AVFoundation
import AVKit
import Combine
import GameController
import PhotosUI
import QuickLook
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import WebKit

// MARK: - Color Palette (clean light theme / anime theme)

enum ChatColors {
    private static var skin: AnimeSkin { AnimeTheme.currentSkin() }

    static var background: Color {
        AnimeTheme.isEnabled
            ? Color(UIColor { tc in
                tc.userInterfaceStyle == .dark
                    ? skin.darkBackground
                    : skin.lightBackground
            })
            : Color(UIColor.systemBackground)
    }
    static var secondaryBg: Color {
        AnimeTheme.isEnabled
            ? Color(UIColor { tc in
                tc.userInterfaceStyle == .dark
                    ? skin.darkSecondaryBg
                    : skin.lightSecondaryBg
            })
            : Color(UIColor.secondarySystemBackground)
    }
    static var inputIconBg: Color { secondaryBg }
    static var inputIconBorder: Color {
        AnimeTheme.isEnabled
            ? Color(AnimeTheme.currentAccentSoft().withAlphaComponent(0.6))
            : Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 0.35, alpha: 1) : UIColor(white: 0, alpha: 0) })
    }
    static var inputBg: Color {
        AnimeTheme.isEnabled
            ? Color(UIColor { tc in
                tc.userInterfaceStyle == .dark
                    ? skin.darkInputBg
                    : skin.lightInputBg
            })
            : Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 0.12, alpha: 1) : .white })
    }
    static var inputBorder: Color {
        AnimeTheme.isEnabled
            ? Color(AnimeTheme.currentAccentSoft())
            : Color(UIColor.separator)
    }
    static var primaryText: Color { Color(UIColor.label) }
    static var secondaryText: Color { Color(UIColor.secondaryLabel) }
    static var tertiaryText: Color { Color(UIColor.tertiaryLabel) }
    static var userBubble: Color {
        AnimeTheme.isEnabled
            ? Color(UIColor { tc in
                tc.userInterfaceStyle == .dark
                    ? skin.darkUserBubble
                    : AnimeTheme.currentAccentSoft()
            })
            : Color(UIColor.tertiarySystemFill)
    }
    static var toolBg: Color {
        AnimeTheme.isEnabled
            ? Color(UIColor { tc in
                tc.userInterfaceStyle == .dark
                    ? skin.darkInputBg
                    : skin.lightToolBg
            })
            : Color(UIColor.tertiarySystemGroupedBackground)
    }
    static var toolBorder: Color {
        AnimeTheme.isEnabled
            ? Color(AnimeTheme.currentAccentSoft()).opacity(0.6)
            : Color(UIColor.separator).opacity(0.5)
    }
    static var accent: Color {
        AnimeTheme.isEnabled ? Color(AnimeTheme.currentAccent()) : Color(UIColor.label)
    }
    static var sendButton: Color {
        AnimeTheme.isEnabled ? Color(AnimeTheme.currentAccent()) : Color(UIColor.label)
    }
    static var sendButtonDisabled: Color { Color(UIColor.quaternaryLabel) }

    /// 聊天背景壁纸：主题开启且壁纸开关打开时返回樱花壁纸图。
    /// 供 AIChatView 的背景层叠加（低透明度，不影响可读性）。
    static var wallpaper: UIImage? {
        guard AnimeTheme.isEnabled, AnimeTheme.wallpaperEnabled else { return nil }
        return UIImage(named: "AnimeWallpaper")
    }
}

/// 二次元背景壁纸视图：铺在聊天界面最底层，浅色模式较明显、深色模式减弱。
struct AnimeWallpaperBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        if let img = ChatColors.wallpaper {
            Image(uiImage: img)
                .resizable()
                .scaledToFill()
                .opacity(scheme == .dark ? 0.22 : 0.45)
                .clipped()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

// MARK: - Anime Skin

/// 一套完整的二次元皮肤：明/暗两套表面色 + 强调色。
/// 新增皮肤只需在 `AnimeTheme.skins` 里追加一个实例。
struct AnimeSkin {
    let name: String
    let emoji: String
    // 强调色
    let accent: UIColor
    let accentSoft: UIColor
    // 浅色模式表面
    let lightBackground: UIColor
    let lightSecondaryBg: UIColor
    let lightInputBg: UIColor
    let lightToolBg: UIColor
    // 深色模式表面
    let darkBackground: UIColor
    let darkSecondaryBg: UIColor
    let darkInputBg: UIColor
    let darkUserBubble: UIColor
}

// MARK: - Anime Theme Manager

// 持久化键（文件级常量，方便非隔离上下文直接访问）。
private let animeEnabledKey = "animeThemeEnabled"
private let animeSkinKey = "animeThemeSkin"
private let animeWallpaperKey = "animeThemeWallpaper"

/// 二次元主题管理器（皮肤库版）。
///
/// - Settings → Appearance → Anime Theme 切换开关与皮肤。
/// - 状态持久化在 UserDefaults（`animeThemeEnabled` / `animeThemeSkin`），
///   `ChatColors` 通过轻量的 `AnimeTheme.isEnabled` 读取，无需观察对象。
/// - `applyToWindows()` 负责全局窗口染色（按钮、链接等 UIKit 控件），
///   并广播变更通知；SwiftUI 调色板在下一次视图重建时生效（切回聊天页即可）。
@MainActor
final class AnimeTheme: ObservableObject {
    static let didChangeNotification = Notification.Name("animeTheme.didChange")
    static let shared = AnimeTheme()

    nonisolated static var isEnabled: Bool { UserDefaults.standard.bool(forKey: animeEnabledKey) }

    /// 非隔离读取（可在任意线程/动态色闭包里安全调用）。
    nonisolated static func currentSkinIndex() -> Int {
        let idx = UserDefaults.standard.integer(forKey: animeSkinKey)
        return (0..<skins.count).contains(idx) ? idx : 0
    }
    nonisolated static func currentSkin() -> AnimeSkin { skins[currentSkinIndex()] }
    nonisolated static func currentAccent() -> UIColor { currentSkin().accent }
    nonisolated static func currentAccentSoft() -> UIColor { currentSkin().accentSoft }

    /// 皮肤库：8 套完整主题（明/暗双色板 + 强调色）。追加新实例即可扩展。
    nonisolated static let skins: [AnimeSkin] = [
        // 🌸 樱花粉 — 经典萌系粉白 / 夜樱深紫
        AnimeSkin(
            name: "Sakura", emoji: "🌸",
            accent: UIColor(red: 1.00, green: 0.49, blue: 0.70, alpha: 1),
            accentSoft: UIColor(red: 1.00, green: 0.89, blue: 0.93, alpha: 1),
            lightBackground: UIColor(red: 1.00, green: 0.96, blue: 0.97, alpha: 1),
            lightSecondaryBg: UIColor(red: 1.00, green: 0.91, blue: 0.94, alpha: 1),
            lightInputBg: UIColor(red: 1.00, green: 0.98, blue: 0.99, alpha: 1),
            lightToolBg: UIColor(red: 0.99, green: 0.94, blue: 0.96, alpha: 1),
            darkBackground: UIColor(red: 0.11, green: 0.08, blue: 0.14, alpha: 1),
            darkSecondaryBg: UIColor(red: 0.16, green: 0.12, blue: 0.20, alpha: 1),
            darkInputBg: UIColor(red: 0.15, green: 0.11, blue: 0.19, alpha: 1),
            darkUserBubble: UIColor(red: 0.26, green: 0.19, blue: 0.32, alpha: 1)),
        // 🌌 星夜 — 蓝紫星空 / 深夜星云
        AnimeSkin(
            name: "Yozora Star", emoji: "🌌",
            accent: UIColor(red: 0.55, green: 0.48, blue: 0.97, alpha: 1),
            accentSoft: UIColor(red: 0.90, green: 0.89, blue: 1.00, alpha: 1),
            lightBackground: UIColor(red: 0.96, green: 0.96, blue: 1.00, alpha: 1),
            lightSecondaryBg: UIColor(red: 0.92, green: 0.92, blue: 0.99, alpha: 1),
            lightInputBg: UIColor(red: 0.97, green: 0.97, blue: 1.00, alpha: 1),
            lightToolBg: UIColor(red: 0.94, green: 0.94, blue: 0.99, alpha: 1),
            darkBackground: UIColor(red: 0.07, green: 0.08, blue: 0.17, alpha: 1),
            darkSecondaryBg: UIColor(red: 0.11, green: 0.13, blue: 0.25, alpha: 1),
            darkInputBg: UIColor(red: 0.10, green: 0.12, blue: 0.23, alpha: 1),
            darkUserBubble: UIColor(red: 0.19, green: 0.21, blue: 0.38, alpha: 1)),
        // 🍓 草莓牛奶 — 奶白草莓红 / 深夜莓果
        AnimeSkin(
            name: "Strawberry Milk", emoji: "🍓",
            accent: UIColor(red: 0.94, green: 0.36, blue: 0.47, alpha: 1),
            accentSoft: UIColor(red: 1.00, green: 0.90, blue: 0.92, alpha: 1),
            lightBackground: UIColor(red: 1.00, green: 0.95, blue: 0.96, alpha: 1),
            lightSecondaryBg: UIColor(red: 1.00, green: 0.90, blue: 0.91, alpha: 1),
            lightInputBg: UIColor(red: 1.00, green: 0.97, blue: 0.97, alpha: 1),
            lightToolBg: UIColor(red: 1.00, green: 0.93, blue: 0.94, alpha: 1),
            darkBackground: UIColor(red: 0.12, green: 0.07, blue: 0.09, alpha: 1),
            darkSecondaryBg: UIColor(red: 0.18, green: 0.11, blue: 0.13, alpha: 1),
            darkInputBg: UIColor(red: 0.17, green: 0.10, blue: 0.12, alpha: 1),
            darkUserBubble: UIColor(red: 0.29, green: 0.17, blue: 0.20, alpha: 1)),
        // 🍃 薄荷苏打 — 清爽薄荷绿 / 深林苔绿
        AnimeSkin(
            name: "Mint Soda", emoji: "🍃",
            accent: UIColor(red: 0.36, green: 0.72, blue: 0.61, alpha: 1),
            accentSoft: UIColor(red: 0.87, green: 0.96, blue: 0.91, alpha: 1),
            lightBackground: UIColor(red: 0.95, green: 0.99, blue: 0.97, alpha: 1),
            lightSecondaryBg: UIColor(red: 0.89, green: 0.97, blue: 0.93, alpha: 1),
            lightInputBg: UIColor(red: 0.96, green: 0.99, blue: 0.98, alpha: 1),
            lightToolBg: UIColor(red: 0.92, green: 0.98, blue: 0.95, alpha: 1),
            darkBackground: UIColor(red: 0.06, green: 0.13, blue: 0.11, alpha: 1),
            darkSecondaryBg: UIColor(red: 0.10, green: 0.19, blue: 0.16, alpha: 1),
            darkInputBg: UIColor(red: 0.09, green: 0.18, blue: 0.15, alpha: 1),
            darkUserBubble: UIColor(red: 0.16, green: 0.28, blue: 0.24, alpha: 1)),
        // 🍑 蜜桃奶油 — 暖调蜜桃橙 / 烤布蕾深棕
        AnimeSkin(
            name: "Cream Peach", emoji: "🍑",
            accent: UIColor(red: 1.00, green: 0.64, blue: 0.42, alpha: 1),
            accentSoft: UIColor(red: 1.00, green: 0.92, blue: 0.86, alpha: 1),
            lightBackground: UIColor(red: 1.00, green: 0.97, blue: 0.94, alpha: 1),
            lightSecondaryBg: UIColor(red: 1.00, green: 0.93, blue: 0.88, alpha: 1),
            lightInputBg: UIColor(red: 1.00, green: 0.98, blue: 0.96, alpha: 1),
            lightToolBg: UIColor(red: 1.00, green: 0.94, blue: 0.90, alpha: 1),
            darkBackground: UIColor(red: 0.14, green: 0.10, blue: 0.07, alpha: 1),
            darkSecondaryBg: UIColor(red: 0.20, green: 0.15, blue: 0.11, alpha: 1),
            darkInputBg: UIColor(red: 0.19, green: 0.14, blue: 0.10, alpha: 1),
            darkUserBubble: UIColor(red: 0.32, green: 0.24, blue: 0.17, alpha: 1)),
        // 💜 藤紫 — 柔雾藤紫 / 暗夜堇
        AnimeSkin(
            name: "Lavender", emoji: "💜",
            accent: UIColor(red: 0.66, green: 0.55, blue: 0.98, alpha: 1),
            accentSoft: UIColor(red: 0.93, green: 0.91, blue: 1.00, alpha: 1),
            lightBackground: UIColor(red: 0.97, green: 0.96, blue: 1.00, alpha: 1),
            lightSecondaryBg: UIColor(red: 0.94, green: 0.92, blue: 0.99, alpha: 1),
            lightInputBg: UIColor(red: 0.98, green: 0.97, blue: 1.00, alpha: 1),
            lightToolBg: UIColor(red: 0.96, green: 0.94, blue: 1.00, alpha: 1),
            darkBackground: UIColor(red: 0.09, green: 0.07, blue: 0.15, alpha: 1),
            darkSecondaryBg: UIColor(red: 0.14, green: 0.11, blue: 0.21, alpha: 1),
            darkInputBg: UIColor(red: 0.13, green: 0.10, blue: 0.20, alpha: 1),
            darkUserBubble: UIColor(red: 0.22, green: 0.18, blue: 0.32, alpha: 1)),
        // ⚡ 电子霓虹 — 冰晶浅蓝 / 赛博深空
        AnimeSkin(
            name: "Cyber Neon", emoji: "⚡",
            accent: UIColor(red: 0.13, green: 0.83, blue: 0.93, alpha: 1),
            accentSoft: UIColor(red: 0.82, green: 0.96, blue: 0.98, alpha: 1),
            lightBackground: UIColor(red: 0.93, green: 0.97, blue: 0.98, alpha: 1),
            lightSecondaryBg: UIColor(red: 0.86, green: 0.94, blue: 0.96, alpha: 1),
            lightInputBg: UIColor(red: 0.94, green: 0.98, blue: 0.99, alpha: 1),
            lightToolBg: UIColor(red: 0.90, green: 0.96, blue: 0.97, alpha: 1),
            darkBackground: UIColor(red: 0.05, green: 0.06, blue: 0.11, alpha: 1),
            darkSecondaryBg: UIColor(red: 0.08, green: 0.10, blue: 0.17, alpha: 1),
            darkInputBg: UIColor(red: 0.07, green: 0.09, blue: 0.16, alpha: 1),
            darkUserBubble: UIColor(red: 0.11, green: 0.17, blue: 0.28, alpha: 1)),
        // 🌊 海洋人鱼 — 浅海蓝绿 / 深海幽蓝
        AnimeSkin(
            name: "Ocean Mermaid", emoji: "🌊",
            accent: UIColor(red: 0.23, green: 0.66, blue: 0.88, alpha: 1),
            accentSoft: UIColor(red: 0.85, green: 0.93, blue: 0.99, alpha: 1),
            lightBackground: UIColor(red: 0.94, green: 0.97, blue: 1.00, alpha: 1),
            lightSecondaryBg: UIColor(red: 0.88, green: 0.94, blue: 0.99, alpha: 1),
            lightInputBg: UIColor(red: 0.96, green: 0.98, blue: 1.00, alpha: 1),
            lightToolBg: UIColor(red: 0.92, green: 0.96, blue: 0.99, alpha: 1),
            darkBackground: UIColor(red: 0.06, green: 0.10, blue: 0.15, alpha: 1),
            darkSecondaryBg: UIColor(red: 0.10, green: 0.15, blue: 0.22, alpha: 1),
            darkInputBg: UIColor(red: 0.09, green: 0.14, blue: 0.20, alpha: 1),
            darkUserBubble: UIColor(red: 0.15, green: 0.23, blue: 0.32, alpha: 1)),
    ]

    @Published var enabled: Bool {
        didSet { UserDefaults.standard.set(enabled, forKey: animeEnabledKey) }
    }
    @Published var skinIndex: Int {
        didSet { UserDefaults.standard.set(skinIndex, forKey: animeSkinKey) }
    }
    @Published var wallpaperEnabled: Bool {
        didSet { UserDefaults.standard.set(wallpaperEnabled, forKey: animeWallpaperKey) }
    }

    private init() {
        enabled = UserDefaults.standard.bool(forKey: animeEnabledKey)
        let idx = UserDefaults.standard.integer(forKey: animeSkinKey)
        skinIndex = (0..<AnimeTheme.skins.count).contains(idx) ? idx : 0
        wallpaperEnabled = AnimeTheme.wallpaperEnabledDefault
    }

    nonisolated static var wallpaperEnabledDefault: Bool {
        UserDefaults.standard.object(forKey: animeWallpaperKey) == nil
            ? true
            : UserDefaults.standard.bool(forKey: animeWallpaperKey)
    }
    /// 非隔离读取壁纸开关（ChatColors 的动态色闭包/背景视图可安全调用）。
    nonisolated static var wallpaperEnabled: Bool { wallpaperEnabledDefault }

    var skin: AnimeSkin { Self.skins[skinIndex] }
    var accent: UIColor { skin.accent }
    var accentSoft: UIColor { skin.accentSoft }

    /// 素材（Assets.xcassets：AnimeAvatar / AnimeWallpaper）。
    var avatarImage: UIImage? { UIImage(named: "AnimeAvatar") }
    var wallpaperImage: UIImage? { UIImage(named: "AnimeWallpaper") }

    /// 全局窗口染色 + 广播变更。在设置页开关变化时调用。
    func applyToWindows() {
        let tint: UIColor? = Self.isEnabled ? accent : nil
        for scene in UIApplication.shared.connectedScenes {
            (scene as? UIWindowScene)?.windows.forEach { $0.tintColor = tint }
        }
        NotificationCenter.default.post(name: Self.didChangeNotification, object: nil)
    }
}
