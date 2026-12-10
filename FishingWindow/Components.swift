import SwiftUI
import Charts

// MARK: - 全页背景（系统标准底色：浅色白 / 深色黑）
struct PageBackdrop: View {
    var body: some View {
        Color(.systemBackground)
            .ignoresSafeArea()
    }
}

// MARK: - 玻璃卡片容器（iOS 27 Liquid Glass）
// 标准组件自动采用 Liquid Glass，自定义容器用 .glassEffect 显式声明；
// 按 Apple 建议：glassEffect 放在其他外观 modifier 之后。
struct GlassCard<Content: View>: View {
    let spacing: CGFloat
    let padding: CGFloat
    @ViewBuilder let content: Content

    init(spacing: CGFloat = Token.Space.md,
         padding: CGFloat = Token.Space.lg,
         @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: spacing) { content }
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: Token.Radius.card, style: .continuous))
    }
}

// MARK: - 一眼层：超大薄体温度 + 天况 + 水温 + 气压变压
struct WeatherHeroRow: View {
    let digest: WeatherDigest
    @ScaledMetric(relativeTo: .largeTitle) private var heroSize: CGFloat = 52

    private var deltaColor: Color {
        // 缓升/缓降利好开口为绿色，急变与骤降红色，平稳中性
        let d = digest.pressDelta
        if d > 3 { return Token.Level.bad.color }
        if d > 0.5 { return Token.Level.good.color }
        if d < -4 { return Token.Level.bad.color }
        if d < -0.5 { return Token.Level.bad.color.opacity(0.7) }
        return Token.Level.ok.color
    }
    private var deltaSymbol: String { digest.pressDelta >= 0 ? "▲" : "▼" }

    var body: some View {
        HStack(alignment: .center, spacing: Token.Space.md) {
            Text(digest.tempText)
                .font(.system(size: heroSize, weight: .thin))
                .foregroundStyle(Token.ink)
                .monospacedDigit()
                .contentTransition(.numericText())
                .accessibilityLabel("当前气温 \(digest.tempText)")

            VStack(alignment: .leading, spacing: 2) {
                Text(digest.condName).font(.body).foregroundStyle(Token.ink)
                Text("水温 \(digest.waterText)")
                    .font(.caption)
                    .foregroundStyle(Token.sub)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("气压").font(.caption2).foregroundStyle(Token.sub)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(digest.pressText).foregroundStyle(Token.ink)
                        .font(.system(.body, design: .rounded).weight(.medium))
                        .monospacedDigit()
                    Text("\(deltaSymbol)\(String(format: "%.1f", abs(digest.pressDelta)))")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(deltaColor)
                }
                .contentTransition(.numericText())
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("气压 \(digest.pressText) 百帕，3小时\(digest.pressDelta >= 0 ? "升" : "降")\(String(format: "%.1f", abs(digest.pressDelta)))")
        }
    }
}

// MARK: - 风向风力行（罗盘箭头 + 数值）
struct WindRow: View {
    let digest: WeatherDigest

    var body: some View {
        HStack(spacing: Token.Space.md) {
            Text("风向风力")
                .font(.caption)
                .foregroundStyle(Token.sub)
                .frame(width: 56, alignment: .leading)
            CompassArrow(degree: digest.windDeg)
            Text(digest.windText)
                .font(.body.monospacedDigit())
                .foregroundStyle(Token.ink)
            Spacer()
        }
        .padding(.vertical, Token.Space.xs + 2)
        .padding(.horizontal, Token.Space.md)
        .background(.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: Token.Radius.tile, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("风向风力：\(digest.windText)")
    }
}

// 罗盘箭头：指向风的去向（来向 + 180°）
// 28pt 圆盘 + 13pt 箭头：之前 9pt 箭头配发丝圈，实机上肉眼不可见
struct CompassArrow: View {
    let degree: Double

    var body: some View {
        ZStack {
            Circle()
                .fill(Token.accent.opacity(0.15))
            Circle()
                .strokeBorder(Token.accent.opacity(0.55), lineWidth: 1.2)
            Image(systemName: "location.north.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Token.accentGradient)
                .rotationEffect(.degrees(degree + 180))
        }
        .frame(width: 30, height: 30)
        .accessibilityHidden(true)
    }
}

// MARK: - 扫读层小格：标题 + 主值 + 副注
struct MiniCell: View {
    let title: String
    let value: String
    let note: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(Token.sub)
            Text(value)
                .font(.subheadline.monospacedDigit())
            if !note.isEmpty {
                Text(note)
                    .font(.caption2)
                    .foregroundStyle(Token.faint)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Token.Space.sm)
        .padding(.horizontal, Token.Space.md)
        .background(.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: Token.Radius.tile, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title) \(value)\(note.isEmpty ? "" : "，\(note)")")
    }
}

// MARK: - 鱼种选择芯片（可重排）
struct FishChip: View {
    let fish: Fish
    let isSelected: Bool
    let reduceMotion: Bool

