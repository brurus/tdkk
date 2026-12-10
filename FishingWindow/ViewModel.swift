import Foundation
import SwiftUI

@MainActor
final class ViewModel: ObservableObject {
    @Published var weather: WeatherResponse?
    @Published var scores: [HourScore] = []
    @Published var fishKey = "crucian"
    @Published var fishOrder: [String] = Fish.all.map { $0.key }   // 稳定顺序，支持 iOS 27 重排
    @Published var day = 0
    @Published var city = "北京"
    @Published var lat = 39.9075
    @Published var lon = 116.39723
    @Published var query = "北京"
    @Published var geoResults: [GeoResult] = []
    @Published var offset: Double = 0
    @Published var phase: LoadPhase = .idle
    @Published var errorMsg = ""
    @Published var sr: Double = 6.5
    @Published var ss: Double = 18.5
    @Published var diff: Double = 8
    @Published var season = "winter"
    @Published var logs: [CatchRecord] = []          // 鱼护：出钓记录

    private let loc = LocationHelper()
    private var isPreview = false
    private let logsKey = "fishing.catchlogs.v1"

    // MARK: 鱼护：出钓记录持久化（UserDefaults + JSON）
    func loadLogs() {
        guard let data = UserDefaults.standard.data(forKey: logsKey),
              let saved = try? JSONDecoder().decode([CatchRecord].self, from: data) else { return }
        logs = saved
    }

    func addLog(date: Date, place: String, fishName: String,
                startHour: Int, endHour: Int, catchCount: Int, bite: String) {
        // 自动从当前预测 scores 里取该时段平均分；跨度和 scores 覆盖不上就记 0
        let inRange = scores.filter { Double(startHour) <= $0.hour && $0.hour < Double(endHour) }
        let score = inRange.isEmpty ? 0 : inRange.reduce(0) { $0 + $1.score } / inRange.count
        logs.insert(CatchRecord(date: date, place: place, fishName: fishName,
                                startHour: startHour, endHour: endHour,
                                catchCount: catchCount, bite: bite, modelScore: score), at: 0)
        saveLogs()
    }

    func deleteLog(at offsets: IndexSet) {
        logs.remove(atOffsets: offsets)
        saveLogs()
    }

    private func saveLogs() {
        if let data = try? JSONEncoder().encode(logs) {
            UserDefaults.standard.set(data, forKey: logsKey)
        }
    }

    // MARK: 回测统计
    struct BucketStat: Identifiable {
        let id = UUID()
        let text: String          // "黄金 ≥78"
        let color: Token.Level    // 分桶语义色
        let sessions: Int         // 场次
        let avgCatch: Double      // 平均渔获
        let biteRate: Double      // 有口率（非「无口」占比）
    }

    // 分数分桶回测：模型分数 vs 实际渔获 / 口情
    var backtestBuckets: [BucketStat] {
        let defs: [(String, Token.Level, Int, Int)] = [
            ("黄金 ≥78", .gold, 78, 101), ("开口 62-78", .good, 62, 78),
            ("一般 45-62", .ok, 45, 62), ("垃圾 <45", .bad, 0, 45)
        ]
        let usable = logs.filter { $0.modelScore > 0 }
        return defs.map { text, lv, lo, hi in
            let b = usable.filter { $0.modelScore >= lo && $0.modelScore < hi }
            let avg = b.isEmpty ? 0 : Double(b.reduce(0) { $0 + $1.catchCount }) / Double(b.count)
            let rate = b.isEmpty ? 0 : Double(b.filter { $0.bite != "无口" }.count) / Double(b.count)
            return BucketStat(text: text, color: lv, sessions: b.count, avgCatch: avg, biteRate: rate)
        }
    }

    // 皮尔逊相关系数：模型分数 vs 渔获条数（≥3 条有效记录才算）
    var backtestR: Double? {
        let pairs = logs.filter { $0.modelScore > 0 }.map { (Double($0.modelScore), Double($0.catchCount)) }
        guard pairs.count >= 3 else { return nil }
        let n = Double(pairs.count)
        let mx = pairs.map { $0.0 }.reduce(0, +) / n
        let my = pairs.map { $0.1 }.reduce(0, +) / n
        let cov = pairs.map { ($0.0 - mx) * ($0.1 - my) }.reduce(0, +)
        let sx = (pairs.map { ($0.0 - mx) * ($0.0 - mx) }.reduce(0, +)).squareRoot()
        let sy = (pairs.map { ($0.1 - my) * ($0.1 - my) }.reduce(0, +)).squareRoot()
        guard sx > 0, sy > 0 else { return nil }
        return cov / (sx * sy)
    }

    // MARK: 初始化（真实 / 预览）
    init() {
        loc.onLocation = { [weak self] lat, lon, placeName in
            Task { @MainActor in
                guard let self else { return }
                let coordChanged = abs(self.lat - lat) > 0.0001 || abs(self.lon - lon) > 0.0001
                self.lat = lat; self.lon = lon; self.city = placeName
                // 坐标变化才重新取天气；仅区名回填时只刷新显示
                if coordChanged { await self.loadWeather(force: true) }
            }
        }
    }

