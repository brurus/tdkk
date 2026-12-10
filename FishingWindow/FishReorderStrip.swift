import SwiftUI

// iOS 27 可重排鱼种横滑：.reorderable 挂 ForEach，.reorderContainer 挂 LazyHStack，
// ReorderDifference 手动应用（系统未提供 Array.apply 便捷方法）。
@available(iOS 27.0, *)
struct FishReorderStrip: View {
    @ObservedObject var vm: ViewModel
    let namespace: Namespace.ID
    let reduceMotion: Bool

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: Token.Space.sm) {
                ForEach(vm.orderedFish) { f in
                    Button { vm.selectFish(f.key) } label: {
                        FishChip(fish: f, isSelected: vm.fishKey == f.key, reduceMotion: reduceMotion)
                            // glassEffectID 必须与 glassEffect 成对出现，否则形变不生效
                            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: Token.Radius.chip, style: .continuous))
                            .glassEffectID(f.key, in: namespace)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(f.name)，可拖动排序")
                }
                .reorderable()
            }
            .padding(.vertical, Token.Space.xs)
            .reorderContainer(for: Fish.self) { difference in
                applyOrder(difference)
            }
        }
        .scrollClipDisabled()
    }

    // 按 ReorderDifference 重排 fishOrder
    private func applyOrder(
        _ difference: ReorderDifference<Fish.ID, ReorderableSingleCollectionIdentifier>
    ) {
        let sourceIDs = Set(difference.sources)
        let moved = difference.sources.compactMap { id in
            vm.fishOrder.first { $0 == id }
        }
        var remaining = vm.fishOrder.filter { !sourceIDs.contains($0) }

        let insertionIndex: Int
        switch difference.destination.position {
        case .before(let destID):
            guard let idx = remaining.firstIndex(where: { $0 == destID }) else { return }
            insertionIndex = idx
        case .end:
            insertionIndex = remaining.endIndex
        default:
            insertionIndex = remaining.endIndex
        }
        remaining.insert(contentsOf: moved, at: insertionIndex)
        vm.applyFishReorder(remaining)
    }
}
