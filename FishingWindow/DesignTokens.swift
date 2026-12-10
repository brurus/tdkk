import SwiftUI

// MARK: - 设计 Token（iOS 27 · Liquid Glass 语义层）
// 颜色通过动态 UIColor 随深浅模式切换；玻璃材质由系统接管，此处只定义语义色。
enum Token {
    // 间距
    enum Space {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 22
    }

    // 圆角
    enum Radius {
        static let card: CGFloat = 22
        static let tile: CGFloat = 16
        static let chip: CGFloat = 14
        static let pill: CGFloat = 10
    }

    // 语义色（浅/深自适应）
    // 文字三级：紫墨家族（带紫色色温的中性色），与主色同族
    // ink=标题与数据主体 / sub=正文与说明 / faint=刻度、脚注等最弱层
    static let ink = Color(uiColor: UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.96, green: 0.95, blue: 0.98, alpha: 1)   // #F5F2FA 柔白
            : UIColor(red: 0.08, green: 0.06, blue: 0.12, alpha: 1)   // #14101F 紫墨
    })
    static let sub = Color(uiColor: UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.66, green: 0.63, blue: 0.74, alpha: 1)   // #A8A0BC
            : UIColor(red: 0.37, green: 0.34, blue: 0.44, alpha: 1)   // #5D5670
    })
    static let faint = Color(uiColor: UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.38, green: 0.35, blue: 0.46, alpha: 1)   // #615A75
            : UIColor(red: 0.62, green: 0.59, blue: 0.70, alpha: 1)   // #9E96B3
    })
    // 主色：紫罗兰（无青无绿），白底用深紫、黑底用亮藤紫
    static let accent = Color(uiColor: UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.65, green: 0.55, blue: 0.98, alpha: 1)
            : UIColor(red: 0.31, green: 0.24, blue: 0.58, alpha: 1)
    })

    // 主色渐变：藤紫 → 深靛，用于曲线、箭头等焦点元素
    static let accentGradient = LinearGradient(
        colors: [
            Color(uiColor: UIColor { t in
                t.userInterfaceStyle == .dark
                    ? UIColor(red: 0.72, green: 0.61, blue: 1.00, alpha: 1)
                    : UIColor(red: 0.43, green: 0.31, blue: 0.76, alpha: 1)
            }),
            Color(uiColor: UIColor { t in
                t.userInterfaceStyle == .dark
                    ? UIColor(red: 0.36, green: 0.25, blue: 0.72, alpha: 1)
                    : UIColor(red: 0.20, green: 0.13, blue: 0.42, alpha: 1)
            })
        ],
        startPoint: .topLeading, endPoint: .bottomTrailing)
    static let surface = Color(uiColor: UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.12, green: 0.13, blue: 0.14, alpha: 0.72)
            : UIColor.white.withAlphaComponent(0.72)
    })

    // 等级语义：颜色 + 文案 + 图标，全 App 统一
    enum Level: String {
        case gold, good, ok, bad

        init(score: Int) {
            if score >= 78 { self = .gold }
            else if score >= 62 { self = .good }
            else if score >= 45 { self = .ok }
            else { self = .bad }
        }

        var text: String {
            switch self {
            case .gold: return "黄金窗口"
            case .good: return "开口期"
            case .ok: return "轻口/一般"
            case .bad: return "垃圾时间"
            }
        }

        var symbol: String {
            switch self {
            case .gold: return "sparkles"
            case .good: return "hand.thumbsup.fill"
            case .ok: return "minus.circle.fill"
            case .bad: return "xmark.circle.fill"
            }
        }

        // 动态色：深色模式提亮，浅色模式压暗，保证对比度；蓝金灰红四色语义
        var color: Color {
            switch self {
            case .gold:
                return Color(uiColor: UIColor { t in
                    t.userInterfaceStyle == .dark
                        ? UIColor(red: 0.96, green: 0.76, blue: 0.36, alpha: 1)
                        : UIColor(red: 0.66, green: 0.42, blue: 0.05, alpha: 1)
                })
            case .good:
                return Color(uiColor: UIColor { t in
                    t.userInterfaceStyle == .dark
                        ? UIColor(red: 0.64, green: 0.55, blue: 0.95, alpha: 1)
                        : UIColor(red: 0.30, green: 0.23, blue: 0.56, alpha: 1)
                })
            case .ok:
                return Color(uiColor: UIColor { t in
                    t.userInterfaceStyle == .dark
                        ? UIColor(red: 0.66, green: 0.63, blue: 0.74, alpha: 1)
                        : UIColor(red: 0.49, green: 0.46, blue: 0.58, alpha: 1)
                })
            case .bad:
                return Color(uiColor: UIColor { t in
                    t.userInterfaceStyle == .dark
                        ? UIColor(red: 0.96, green: 0.54, blue: 0.50, alpha: 1)
                        : UIColor(red: 0.72, green: 0.24, blue: 0.20, alpha: 1)
                })
            }
        }

        // 玻璃卡片的 tint，低透明度
        var tint: Color { color.opacity(0.18) }
    }
}

// MARK: - 页面契约（ScreenContract）
enum Screen: Hashable {
    case dashboard
    case fishDetail(String)      // Fish.key
    case sources
}

// 加载阶段：完整状态集
enum LoadPhase: Equatable {
    case idle
    case loading
    case loaded
    case empty
    case failed(String)
}
