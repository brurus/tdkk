import SwiftUI

// MARK: - 鱼护页：出钓记录 + 评分模型回测统计
// 三段式：回测总览 → 分数分桶对照表 → 记录清单（左滑删除）。
struct CatchLogView: View {
    @EnvironmentObject var vm: ViewModel
    @State private var showForm = false
    // 表单输入
    @State private var fDate = Date()
    @State private var fPlace = ""
    @State private var fFish = "鲫鱼"
    @State private var fStart = 6
    @State private var fEnd = 10
    @State private var fCatch = 0
    @State private var fBite = "正常"

    private let biteLevels = ["爆口", "正常", "轻口", "无口"]
    private let hours = Array(0...24)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Token.Space.lg) {
                overviewCard
                bucketCard
                logCard
            }
            .padding(.horizontal, Token.Space.lg)
            .padding(.vertical, Token.Space.md)
        }
        .background { Color(.systemBackground) }
        .navigationTitle("鱼护")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { prepareForm(); showForm = true } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showForm) { formSheet }
        .onAppear { vm.loadLogs(); if fPlace.isEmpty { fPlace = vm.city } }
    }

    // MARK: 回测总览
    private var overviewCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: Token.Space.sm) {
                Label("模型可靠度回测", systemImage: "chart.bar.doc.horizontal")
                    .font(.headline).foregroundStyle(Token.ink)
                if vm.logs.count < 3 {
                    Text("已有 \(vm.logs.count) 条记录，攒到 3 条以上开始出统计")
                        .font(.subheadline).foregroundStyle(Token.sub)
                } else {
                    HStack(spacing: Token.Space.md) {
                        miniStat("场次", "\(vm.logs.count)")
                        miniStat("总渔获", "\(vm.logs.reduce(0) { $0 + $1.catchCount })")
                        miniStat("有口率", "\(Int(Double(vm.logs.filter { $0.bite != "无口" }.count) / Double(vm.logs.count) * 100))%")
                        if let r = vm.backtestR {
                            miniStat("相关系数 r", String(format: "%.2f", r))
                        }
                    }
                    if let r = vm.backtestR {
                        Text(reliabilityNote(r))
                            .font(.caption).foregroundStyle(Token.sub)
                    }
                }
            }
        }
    }

    private func miniStat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.body.weight(.semibold)).monospacedDigit().foregroundStyle(Token.ink)
            Text(label).font(.caption2).foregroundStyle(Token.faint)
        }
        .frame(maxWidth: .infinity)
    }

    private func reliabilityNote(_ r: Double) -> String {
        let ar = abs(r)
        if ar >= 0.7 { return r > 0 ? "分数与渔获强正相关——模型对你这边的水情很准" : "分数与渔获强负相关——建议反馈我调权重" }
        if ar >= 0.4 { return r > 0 ? "中等正相关，方向基本对" : "中等负相关，方向反了，建议记录更多样本" }
        return "相关性弱，模型分数和实际渔获关系不大，继续攒样本观察"
    }

    // MARK: 分桶对照表
    private var bucketCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: Token.Space.sm) {
                Label("分数段 × 实际渔获", systemImage: "tablecells")
                    .font(.headline).foregroundStyle(Token.ink)
                if vm.logs.filter({ $0.modelScore > 0 }).isEmpty {
                    Text("暂无带模型分数的记录，添加记录时 App 会自动附上当时段预测分")
                        .font(.subheadline).foregroundStyle(Token.sub)
                } else {
                    HStack {
                        Text("分数段").font(.caption2).foregroundStyle(Token.faint)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text("场次").font(.caption2).foregroundStyle(Token.faint).frame(width: 38)
                        Text("均渔获").font(.caption2).foregroundStyle(Token.faint).frame(width: 46)
                        Text("有口率").font(.caption2).foregroundStyle(Token.faint).frame(width: 46)
                    }
                    ForEach(vm.backtestBuckets) { b in
                        HStack {
                            Label(b.text, systemImage: b.color.symbol)
                                .font(.caption.weight(.medium)).foregroundStyle(b.color.color)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text("\(b.sessions)").font(.caption.monospacedDigit()).foregroundStyle(Token.ink).frame(width: 38)
                            Text(b.sessions == 0 ? "—" : String(format: "%.1f", b.avgCatch))
                                .font(.caption.monospacedDigit()).foregroundStyle(Token.ink).frame(width: 46)
                            Text(b.sessions == 0 ? "—" : "\(Int(b.biteRate * 100))%")
                                .font(.caption.monospacedDigit()).foregroundStyle(Token.ink).frame(width: 46)
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
    }

    // MARK: 记录清单
    private var logCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: Token.Space.sm) {
                Label("出钓记录", systemImage: "tray.full")
                    .font(.headline).foregroundStyle(Token.ink)
                if vm.logs.isEmpty {
                    Text("还没有记录。右上角 + 记一笔，回来复盘模型准不准")
                        .font(.subheadline).foregroundStyle(Token.sub)
                } else {
                    ForEach(vm.logs) { log in
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text("\(log.startHour):00 - \(log.endHour):00")
                                    .font(.subheadline.weight(.semibold)).monospacedDigit().foregroundStyle(Token.ink)
                                Spacer()
                                Text(levelText(log.modelScore))
                                    .font(.caption).foregroundStyle(levelColor(log.modelScore))
                            }
                            HStack(spacing: Token.Space.sm) {
                                Text(dateText(log.date)).font(.caption).foregroundStyle(Token.sub)
                                Text(log.fishName).font(.caption).foregroundStyle(Token.sub)
                                Text(log.place).font(.caption).foregroundStyle(Token.sub)
                                Spacer()
                                Text("\(log.catchCount) 条 · \(log.bite)")
                                    .font(.caption.weight(.medium)).foregroundStyle(Token.ink)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete { vm.deleteLog(at: $0) }
                }
            }
        }
    }

    private func dateText(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "MM/dd"; return f.string(from: d)
    }
    private func levelText(_ s: Int) -> String {
        s <= 0 ? "无预测" : Token.Level(score: s).text + " \(s)"
    }
    private func levelColor(_ s: Int) -> Color {
        s <= 0 ? Token.faint : Token.Level(score: s).color
    }

    // MARK: 新增记录表单
    private var formSheet: some View {
        NavigationStack {
            Form {
                Section("出钓信息") {
                    DatePicker("日期", selection: $fDate, displayedComponents: .date)
                    TextField("地点", text: $fPlace)
                    Picker("目标鱼种", selection: $fFish) {
                        ForEach(Fish.all, id: \.key) { Text($0.name).tag($0.name) }
                    }
                }
                Section("时段") {
                    Picker("开始", selection: $fStart) {
                        ForEach(hours, id: \.self) { Text("\($0):00").tag($0) }
                    }
                    Picker("结束", selection: $fEnd) {
                        ForEach(hours.filter { $0 > fStart }, id: \.self) { Text("\($0):00").tag($0) }
                    }
                }
                Section("渔获") {
                    Stepper("渔获 \(fCatch) 条", value: $fCatch, in: 0...200)
                    Picker("口情", selection: $fBite) {
                        ForEach(biteLevels, id: \.self) { Text($0) }
                    }.pickerStyle(.segmented)
                }
                if fEnd > fStart {
                    let inRange = vm.scores.filter { Double(fStart) <= $0.hour && $0.hour < Double(fEnd) }
                    if !inRange.isEmpty {
                        Section {
                            Label("该时段模型预测均分 \(inRange.reduce(0) { $0 + $1.score } / inRange.count) 分（自动附到记录）",
                                  systemImage: "sparkles")
                                .font(.caption).foregroundStyle(Token.accent)
                        }
                    }
                }
            }
            .navigationTitle("记一笔")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { showForm = false }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        vm.addLog(date: fDate, place: fPlace.isEmpty ? vm.city : fPlace,
                                  fishName: fFish, startHour: fStart, endHour: fEnd,
                                  catchCount: fCatch, bite: fBite)
                        showForm = false
                    }.fontWeight(.semibold)
                }
            }
        }
    }

    private func prepareForm() {
        fDate = Date(); fPlace = vm.city; fFish = vm.fish.name
        let now = Calendar.current.component(.hour, from: Date())
        fStart = max(0, min(now, 23)); fEnd = min(24, fStart + 4)
        fCatch = 0; fBite = "正常"
    }
}
