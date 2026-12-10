import SwiftUI
import Charts

// MARK: - 主看板（iOS 27 · Liquid Glass）
struct DashboardView: View {
    @EnvironmentObject var vm: ViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicType
    @Namespace private var glassNamespace
    @State private var path: [Screen] = []

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: Token.Space.lg) {
                    if vm.phase == .loaded {
                        loadedContent
                    } else {
                        StateView(phase: vm.phase) {
                            Task { await vm.loadWeather(force: true) }
                        }
                    }
                }
                .padding(.horizontal, Token.Space.lg)
                .padding(.top, Token.Space.sm)
                .padding(.bottom, Token.Space.xl)
            }
            .scrollEdgeEffectStyle(.soft, for: .top)
            .background { PageBackdrop() }
            .navigationTitle("台钓开口指数")
            .navigationBarTitleDisplayMode(.large)
            .tint(Token.accent)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        vm.requestLocation()
                    } label: {
                        Image(systemName: "location.fill")
                    }
                    // 导航栏按钮由系统自动套 Liquid Glass，不再手动加 .buttonStyle(.glass)，
                    // 避免双层玻璃叠加。
                    .accessibilityLabel("定位当前城市")
                }
            }
            .navigationDestination(for: Screen.self) { screen in
                switch screen {
                case .dashboard: EmptyView()
                case .sources: SourceView().navigationTransition(.crossFade)
                case .fishDetail(let key): FishDetailView(key: key).navigationTransition(.crossFade)
                }
            }
            .refreshable { await vm.loadWeather(force: true) }
            .task { await vm.startup() }
            .onChange(of: vm.day) { _, _ in vm.recompute() }
            .onChange(of: vm.offset) { _, _ in vm.recompute() }
        }
    }

    // 动态字体阈值：accessibility1 及以上属于大字体
    private var isLargeText: Bool {
        dynamicType >= .accessibility1
    }

    // 当前时刻（含分钟小数，与曲线时间轴同粒度）
    private var nowHour: Double {
        let c = Calendar.current
        return Double(c.component(.hour, from: Date())) + Double(c.component(.minute, from: Date())) / 60
    }

    // 已加载态内容树（拆出以缓解 type-check 超时）
    private var loadedContent: some View {
        VStack(alignment: .leading, spacing: Token.Space.lg) {
            heroSection
            weatherSection
            fishSection
            chartSection
            windowsSection
            factorSection
        }
    }

    // MARK: Hero 最佳窗口
    private var heroSection: some View {
        GlassCard {
            if let best = vm.bestScore {
                HeroWindowCard(
                    range: "\(Scoring.fmtH(best.hour)) - \(Scoring.fmtH(best.hour + 1))",
                    score: best.score,
                    fishName: vm.fish.name
                )
            } else {
                Text("正在计算最佳窗口…").foregroundStyle(Token.sub)
            }
        }
    }

    // MARK: 气象概览（iOS 天气式：一眼层 + 扫读层，7 项信息全保留）
    private var weatherSection: some View {
        VStack(alignment: .leading, spacing: Token.Space.sm) {
            Label("当前气象 · \(vm.city)", systemImage: "location.magnifyingglass")
                .foregroundStyle(Token.ink)
                .font(.headline)

            if let d = vm.digest {
                WeatherHeroRow(digest: d)
                WindRow(digest: d)
                HStack(spacing: Token.Space.sm) {
                    MiniCell(title: "日出 / 日落", value: d.srText, note: d.ssText)
                    MiniCell(title: "昼夜温差", value: d.diffText, note: d.diffNote)
                    MiniCell(title: "季节 / 目标", value: d.seasonText, note: "目标 \(d.fishText)")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Token.Space.lg)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: Token.Radius.card, style: .continuous))
    }

    // 单个鱼种芯片（两分支共用，避免重复）
    private func fishChip(_ f: Fish) -> some View {
        Button {
            vm.selectFish(f.key)
        } label: {
            FishChip(fish: f, isSelected: vm.fishKey == f.key, reduceMotion: reduceMotion)
                .glassEffectID(f.key, in: glassNamespace)
        }
        .buttonStyle(.plain)
        .accessibilityAction(named: "查看\(f.name)习性") {
            path.append(.fishDetail(f.key))
        }
    }

    // 鱼种横滑：iOS 27 走可重排容器，低版本走普通横滑
    @ViewBuilder
    private var fishStrip: some View {
        if #available(iOS 27.0, *) {
            FishReorderStrip(vm: vm, namespace: glassNamespace, reduceMotion: reduceMotion)
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Token.Space.sm) {
                    ForEach(vm.orderedFish) { f in fishChip(f) }
                }
                .padding(.vertical, Token.Space.xs)
            }
            .scrollClipDisabled()
        }
    }

    // MARK: 鱼种横滑（iOS 27 可重排）
    private var fishSection: some View {
        VStack(alignment: .leading, spacing: Token.Space.sm) {
            HStack {
                Label("目标鱼种", systemImage: "fish.fill").font(.headline).foregroundStyle(Token.ink)
                Spacer()
                Text("长按拖动排序").font(.caption2).foregroundStyle(Token.sub)
            }

            fishStrip
        }
    }

    // MARK: 24 小时曲线
    private var chartSection: some View {
        VStack(alignment: .leading, spacing: Token.Space.md) {
            Label("24 小时开口指数", systemImage: "chart.xyaxis.line").font(.headline).foregroundStyle(Token.ink)
            Text(vm.summary).font(.footnote).foregroundStyle(Token.sub)

            Chart {
                ForEach(vm.scores) { s in
                    AreaMark(x: .value("时间", s.hour), y: .value("指数", s.score))
                        .foregroundStyle(Token.accent.opacity(0.16).gradient)
                    LineMark(x: .value("时间", s.hour), y: .value("指数", s.score))
                        .foregroundStyle(Token.accentGradient)
                        .lineStyle(StrokeStyle(lineWidth: 2.8, lineCap: .round, lineJoin: .round))
                    PointMark(x: .value("时间", s.hour), y: .value("指数", s.score))
                        .foregroundStyle(Token.Level(score: s.score).color)
                        .symbolSize(s.score >= 78 ? 40 : 10)
                }

                // 最高分气泡标注
                if let best = vm.bestScore {
                    PointMark(x: .value("时间", best.hour), y: .value("指数", best.score))
                        .symbolSize(1)
                        .opacity(0)
                        .annotation(position: .top) {
                            Text("\(best.score) 分")
                                .font(.caption2.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(Token.Level.gold.color)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Token.Level.gold.color.opacity(0.16), in: Capsule())
                        }
                        .accessibilityLabel("最高分 \(best.score)，\(Scoring.fmtH(best.hour))")
                }

                // 当前时刻竖线（仅今天）
                if vm.day == 0 {
                    RuleMark(x: .value("现在", nowHour))
                        .foregroundStyle(Token.accent.opacity(0.55))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                        .annotation(position: .top, alignment: .leading) {
                            Text("现在")
                                .font(.caption2)
                                .foregroundStyle(Token.sub)
                        }
                }
            }
            .chartYScale(domain: 0...100)
            .chartXScale(domain: 0...23)
            .chartXAxis {
                // 每 2 小时一个刻度，纯数字不带「时」
                AxisMarks(values: Array(stride(from: 0.0, through: 22.0, by: 2.0))) { v in
                    AxisGridLine()
                    AxisValueLabel {
                        if let h = v.as(Double.self) {
                            Text(String(format: "%02d", Int(h)))
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(Token.faint)
                        }
                    }
                }
            }
            .chartYAxis {
                // 每 25 分一档；轴值是 Double，用 as(Double) 否则 Int 强转失败只剩 100
                AxisMarks(values: [0, 25, 50, 75, 100]) { v in
                    AxisGridLine()
                    AxisValueLabel {
                        if let s = v.as(Double.self) {
                            Text("\(Int(s))")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(s >= 78 ? Token.Level.gold.color : Token.sub)
                        }
                    }
                }
            }
            .frame(height: isLargeText ? 300 : 230)
            .accessibilityLabel("24小时开口指数曲线")
            .accessibilityValue(vm.summary)

            HStack(spacing: Token.Space.md) {
                LegendDot(color: Token.Level.gold.color, text: "黄金≥78")
                LegendDot(color: Token.Level.good.color, text: "开口62-78")
                LegendDot(color: Token.Level.ok.color, text: "一般45-62")
                LegendDot(color: Token.Level.bad.color, text: "垃圾<45")
            }
        }
        .padding(Token.Space.lg)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: Token.Radius.card, style: .continuous))
    }

    // MARK: 窗口清单
    private var windowsSection: some View {
        VStack(alignment: .leading, spacing: Token.Space.sm) {
            Label("窗口清单", systemImage: "list.bullet.rectangle").font(.headline).foregroundStyle(Token.ink)
            if vm.grouped.isEmpty {
                Text("今日无可出钓窗口，建议换日或换钓点").font(.subheadline).foregroundStyle(Token.sub)
            }
            ForEach(vm.grouped) { gp in
                if let first = gp.items.first, let last = gp.items.last {
                    WindowRow(
                        level: Token.Level(rawValue: gp.key) ?? .ok,
                        range: "\(Scoring.fmtH(first.hour)) - \(Scoring.fmtH(last.hour + 1))",
                        detail: "平均 \(gp.items.reduce(0){$0+$1.score}/gp.items.count) 分 · \(gp.items.count) 小时"
                    )
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Token.Space.lg)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: Token.Radius.card, style: .continuous))
    }

    // MARK: 因子拆解
    private var factorSection: some View {
        VStack(alignment: .leading, spacing: Token.Space.md) {
            Label("当前时刻因子拆解", systemImage: "slider.horizontal.3").font(.headline).foregroundStyle(Token.ink)
            if !vm.scores.isEmpty {
                // 真正的"当前时刻"：取离现在最近的评分行（与顶部摘要口径一致）
                let nowH = Double(Calendar.current.component(.hour, from: Date()))
                let a = vm.scores.min(by: { abs($0.hour - nowH) < abs($1.hour - nowH) }) ?? vm.scores[0]
                let names = ["水温", "气压趋势", "时段", "风力风向", "天气", "温差·稳定"]
                let weights = ["26%", "22%", "15%", "14%", "13%", "10%"]
                HStack(spacing: Token.Space.xs) {
                    Image(systemName: "clock")
                        .font(.caption)
                        .foregroundStyle(Token.sub)
                    Text("\(a.label) 实况 · 综合 \(a.score) 分")
                        .font(.caption)
                        .foregroundStyle(Token.sub)
                    Spacer()
                }
                ForEach(0..<6, id: \.self) { i in
                    FactorBar(name: names[i], value: a.fs[i], weight: weights[i])
                }
            }
        }
        .padding(Token.Space.lg)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: Token.Radius.card, style: .continuous))
    }
}