    var body: some View {
        VStack(spacing: 3) {
            Text(fish.name)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
            Text("\(Int(fish.best[0]))–\(Int(fish.best[1]))°")
                .font(.caption2.monospacedDigit())
                // 选中态文字用强调色：玻璃是半透明材质，白字落在亮玻璃上会隐形
                .foregroundStyle(isSelected ? AnyShapeStyle(Token.accent) : AnyShapeStyle(Token.sub))
        }
        .frame(width: 84, height: 54)
        .foregroundStyle(isSelected ? AnyShapeStyle(Token.accent) : AnyShapeStyle(Token.ink))
        // 选中态用描边表达，玻璃由外层 .glassEffect 提供，避免背景填充叠在玻璃上
        .overlay(
            RoundedRectangle(cornerRadius: Token.Radius.chip, style: .continuous)
                .strokeBorder(isSelected ? AnyShapeStyle(Token.accent) : AnyShapeStyle(.clear), lineWidth: 2)
        )
        .contentShape(RoundedRectangle(cornerRadius: Token.Radius.chip, style: .continuous))
        .scaleEffect(isSelected ? 1.02 : 1.0)
        .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.8), value: isSelected)
        .accessibilityLabel("\(fish.name)，最佳水温 \(Int(fish.best[0])) 至 \(Int(fish.best[1])) 度")
        .accessibilityAddTraits(isSelected ? [.isSelected, .isButton] : .isButton)
    }
}

// MARK: - 最佳窗口 Hero 卡
struct HeroWindowCard: View {
    let range: String
    let score: Int
    let fishName: String

    var body: some View {
        VStack(alignment: .leading, spacing: Token.Space.sm) {
            Label("今日最佳窗口", systemImage: "sparkles")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Token.ink)
            Text(range)
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .minimumScaleFactor(0.7)
                .foregroundStyle(Token.Level.gold.color)
            HStack(spacing: Token.Space.sm) {
                Label("\(score) 分 · 黄金开口", systemImage: "fish.fill")
                    .font(.subheadline.weight(.semibold))
                Text(fishName).font(.subheadline).foregroundStyle(Token.sub)
            }
            .padding(.horizontal, Token.Space.md)
            .padding(.vertical, Token.Space.xs + 1)
            .background(Token.Level.gold.tint, in: Capsule())
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("今日最佳窗口 \(range)，\(score) 分，目标鱼 \(fishName)")
    }
}

// MARK: - 窗口清单行
struct WindowRow: View {
    let level: Token.Level
    let range: String
    let detail: String

    var body: some View {
        HStack(spacing: Token.Space.md) {
            Image(systemName: level.symbol)
                .foregroundStyle(level.color)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(range)
                    .font(.body.weight(.semibold))
                    .monospacedDigit()
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(Token.sub)
            }
            Spacer()
            Text(level.text)
                .font(.caption.weight(.semibold))
                .foregroundStyle(level.color)
        }
        .padding(.vertical, Token.Space.xs)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - 因子条
struct FactorBar: View {
    let name: String
    let value: Double
    let weight: String

    var body: some View {
        VStack(spacing: Token.Space.xs) {
            HStack {
                Text(name).font(.subheadline)
                Spacer()
                Text(weight).font(.caption).foregroundStyle(Token.sub)
                Text("\(Int(value * 100))")
                    .font(.subheadline.monospacedDigit().weight(.semibold))
                    .frame(width: 28, alignment: .trailing)
            }
            ProgressView(value: value, total: 1)
                .tint(value >= 0.75 ? Token.Level.good.color : value >= 0.5 ? Token.accent : Token.Level.bad.color)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(name)，\(weight)，得分 \(Int(value * 100))")
    }
}

// MARK: - 状态视图（加载 / 空 / 失败）
struct StateView: View {
    let phase: LoadPhase
    let retry: () -> Void

    var body: some View {
        switch phase {
        case .idle, .loading:
            VStack(spacing: Token.Space.md) {
                ProgressView()
                Text("正在分析逐小时气象…").font(.subheadline).foregroundStyle(Token.sub)
            }
            .frame(maxWidth: .infinity, minHeight: 160)
        case .empty:
            VStack(spacing: Token.Space.md) {
                Image(systemName: "cloud.sun.slash").font(.system(size: 36)).foregroundStyle(Token.sub)
                Text("暂无可用天气数据").font(.headline)
                Text("请检查城市或稍后重试").font(.caption).foregroundStyle(Token.sub)
                Button("重新加载", action: retry).buttonStyle(.glass)
            }
            .frame(maxWidth: .infinity, minHeight: 160)
        case .failed(let msg):
            VStack(spacing: Token.Space.md) {
                Image(systemName: "wifi.exclamationmark").font(.system(size: 36)).foregroundStyle(Token.Level.bad.color)
                Text("天气获取失败").font(.headline)
                Text(msg).font(.caption).foregroundStyle(Token.sub).multilineTextAlignment(.center)
                Button("重试", action: retry).buttonStyle(.glass)
            }
            .frame(maxWidth: .infinity, minHeight: 160)
        case .loaded:
            EmptyView()
        }
    }
}

// MARK: - 图例点
struct LegendDot: View {
    let color: Color
    let text: String
    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(text)
        }
        .font(.caption2)
        .foregroundStyle(Token.sub)
    }
}