    // 预览夹具注入：确定性数据，绝不访问真实后端
    init(preview scores: [HourScore], phase: LoadPhase = .loaded, fishKey: String = "crucian") {
        self.isPreview = true
        self.scores = scores
        self.weather = PreviewFixtures.weather
        self.phase = phase
        self.fishKey = fishKey
        self.city = "北京"
        self.sr = 6.5; self.ss = 18.5; self.diff = 8; self.season = "summer"
        _ = loc // 预览不使用定位
    }

    var fish: Fish { Fish.all.first { $0.key == fishKey } ?? Fish.all[0] }

    var orderedFish: [Fish] {
        fishOrder.compactMap { k in Fish.all.first { $0.key == k } }
    }

    func selectFish(_ key: String) { fishKey = key; recompute() }

    // 应用 iOS 27 .reorderContainer 交回的差异
    func applyFishReorder(_ keys: [String]) {
        fishOrder = keys
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    // MARK: 数据加载
    func loadWeather(force: Bool = false) async {
        if isPreview { return }
        if !force && phase == .loaded { return }
        phase = .loading
        do {
            weather = try await WeatherService.weather(lat: lat, lon: lon)
            geoResults = []
            recompute()
            phase = scores.isEmpty ? .empty : .loaded
        } catch {
            errorMsg = error.localizedDescription
            phase = .failed(errorMsg)
        }
    }

    func searchCity() async {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return }
        do { geoResults = try await WeatherService.geocode(q) }
        catch { errorMsg = "地名查询失败：\(error.localizedDescription)"; geoResults = [] }
    }

    func pick(_ g: GeoResult) {
        city = g.placeLabel; lat = g.latitude; lon = g.longitude
        query = g.name; geoResults = []
        Task { await loadWeather(force: true) }
    }

    func requestLocation() { loc.request() }

    // 启动流程：先请求定位授权并触发定位，同时用默认坐标（上次/北京）立即加载天气。
    // 定位回调回来后坐标变了会自动 force 刷新；用户在北京则坐标不变，只回填区名。
    func startup() async {
        if !isPreview { requestLocation() }
        await loadWeather()
    }

    // MARK: 评分重算
    func recompute() {
        guard let w = weather else { return }
        let d = w.daily
        let di = 2 + day
        guard di < d.time.count else { return }
        let date = d.time[di]
        let month = Int(date.split(separator: "-")[1]) ?? 1
        season = Scoring.seasonOf(month)
        sr = Scoring.hourOf(d.sunrise[di])
        ss = Scoring.hourOf(d.sunset[di])
        diff = d.temperature_2m_max[di] - d.temperature_2m_min[di]

        let h = w.hourly
        var idxs: [Int] = []
        for (i, t) in h.time.enumerated() where t.hasPrefix(date) { idxs.append(i) }
        guard !idxs.isEmpty else { return }

        let pressures = h.pressure_msl ?? Array(repeating: 1013, count: h.time.count)
        // 全序列气温（含过去 48h），供 EMA 水温与稳定度使用
        let allTemps = h.temperature_2m
        let emaAlpha = 1 - pow(0.5, 1.0 / 12.0)   // 半天减半的水体热惯性
        var out: [HourScore] = []
        for i in idxs {
            // 水温 v2：48h 指数加权均温（水体滞后气温）×0.85 + 当前气温 ×0.15
            var ema = allTemps[max(0, i - 48)]
            if i > max(0, i - 48) {
                for k in (max(0, i - 48) + 1)...i { ema += emaAlpha * (allTemps[k] - ema) }
            }
            let wt = ema * 0.85 + allTemps[i] * 0.15 + offset

            let pPrev = pressures[max(0, i-3)]
            let pNow = pressures[i]
            let d3 = pNow - pPrev
            let d6 = pNow - pressures[max(0, i-6)]
            let hour = Scoring.hourOf(h.time[i])

            // 热胁迫累积：过去 24h 超出鱼种耐热上限的小时数（文献 2025: 连续高温觅食逐日走低）
            let lo = max(0, i - 24), hi = min(allTemps.count - 1, i + 24)
            let overHot = allTemps[max(0, i - 24)..<i].filter { $0 > fish.active[1] }.count

            // 天气稳定度：该小时前后各 24h 的气温标准差
            let stab = Scoring.stability(Array(allTemps[lo...hi]))

            let fs = [
                Scoring.temp(wt, fish) * Scoring.oxygen(wt, pNow,
                    sensitive: fish.key == "silver", tolerant: fish.key == "carp"),
                Scoring.pressure(d3, d6, pNow),
                Scoring.timeOfDay(hour, sr, ss, season, fish),
                Scoring.wind(h.wind_speed_10m[i], Double(h.wind_direction_10m[i])),
                Scoring.weather(h.weather_code[i]),
                Scoring.seasonDiff(diff) * 0.6 + stab * 0.4
            ]
            let weights = [0.26, 0.22, 0.15, 0.14, 0.13, 0.10]
            var raw = 0.0
            for k in 0..<6 { raw += fs[k] * weights[k] }
            raw *= fish.season[season] ?? 1.0
            raw *= Scoring.heatStress(overHot)
            raw *= Scoring.safety(h.weather_code[i], h.wind_speed_10m[i])
            let sc = Int((Scoring.clamp(raw * 100, 0, 100)).rounded())

            let label = String(h.time[i].split(separator: "T").last?.prefix(5) ?? "")
            out.append(HourScore(hour: hour, label: label, score: sc, fs: fs,
                                 temp: h.temperature_2m[i], water: wt, press: pNow, d3: d3,
                                 wind: h.wind_speed_10m[i], dir: Double(h.wind_direction_10m[i]),
                                 code: h.weather_code[i]))
        }
        // 输出平滑：3 点保形滑动平均（0.25/0.5/0.25），消除 3h 数据粒度造成的锯齿；
        // 因子明细 fs 保持原始值不参与平滑，端点保持原分。
        if out.count >= 3 {
            var sm = out
            for j in 1..<(out.count - 1) {
                let s2 = Double(out[j-1].score) * 0.25 + Double(out[j].score) * 0.5 + Double(out[j+1].score) * 0.25
                let o = out[j]
                sm[j] = HourScore(hour: o.hour, label: o.label, score: Int(s2.rounded()), fs: o.fs,
                                  temp: o.temp, water: o.water, press: o.press, d3: o.d3,
                                  wind: o.wind, dir: o.dir, code: o.code)
            }
            scores = sm
        } else {
            scores = out
        }
    }

