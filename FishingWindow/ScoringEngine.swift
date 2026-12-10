import Foundation

enum Scoring {

    static func clamp(_ v: Double, _ a: Double = 0, _ b: Double = 1) -> Double {
        max(a, min(b, v))
    }

    // 水温：高斯型生理响应曲线。
    // best 区间内满分；区间外以连续高斯衰减，冷端衰减更陡（低温停口是硬生理约束）。
    // 冷水型鱼种（best 上限 ≤20℃，如狗鱼类，安徽农学通报 2025: 摄食峰低于生长峰）
    // 峰中心向冷端偏移 0.8℃。
    static func temp(_ wt: Double, _ f: Fish) -> Double {
        let b0 = f.best[0], b1 = f.best[1]
        if wt >= b0 && wt <= b1 { return 1 }
        let coldShift = b1 <= 20 ? -0.8 : 0.0
        if wt > b1 {
            let d = wt - b1
            let s = max(1.0, (f.active[1] - b1) * 0.55)
            return clamp(exp(-d * d / (2 * s * s) - d * 0.02), 0.02, 1)
        }
        let d = b0 - wt + coldShift
        let s = max(1.0, (b0 - f.active[0]) * 0.55)
        return clamp(exp(-d * d / (2 * s * s) - d * 0.03), 0.02, 1)
    }

    // 溶氧修正（上海海洋大学学报 2025 + 中国水产科学研究院 2025 溶氧阈值）。
    // 高温低气压 = 饱和溶氧双低（闷热桑拿天），鱼停口——对温度因子做乘法惩罚。
    // 鲢鳙溶氧最敏感（<4mg/L 浮头），惩罚加深一档；鲤鱼耐低氧（<2mg/L 才明显减食），惩罚减半档。
    static func oxygen(_ waterTemp: Double, _ pressure: Double, sensitive: Bool = false, tolerant: Bool = false) -> Double {
        var f = 1.0
        if waterTemp > 30 && pressure < 1000 { f = 0.72 }
        else if waterTemp > 28 && pressure < 1005 { f = 0.82 }
        else if waterTemp > 26 && pressure < 1002 { f = 0.90 }
        guard f < 1.0 else { return 1.0 }
        if sensitive { f -= 0.06 }       // 鲢鳙：缺氧惩罚加深
        if tolerant { f += 0.08 }        // 鲤鱼：耐低氧，惩罚放缓
        return clamp(f, 0.60, 1.0)
    }

    // 热胁迫累积衰减（溪红点鲑 2025 野外观测：连续高温期觅食逐日走低，第 6-7 天最低）。
    // 过去 24h 中气温超过鱼种耐热上限的小时数 n，每多 1 小时压 1.2%，最低 0.85。
    static func heatStress(_ hoursOverLimit: Int) -> Double {
        clamp(1 - Double(hoursOverLimit) * 0.012, 0.85, 1.0)
    }

    // 气压趋势：双窗口（3h 主权重 + 6h 辅助确认）连续斜坡评分。
    // 理想形态 = 缓升 0.3~1.5 hPa/3h（升压增溶氧，猛升则鱼不适）；
    // 缓降尚可、急降最差；6h 慢变量用来确认趋势是否持续。
    static func pressure(_ d3: Double, _ d6: Double, _ p: Double) -> Double {
        func ramp(_ v: Double) -> Double {
            if v >= 0.3 && v <= 1.5 { return 1.0 }
            if v > 1.5 { return clamp(1 - (v - 1.5) * 0.18, 0.40, 1.0) }
            if v > -0.6 { return clamp(1 + v * 0.35, 0.55, 1.0) }
            return clamp(0.55 - (-v - 0.6) * 0.12, 0.15, 0.55)
        }
        var s = ramp(d3) * 0.75 + ramp(d6) * 0.25
        if p >= 1000 && p <= 1025 { s *= 1.0 }
        else if p >= 990 && p < 1000 { s *= 0.92 }
        else if p > 1025 && p <= 1035 { s *= 0.90 }
        else { s *= 0.80 }
        return clamp(s)
    }

    // 风力风向
    static func wind(_ kmh: Double, _ deg: Double) -> Double {
        var s: Double = 0
        if kmh < 3 { s = 0.62 }
        else if kmh < 5 { s = 0.78 }
        else if kmh <= 15 { s = 1.0 }
        else if kmh <= 25 { s = 0.80 }
        else if kmh <= 38 { s = 0.45 }
        else { s = 0.16 }
        let d = ((deg.truncatingRemainder(dividingBy: 360)) + 360).truncatingRemainder(dividingBy: 360)
        let keys: [(Double, Double)] = [(0,0.50),(45,0.80),(90,0.86),(135,1.0),(180,1.0),
                                        (225,0.35),(270,0.40),(315,0.45),(360,0.50)]
        var ds = 0.5
        for i in 0..<(keys.count-1) {
            if d >= keys[i].0 && d <= keys[i+1].0 {
                let t = (d - keys[i].0) / (keys[i+1].0 - keys[i].0)
                ds = keys[i].1 * (1-t) + keys[i+1].1 * t
                break
            }
        }
        return clamp(s * 0.58 + ds * 0.42)
    }

