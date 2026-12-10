import Foundation
import SwiftUI

// MARK: - 预览夹具（确定性数据，不访问任何后端）
enum PreviewFixtures {

    // 典型春秋鲤鱼天气：早晚黄金、正午回落、午后一阵开口
    static let scores: [HourScore] = (0..<24).map { h in
        let base: Double
        switch h {
        case 5...7, 16...18: base = 82 + Double((h * 7) % 12)
        case 8...11, 14...15: base = 62 + Double((h * 5) % 14)
        case 12...13: base = 48 + Double((h * 3) % 8)
        default: base = 30 + Double((h * 11) % 15)
        }
        let sc = Int(base)
        return HourScore(
            hour: Double(h),
            label: String(format: "%02d:00", h),
            score: sc,
            fs: [0.86, 0.78, base/100, 0.82, 0.9, 0.85],
            temp: 18 + Double(h % 8),
            water: 20 + Double(h % 6),
            press: 1012 + Double(h % 4),
            d3: 0.6,
            wind: 8 + Double(h % 5),
            dir: 135,
            code: h >= 6 && h <= 18 ? 2 : 1
        )
    }

    // 空数据场景
    static let emptyScores: [HourScore] = []

    // 构造一份可解码的天气响应（供预览 vm 派生字段使用）
    static let weather: WeatherResponse = {
        let dates = ["2026-12-08", "2026-12-09", "2026-12-10"]
        var times: [String] = []
        var temps: [Double] = []
        var hums: [Int] = []
        var press: [Double] = []
        var codes: [Int] = []
        var ws: [Double] = []
        var wd: [Int] = []
        var prec: [Double] = []
        for d in 0..<3 {
            for h in 0..<24 {
                times.append("\(dates[d])T\(String(format:"%02d", h)):00")
                temps.append(18 + Double((h + d) % 9))
                hums.append(55 + (h % 20))
                press.append(1012 + Double(h % 4))
                codes.append(h >= 6 && h <= 18 ? 2 : 1)
                ws.append(8 + Double(h % 5))
                wd.append(135)
                prec.append(0)
            }
        }
        let hourly = Hourly(time: times, temperature_2m: temps, relative_humidity_2m: hums,
                            pressure_msl: press, weather_code: codes, wind_speed_10m: ws,
                            wind_direction_10m: wd, precipitation: prec)
        let current = Current(time: times[36], temperature_2m: 20, relative_humidity_2m: 62,
                              pressure_msl: 1013, weather_code: 2, wind_speed_10m: 9,
                              wind_direction_10m: 135)
        let daily = Daily(time: dates, sunrise: ["06:52", "06:51", "06:50"],
                          sunset: ["18:04", "18:05", "18:06"],
                          temperature_2m_max: [24, 25, 23], temperature_2m_min: [14, 15, 13])
        return WeatherResponse(current: current, hourly: hourly, daily: daily)
    }()
}

// MARK: - 预览视图（五种状态 + 深色 + 动态字体）
#Preview("正常 · 浅色") {
    DashboardView()
        .environmentObject(ViewModel(preview: PreviewFixtures.scores))
}

#Preview("正常 · 深色") {
    DashboardView()
        .environmentObject(ViewModel(preview: PreviewFixtures.scores))
        .preferredColorScheme(.dark)
}

#Preview("加载中") {
    DashboardView()
        .environmentObject(ViewModel(preview: [], phase: .loading))
}

#Preview("空数据") {
    DashboardView()
        .environmentObject(ViewModel(preview: PreviewFixtures.emptyScores, phase: .empty))
}

#Preview("失败") {
    DashboardView()
        .environmentObject(ViewModel(preview: [], phase: .failed("网络连接超时，请检查网络后重试")))
}

#Preview("超大字体 · 无障碍") {
    DashboardView()
        .environmentObject(ViewModel(preview: PreviewFixtures.scores))
        .environment(\.dynamicTypeSize, .accessibility3)
}
