import Foundation

// MARK: - 鱼种知识库
struct Fish: Identifiable, Hashable {
    // 稳定 identity：用 key 而非 UUID，保证可重排列表与 ForEach 身份一致
    var id: String { key }
    let key: String
    let name: String
    let best: [Double]          // 最佳摄食水温 [低, 高]
    let active: [Double]        // 活跃水温区间 [低, 高]
    let nocturnal: Bool
    let season: [String: Double]
    let habit: String
    let bait: String
    let window: String

    static let all: [Fish] = [
        Fish(key:"crucian", name:"鲫鱼", best:[16,25], active:[6,28], nocturnal:false,
             season:["spring":1.10,"summer":0.88,"autumn":1.05,"winter":0.85],
             habit:"底层小型鱼，耐低温，4-5℃仍少量觅食，冬钓主力；>28℃热应激退深水。溶氧<3mg/L摄食降70%。喜静水草洞、群居、吃口轻。",
             bait:"腥香拉饵；冬季红虫/蚯蚓浓腥；夏季清淡奶香。调4钓2抓轻口。",
             window:"春秋全天可钓；夏季早晚；冬季仅晴天11-15点"),
        Fish(key:"carp", name:"鲤鱼", best:[22,28], active:[10,30], nocturnal:true,
             season:["spring":1.00,"summer":0.95,"autumn":1.10,"winter":0.45],
             habit:"底层大鱼，谨慎胆小，对气压极敏感；23-29℃摄食最旺，<13℃觅食大减，3-4℃停食，>30℃躲阴凉深水。喜溜边、钻坎位。",
             bait:"谷物香/螺香/发酵玉米麦粒、酒米；少用浓腥。调平水钓2-3目守底。",
             window:"暮春至初秋最佳；夏秋夜间活跃；气压平稳或缓升开口"),
        Fish(key:"grass", name:"草鱼", best:[25,30], active:[15,32], nocturnal:false,
             season:["spring":0.75,"summer":1.12,"autumn":1.00,"winter":0.15],
             habit:"中下层草食鱼，喜暖怕寒；27-30℃摄食最猛，<20℃口减，8℃以下停食，缺氧即上浮。黄昏后吃食量全天最大。",
             bait:"嫩草、玉米、麦粒、发酵谷麦、奶香搓饵；夏高温可钓离底10-20cm。",
             window:"初夏至初秋全天；正午高温找深水树荫"),
        Fish(key:"silver", name:"鲢鳙", best:[28,32], active:[22,35], nocturnal:false,
             season:["spring":0.25,"summer":1.15,"autumn":0.80,"winter":0.03],
             habit:"上层滤食鱼，极度喜高温高溶氧；溶氧<4mg/L即浮头不碰饵，全鱼种最敏感。<15℃难开口，<20℃基本停口。高温越热越活跃。",
             bait:"微酸微臭/蒜香/草莓香；钓浮，找溶氧高水层。",
             window:"盛夏全天主力；早晚溶氧高时口更猛"),
        Fish(key:"bream", name:"鳊鱼", best:[20,26], active:[12,30], nocturnal:false,
             season:["spring":1.00,"summer":1.00,"autumn":1.05,"winter":0.30],
             habit:"中层群居鱼，喜流水浅滩，吃口干脆；<12℃口轻，成群觅食易连杆。",
             bait:"奶香、麸皮香、嫩玉米；拉饵打频率聚群，调灵抓截口。",
             window:"春秋全天；夏季晨昏；水草多溶氧足处"),
        Fish(key:"yellow", name:"黄颡鱼", best:[22,28], active:[11,33], nocturnal:true,
             season:["spring":0.90,"summer":1.12,"autumn":1.00,"winter":0.20],
             habit:"夜行鱼，喜阴耐高温，摄食临界11-35℃；实验实证摄食高峰在日落后2小时（约20点），凌晨渐弱。白天藏深水障碍区，夜出浅滩。",
             bait:"鸡肝、蚯蚓、浓腥饵；夜钓近岸浅滩。",
             window:"夏季夜间爆发；暴雨闷热天白天也可"),
        Fish(key:"culter", name:"翘嘴", best:[18,30], active:[10,32], nocturnal:true,
             season:["spring":0.95,"summer":1.05,"autumn":1.05,"winter":0.40],
             habit:"中上层掠食鱼，开口温区极广，追饵凶猛；5℃仍有轻微口。晨昏炸水频繁。",
             bait:"活饵、亮片、腥香饵；钓浮或半水，早晚窗口。",
             window:"晨昏炸水期；秋冬中午偶有窗口"),
        Fish(key:"blackcarp", name:"青鱼", best:[22,28], active:[14,32], nocturnal:true,
             season:["spring":0.85,"summer":1.10,"autumn":1.00,"winter":0.25],
             habit:"底层大体型，22-28℃摄食最佳，16℃以下食欲明显变差，8℃以下冬眠；性懒、进窝慢，需重窝长守。",
             bait:"螺蛳、蚌肉、发酵谷麦；大饵重窝，守底不打频率。",
             window:"夏秋深水；夜间靠边觅食")
    ]
}