    // 天气现象
    static func weather(_ code: Int) -> Double { WMO_TABLE[code]?.score ?? 0.6 }

    // 时段节律：晨昏双高斯钟形（跨午夜环形距离）+ 季节性白天基线。
    // 夜行鱼种在夜间有独立高斯峰（日落后 2.5h 主峰 + 日出前 2h 副峰）；
    // 非夜行鱼深夜硬性压低。修正旧版夏季中午分高于晨昏的失真。
    static func timeOfDay(_ hour: Double, _ sr: Double, _ ss: Double, _ season: String, _ f: Fish) -> Double {
        func bell(_ x: Double, _ mu: Double, _ sigma: Double) -> Double {
            let d = min(abs(x - mu), 24 - abs(x - mu))
            return exp(-d * d / (2 * sigma * sigma))
        }
        let dawn = bell(hour, sr + 0.5, 1.6)
        let dusk = bell(hour, ss + 0.5, 1.6)
        let crep = max(dawn, dusk)
        let isDay = hour >= sr && hour <= ss
        let midday: Double
        switch season {
        case "summer": midday = isDay ? 0.42 : 0.30
        case "winter": midday = isDay ? 0.72 : 0.25
        default: midday = isDay ? 0.55 : 0.32
        }
        var s = midday + (0.98 - midday) * crep
        if f.nocturnal {
            let night1 = bell(hour, ss + 2.5, 2.2)
            let night2 = bell(hour, sr - 2.0, 2.0)
            s = max(s, 0.95 * max(night1, night2))
        } else if !isDay {
            s = min(s, 0.40)
        }
        return clamp(s)
    }

    // 季节与温差
    static func seasonDiff(_ diff: Double) -> Double {
        if diff <= 5 { return 1.0 }
        if diff <= 8 { return 0.85 }
        if diff <= 11 { return 0.60 }
        return 0.40
    }

    // 天气稳定度：前后 24h 气温标准差。稳定天气鱼口更规律，
    // 剧烈波动（寒潮过境、锋面）鱼会停口调整鱼层。sd≤2℃ 满分，≥8℃ 打 5 折。
    static func stability(_ temps: [Double]) -> Double {
        guard temps.count >= 8 else { return 0.8 }
        let n = Double(temps.count)
        let m = temps.reduce(0, +) / n
        let sd = (temps.map { ($0 - m) * ($0 - m) }.reduce(0, +) / n).squareRoot()
        return clamp(1 - (sd - 2) * 0.08, 0.5, 1.0)
    }

    // 硬性否决：雷暴/暴雨/强风直接压制总分，安全优先于鱼口
    static func safety(_ code: Int, _ windKmh: Double) -> Double {
        if code == 95 || code == 96 || code == 99 { return 0.30 }
        if code == 82 { return 0.50 }
        if windKmh > 38 { return 0.55 }
        return 1.0
    }

    // 时间解析
    static func hourOf(_ iso: String) -> Double {
        let parts = iso.split(separator: "T")
        guard parts.count > 1 else { return 0 }
        let hm = parts[1].split(separator: ":")
        guard hm.count >= 2 else { return 0 }
        return (Double(hm[0]) ?? 0) + (Double(hm[1]) ?? 0) / 60
    }

    static func seasonOf(_ month: Int) -> String {
        if month >= 3 && month <= 5 { return "spring" }
        if month >= 6 && month <= 8 { return "summer" }
        if month >= 9 && month <= 11 { return "autumn" }
        return "winter"
    }

    static func seasonCN(_ s: String) -> String {
        ["spring":"春","summer":"夏","autumn":"秋","winter":"冬"][s] ?? s
    }
    static func wmoName(_ code: Int) -> String { WMO_TABLE[code]?.name ?? "未知" }
    static func dirName(_ deg: Double) -> String {
        let d = ((deg.truncatingRemainder(dividingBy: 360)) + 360).truncatingRemainder(dividingBy: 360)
        let names = ["北","东北偏北","东北","东北偏东","东","东南偏东","东南","东南偏南",
                     "南","西南偏南","西南","西南偏西","西","西北偏西","西北","西北偏北"]
        return names[Int((d/22.5).rounded()) % 16]
    }
    static func fmtH(_ h: Double) -> String {
        let a = Int(h), b = Int((h - Double(a)) * 60)
        return String(format: "%02d:%02d", a, b)
    }
}
