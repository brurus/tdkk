import SwiftUI

// 容器视图：底部 Tab 双页（开口看板 / 算法与资料），统一注入 ViewModel。
// iOS 27：用 Tab API 构建标签栏，系统自动套 Liquid Glass 底栏材质。
struct ContentView: View {
    @StateObject private var vm = ViewModel()

    var body: some View {
        TabView {
            Tab("开口看板", systemImage: "fish.fill") {
                DashboardView()
            }
            Tab("鱼护", systemImage: "tray.full.fill") {
                NavigationStack {
                    CatchLogView()
                }
            }
            Tab("算法与资料", systemImage: "book.closed.fill") {
                NavigationStack {
                    SourceView()
                }
            }
        }
        .environmentObject(vm)
    }
}