// MARK: - 天气代码表
struct WMOInfo { let name: String; let score: Double }
let WMO_TABLE: [Int: WMOInfo] = [
    0:WMOInfo(name:"晴",score:0.85), 1:WMOInfo(name:"晴间多云",score:0.95),
    2:WMOInfo(name:"多云",score:1.0), 3:WMOInfo(name:"阴",score:0.90),
    45:WMOInfo(name:"雾",score:0.40), 48:WMOInfo(name:"冻雾",score:0.30),
    51:WMOInfo(name:"毛毛雨",score:1.0), 53:WMOInfo(name:"毛毛雨",score:1.0),
    55:WMOInfo(name:"浓毛毛雨",score:0.92), 56:WMOInfo(name:"冻毛雨",score:0.30),
    57:WMOInfo(name:"冻毛雨",score:0.25), 61:WMOInfo(name:"小雨",score:0.95),
    63:WMOInfo(name:"中雨",score:0.62), 65:WMOInfo(name:"大雨",score:0.28),
    66:WMOInfo(name:"冻雨",score:0.25), 67:WMOInfo(name:"冻雨",score:0.20),
    71:WMOInfo(name:"小雪",score:0.35), 73:WMOInfo(name:"中雪",score:0.28),
    75:WMOInfo(name:"大雪",score:0.20), 77:WMOInfo(name:"米雪",score:0.38),
    80:WMOInfo(name:"阵雨",score:0.68), 81:WMOInfo(name:"强阵雨",score:0.45),
    82:WMOInfo(name:"暴雨",score:0.18), 85:WMOInfo(name:"阵雪",score:0.28),
    86:WMOInfo(name:"强阵雪",score:0.18), 95:WMOInfo(name:"雷暴",score:0.08),
    96:WMOInfo(name:"雷暴伴冰雹",score:0.05), 99:WMOInfo(name:"雷暴伴强冰雹",score:0.03)
]

// MARK: - 天气接口数据模型
struct WeatherResponse: Decodable {
    let current: Current
    let hourly: Hourly
    let daily: Daily
}
struct Current: Decodable {
    let time: String
    let temperature_2m: Double
    let relative_humidity_2m: Int
    let pressure_msl: Double?
    let weather_code: Int
    let wind_speed_10m: Double
    let wind_direction_10m: Int
}
struct Hourly: Decodable {
    let time: [String]
    let temperature_2m: [Double]
    let relative_humidity_2m: [Int]
    let pressure_msl: [Double]?
    let weather_code: [Int]
    let wind_speed_10m: [Double]
    let wind_direction_10m: [Int]
    let precipitation: [Double]
}
struct Daily: Decodable {
    let time: [String]
    let sunrise: [String]
    let sunset: [String]
    let temperature_2m_max: [Double]
    let temperature_2m_min: [Double]
}
struct GeocodeResponse: Decodable { let results: [GeoResult]? }
struct GeoResult: Decodable, Identifiable {
    let id: Int
    let name: String          // 区 / 县 / 地级市名
    let latitude: Double
    let longitude: Double
    let admin1: String?       // 省 / 直辖市
    let admin2: String?       // 地级市（直辖辖区与 admin1 同名）
    let country: String?

