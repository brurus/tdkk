import SwiftUI

// MARK: - 资料来源详情
struct SourceView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Token.Space.lg) {
                GlassCard {
                    Label("六因子评分模型", systemImage: "brain.head.profile").foregroundStyle(Token.ink)
                        .font(.headline)
                    Text("水温 26% · 气压趋势 22% · 时段节律 15% · 风力风向 14% · 天气现象 13% · 昼夜温差·稳定度 10%。雷暴、暴雨、强风触发硬性否决。另依 2025 年实证加三项修正：高温低气压缺氧乘 0.72-0.90、过去 24h 热胁迫累积衰减、冷水型鱼种摄食峰冷移 0.8℃。")
                        .font(.subheadline).foregroundStyle(Token.sub)
                }

                GlassCard {
                    Label("资料来源 · 科普", systemImage: "book.closed").foregroundStyle(Token.ink)
                        .font(.headline)
                    Link("中国气象局《钓鱼看天气》", destination: URL(string: "https://www.cma.gov.cn/kppd/kppdqxyr/kppdshqx/201212/t20121212_195823.html")!)
                    Link("科普中国《水温、溶解氧与鱼群摄食》", destination: URL(string: "https://www.kepuchina.cn/article/articleinfo?ar_id=758842&business_type=100")!)
                    Link("中国天气网《钓鱼与气象》", destination: URL(string: "https://gd.weather.com.cn/yyqx/qxxw/11/1185028.shtml")!)
                    .font(.subheadline)
                    .tint(Token.accent)
                }

                GlassCard {
                    Label("资料来源 · 2025 学术文献", systemImage: "doc.text").foregroundStyle(Token.ink)
                        .font(.headline)
                    Link("温度对黑斑狗鱼摄食效率的影响（安徽农学通报 2025,31(23)，钟形温度响应）",
                         destination: URL(string: "https://doi.org/10.16377/j.cnki.issn1007-7731.2025.23.011")!)
                    Link("热胁迫下溪红点鲑觅食活动：高温抑制觅食、清晨短暂恢复（2025 年野外观测）",
                         destination: URL(string: "https://n.ebiotrade.com/newsf/2026-10/20261030082619301.htm")!)
                    Link("棕鲶冬季 3-4.5℃ 夜间捕食节律（Journal of Fish Biology 2025）",
                         destination: URL(string: "https://doi.org/10.1111/jfb.70189")!)
                    Link("鮸幼鱼摄食习性受底层水温、溶解氧调控（上海海洋大学学报 2025）",
                         destination: URL(string: "https://doi.org/10.12024/jsou.20250904928")!)
                    .font(.subheadline)
                    .tint(Token.accent)
                }

                GlassCard {
                    Label("资料来源 · 台钓鱼种专论", systemImage: "fish").foregroundStyle(Token.ink)
                        .font(.headline)
                    Link("鲫鱼池塘养殖投喂与水温节点（《农业工程技术》2025，20-28℃日投3次、>30℃改早晚）",
                         destination: URL(string: "http://www.nygcjs.cn/cn/article/pdf/preview/10.16815/j.cnki.11-5446/s.2025.19.052.pdf")!)
                    Link("常见淡水鱼溶氧阈值研究（中国水产科学研究院 2025：草鱼鲫<3mg/L摄食降70%、鲢鳙<4mg/L浮头）",
                         destination: URL(string: "https://m.toutiao.com/article/7635903102977884672")!)
                    Link("水温对鱼类的八大影响（广东水生动物卫生协会：鲤23-29℃摄食最旺、草鱼27-30℃、8℃停食）",
                         destination: URL(string: "http://www.gdaaah.com/article/detail/1059.html")!)
                    Link("黄颡鱼幼鱼摄食节律（西南大学学报：典型夜行性，摄食高峰20:00、低谷08:00）",
                         destination: URL(string: "http://hnxbl.cnjournals.net/hznydxzr/article/html/20060371")!)
                    Link("高温期水温投喂阈值指南（盐城水产科学研究院：28℃减料、32℃减半、36℃停料）",
                         destination: URL(string: "http://ycafs.cn/end.html?id=341")!)
                    .font(.subheadline)
                    .tint(Token.accent)
                }

                GlassCard {
                    Label("数据源", systemImage: "server.rack").foregroundStyle(Token.ink)
                        .font(.headline)
                    Link("Open-Meteo 气象 API（ECMWF/GFS 集合预报，含过去 48h 实况回填）",
                         destination: URL(string: "https://open-meteo.com/en/docs")!)
                    Link("WMO 天气代码表（4677 标准）",
                         destination: URL(string: "https://en.wikipedia.org/wiki/WMO_weather_codes")!)
                    .font(.subheadline)
                    .tint(Token.accent)
                }

                GlassCard {
                    Label("换算说明", systemImage: "info.circle").foregroundStyle(Token.ink)
                        .font(.headline)
                    Text("水温 = 48h 指数加权均温 85%（半天减半热惯性）+ 当前气温 15%，加手动修正。气压取海平面值，3h 变压 75% + 6h 变压 25% 判定趋势；水温响应采用高斯生理曲线，晨昏窗口随日出日落自适应，夜行鱼种启用夜间峰。")
                        .font(.subheadline).foregroundStyle(Token.sub)
                }
            }
            .padding(Token.Space.lg)
        }
        .background { PageBackdrop() }
        .navigationTitle("算法与资料")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 鱼种习性详情
struct FishDetailView: View {
    let key: String
    private var fish: Fish { Fish.all.first { $0.key == key } ?? Fish.all[0] }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Token.Space.lg) {
                GlassCard {
                    HStack {
                        Image(systemName: "fish.fill").font(.system(size: 34)).foregroundStyle(Token.accent)
                        VStack(alignment: .leading) {
                            Text(fish.name).font(.largeTitle.weight(.bold))
                            Text(fish.nocturnal ? "夜行 / 晨昏型" : "日行 / 晨昏型")
                                .font(.subheadline).foregroundStyle(Token.sub)
                        }
                    }
                }

                GlassCard {
                    Label("温度与时段", systemImage: "thermometer").foregroundStyle(Token.ink)
                        .font(.headline)
                    DetailRow(title: "最佳摄食水温", value: "\(Int(fish.best[0])) – \(Int(fish.best[1])) ℃")
                    DetailRow(title: "活跃水温区间", value: "\(Int(fish.active[0])) – \(Int(fish.active[1])) ℃")
                    DetailRow(title: "最佳出钓时段", value: fish.window)
                }

                GlassCard {
                    Label("习性与温度反应", systemImage: "leaf").foregroundStyle(Token.ink)
                        .font(.headline)
                    Text(fish.habit).font(.subheadline).foregroundStyle(Token.sub)
                }

                GlassCard {
                    Label("饵料与钓法", systemImage: "basket").foregroundStyle(Token.ink)
                        .font(.headline)
                    Text(fish.bait).font(.subheadline).foregroundStyle(Token.sub)
                }
            }
            .padding(Token.Space.lg)
        }
        .background { PageBackdrop() }
        .navigationTitle(fish.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct DetailRow: View {
    let title: String
    let value: String
    var body: some View {
        HStack(alignment: .top) {
            Text(title).font(.subheadline).foregroundStyle(Token.sub)
            Spacer()
            Text(value).font(.subheadline.weight(.semibold)).multilineTextAlignment(.trailing)
        }
    }
}