    // MARK: 派生数据
    // 窗口清单：只列值得出钓的连续段（黄金≥78 / 开口≥62），
    // 同等级且中间隔 ≤1 小时的一般段可并入窗口尾部（收口缓冲）。
    var grouped: [WindowGroup_] {
        let fishable = scores.filter { $0.score >= 62 }
        guard !fishable.isEmpty else { return [] }
        var gs: [WindowGroup_] = []
        for s in fishable {
            if let last = gs.last, last.key == s.grade.key,
               let prev = last.items.last, s.hour - prev.hour <= 1.5 {
                gs[gs.count-1].items.append(s)
            } else {
                gs.append(WindowGroup_(key: s.grade.key, items: [s]))
            }
        }
        return gs
    }

    var bestScore: HourScore? { scores.max(by: { $0.score < $1.score }) }

    var summary: String {
        guard !scores.isEmpty else { return "" }
        let avg = scores.reduce(0) { $0 + $1.score } / scores.count
        let gold = scores.filter { $0.score >= 78 }
        let bad = scores.filter { $0.score < 45 }
        var s = "全天平均 \(avg) 分；黄金窗口 \(gold.count) 小时，垃圾时间 \(bad.count) 小时。"
        if !gold.isEmpty { s += " 最佳时段 " + gold.map { $0.label }.joined(separator: "、") }
        else { s += " 今日无黄金窗口，建议换日或换钓点。" }
        s += " 昼夜温差 \(String(format:"%.1f", diff))℃" + (diff > 10 ? "（偏大，鱼层起伏）" : diff <= 5 ? "（稳定，鱼层固定）" : "")
        return s
    }

    // iOS 天气式摘要：一眼层（温度/天况/水温/气压变压）+ 扫读层（风/日出日落/温差/季节）
    var digest: WeatherDigest? {
        guard let w = weather else { return nil }
        let c = w.current

        // 取与当前时刻最近的评分行，拿 3h 变压与估算水温
        let nowH = Double(Calendar.current.component(.hour, from: Date()))
        let row = scores.min(by: { abs($0.hour - nowH) < abs($1.hour - nowH) }) ?? scores.first
        let delta = row?.d3 ?? 0
        let water = row?.water ?? c.temperature_2m

        let diffNote: String
        if diff > 10 { diffNote = "偏大 · 鱼层起伏" }
        else if diff <= 5 { diffNote = "稳定 · 鱼层固定" }
        else { diffNote = "平稳" }

        return WeatherDigest(
            tempText: String(format: "%.1f°", c.temperature_2m),
            condName: Scoring.wmoName(c.weather_code),
            waterText: String(format: "%.1f ℃", water),
            pressText: String(format: "%.1f", c.pressure_msl ?? 1013),
            pressDelta: delta,
            windText: "\(Scoring.dirName(Double(c.wind_direction_10m))) \(String(format: "%.1f", c.wind_speed_10m)) km/h",
            windDeg: Double(c.wind_direction_10m),
            srText: Scoring.fmtH(sr),
            ssText: Scoring.fmtH(ss),
            diffText: String(format: "%.1f ℃", diff),
            diffNote: diffNote,
            seasonText: Scoring.seasonCN(season),
            fishText: fish.name
        )
    }
}