    // 省 · 市 · 区 三级显示，去掉重复段（直辖市的 admin2 与 admin1 同名）
    var placeLabel: String {
        var parts: [String] = []
        if let a1 = admin1, !a1.isEmpty { parts.append(a1) }
        if let a2 = admin2, !a2.isEmpty, a2 != admin1 { parts.append(a2) }
        if !name.isEmpty, parts.last != name { parts.append(name) }
        return parts.joined(separator: " · ")
    }
}

// 反向地理编码结果（GPS 定位用）
struct PlaceLabel {
    let province: String?
    let city: String?
    let district: String?

    var display: String {
        var parts: [String] = []
        if let p = province, !p.isEmpty, p != city { parts.append(p) }
        if let c = city, !c.isEmpty, c != district { parts.append(c) }
        if let d = district, !d.isEmpty { parts.append(d) }
        return parts.isEmpty ? "当前位置" : parts.joined(separator: " · ")
    }
}

// MARK: - 逐小时评分结果
struct HourScore: Identifiable {
    let id = UUID()
    let hour: Double
    let label: String
    let score: Int
    let fs: [Double]        // 六因子得分 0-1
    let temp: Double        // 气温
    let water: Double       // 估算水温
    let press: Double       // 海平面气压
    let d3: Double          // 3小时变压
    let wind: Double        // km/h
    let dir: Double         // 风向度
    let code: Int

    init(hour: Double, label: String, score: Int, fs: [Double], temp: Double,
         water: Double, press: Double, d3: Double, wind: Double, dir: Double, code: Int) {
        self.hour = hour; self.label = label; self.score = score; self.fs = fs
        self.temp = temp; self.water = water; self.press = press; self.d3 = d3
        self.wind = wind; self.dir = dir; self.code = code
    }

    var grade: Grade { Grade(score: score) }
}
struct Grade {
    let key: String
    let text: String
    let color: String
    init(score: Int) {
        if score >= 78 { key="gold"; text="黄金窗口"; color="#e69138" }
        else if score >= 62 { key="good"; text="开口期"; color="#2e9e5b" }
        else if score >= 45 { key="ok"; text="轻口/一般"; color="#8fa88f" }
        else { key="bad"; text="垃圾时间"; color="#b5564a" }
    }
}
struct WindowGroup_: Identifiable {
    let id = UUID()
    let key: String
    var items: [HourScore]
    init(key: String, items: [HourScore]) { self.key = key; self.items = items }
}

// MARK: - 当前气象摘要（iOS 天气式分层：一眼层 + 扫读层）
struct WeatherDigest {
    let tempText: String      // 超大薄体温度 "3.2°"
    let condName: String      // 天况 "晴"
    let waterText: String     // "1.8 ℃"
    let pressText: String     // "1023.4"
    let pressDelta: Double    // 3h 变压，+0.6 / -1.2
    let windText: String      // "东北风 4.2 km/h"
    let windDeg: Double       // 风向度
    let srText: String        // "07:26"
    let ssText: String        // "16:49"
    let diffText: String      // "8.2 ℃"
    let diffNote: String      // "偏大 · 鱼层起伏"
    let seasonText: String    // "冬季"
    let fishText: String      // "鲫鱼"
}

// MARK: - 出钓记录（鱼护）：用于回测评分模型
struct CatchRecord: Codable, Identifiable {
    let id: UUID
    let date: Date          // 出钓日期
    let place: String       // 地点（市/区）
    let fishName: String    // 目标鱼种
    let startHour: Int      // 出钓开始（24h 制）
    let endHour: Int        // 出钓结束（> startHour）
    let catchCount: Int     // 渔获条数
    let bite: String        // 口情：爆口 / 正常 / 轻口 / 无口
    let modelScore: Int     // 该时段模型平均分（0 = 当时段无预测数据）

    init(date: Date, place: String, fishName: String,
         startHour: Int, endHour: Int, catchCount: Int,
         bite: String, modelScore: Int) {
        self.id = UUID(); self.date = date; self.place = place
        self.fishName = fishName; self.startHour = startHour; self.endHour = endHour
        self.catchCount = catchCount; self.bite = bite; self.modelScore = modelScore
    }
}
