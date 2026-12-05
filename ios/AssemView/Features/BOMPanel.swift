import SwiftUI

struct BOMPanel: View {
    @Bindable var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if model.roots.isEmpty {
                    ContentUnavailableView(
                        "No BOM available",
                        systemImage: "square.stack.3d.up"
                    )
                } else {
                    List {
                        OutlineGroup(model.roots, children: \.children) { node in
                            BOMNodeRow(node: node, model: model)
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("BOM Hierarchy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private struct BOMNodeRow: View {
    let node: AssemblyNode
    let model: AppModel

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: node.isPart ? "cube" : "square.stack.3d.up")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(node.isPart ? Color.secondary : Color.accentColor)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 3) {
                Text(node.name)
                    .font(.system(size: 14, weight: node.isPart ? .regular : .semibold))
                if node.isPart {
                    HStack(spacing: 8) {
                        Text(node.material ?? "—")
                        if let volume = node.volume {
                            Text(String(format: "%.1f cm³", volume / 1000.0))
                        }
                        if let mass = node.mass {
                            Text(String(format: "%.1f g", mass))
                        }
                    }
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                } else {
                    let aggregate = model.bomAggregate(for: node)
                    HStack(spacing: 8) {
                        Text(L10n.format("%d items", aggregate.quantity))
                        if let volume = aggregate.volumeCM3 {
                            Text(String(format: "%.1f cm³", volume))
                        }
                        if let mass = aggregate.massGrams {
                            Text(String(format: "%.1f g", mass))
                        }
                    }
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                }
            }
            Spacer(minLength: 4)
            if node.isPart {
                Text("Qty 1")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(.white.opacity(0.08), in: Capsule())
            }
        }
        .padding(.vertical, 2)
    }
}
