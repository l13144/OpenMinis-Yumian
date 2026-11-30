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
    static var background: Color {
        AnimeTheme.isEnabled
            ? Color(UIColor { tc in
                tc.userInterfaceStyle == .dark
                    ? UIColor(red: 0.11, green: 0.08, blue: 0.14, alpha: 1)   // 夜樱深紫
                    : UIColor(red: 1.00, green: 0.96, blue: 0.97, alpha: 1)   // 樱花粉白
            })
            : Color(UIColor.systemBackground)
    }
    static var secondaryBg: Color {
        AnimeTheme.isEnabled
            ? Color(UIColor { tc in
                tc.userInterfaceStyle == .dark
                    ? UIColor(red: 0.16, green: 0.12, blue: 0.20, alpha: 1)
                    : UIColor(red: 1.00, green: 0.91, blue: 0.94, alpha: 1)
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
                    ? UIColor(red: 0.15, green: 0.11, blue: 0.19, alpha: 1)
                    : UIColor(red: 1.00, green: 0.98, blue: 0.99, alpha: 1)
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
                    ? UIColor(red: 0.26, green: 0.19, blue: 0.32, alpha: 1)
                    : AnimeTheme.currentAccentSoft()
            })
            : Color(UIColor.tertiarySystemFill)
    }
    static var toolBg: Color {
        AnimeTheme.isEnabled
            ? Color(UIColor { tc in
                tc.userInterfaceStyle == .dark
                    ? UIColor(red: 0.15, green: 0.11, blue: 0.19, alpha: 1)
                    : UIColor(red: 0.99, green: 0.94, blue: 0.96, alpha: 1)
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
}

// MARK: - Anime Theme Manager

/// 二次元主题管理器。
///
/// - Settings → Appearance → Anime Theme 切换开关与强调色。
/// - 状态持久化在 UserDefaults（`animeThemeEnabled` / `animeThemeAccent`），
///   `ChatColors` 通过轻量的 `AnimeTheme.isEnabled` 读取，无需观察对象。
/// - `applyToWindows()` 负责全局窗口染色（按钮、链接等 UIKit 控件），
///   并广播变更通知；SwiftUI 调色板在下一次视图重建时生效（切回聊天页即可）。
@MainActor
final class AnimeTheme: ObservableObject {
    static let didChangeNotification = Notification.Name("animeTheme.didChange")
    private static let enabledKey = "animeThemeEnabled"
    private static let accentKey = "animeThemeAccent"

    static var isEnabled: Bool { UserDefaults.standard.bool(forKey: enabledKey) }

    /// 非隔离读取（可在任意线程/动态色闭包里安全调用）。
    nonisolated static func currentAccentIndex() -> Int {
        let idx = UserDefaults.standard.integer(forKey: accentKey)
        return (0..<accents.count).contains(idx) ? idx : 0
    }
    nonisolated static func currentAccent() -> UIColor { accents[currentAccentIndex()].primary }
    nonisolated static func currentAccentSoft() -> UIColor { accents[currentAccentIndex()].soft }

    /// 强调色方案：(名称, 主色, 柔色)。追加新方案即可扩展。
    static let accents: [(name: String, primary: UIColor, soft: UIColor)] = [
        ("Sakura Pink",   UIColor(red: 1.00, green: 0.49, blue: 0.70, alpha: 1),
                          UIColor(red: 1.00, green: 0.89, blue: 0.93, alpha: 1)),
        ("Lavender",      UIColor(red: 0.66, green: 0.55, blue: 0.98, alpha: 1),
                          UIColor(red: 0.93, green: 0.91, blue: 1.00, alpha: 1)),
        ("Mint Soda",     UIColor(red: 0.36, green: 0.72, blue: 0.61, alpha: 1),
                          UIColor(red: 0.87, green: 0.96, blue: 0.91, alpha: 1)),
        ("Cream Peach",   UIColor(red: 1.00, green: 0.64, blue: 0.42, alpha: 1),
                          UIColor(red: 1.00, green: 0.92, blue: 0.86, alpha: 1)),
    ]

    @Published var enabled: Bool {
        didSet { UserDefaults.standard.set(enabled, forKey: enabledKey) }
    }
    @Published var accentIndex: Int {
        didSet { UserDefaults.standard.set(accentIndex, forKey: accentKey) }
    }

    private init() {
        enabled = UserDefaults.standard.bool(forKey: enabledKey)
        let idx = UserDefaults.standard.integer(forKey: accentKey)
        accentIndex = (0..<AnimeTheme.accents.count).contains(idx) ? idx : 0
    }

    var accent: UIColor { Self.accents[accentIndex].primary }
    var accentSoft: UIColor { Self.accents[accentIndex].soft }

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
