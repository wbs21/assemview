import SwiftUI

struct BOMPanel: View {
    @Bindable var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var showMaterials = false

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
                ToolbarItem(placement: .topBarLeading) {
                    Button("Materials") {
                        showMaterials = true
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showMaterials) {
                MaterialPanel(model: model)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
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
                        Menu {
                            Button("Use STEP Material") {
                                model.setMaterialOverride(nodeID: node.id, materialID: nil)
                            }
                            Divider()
                            ForEach(model.materialEntries) { entry in
                                Button {
                                    model.setMaterialOverride(nodeID: node.id, materialID: entry.id)
                                } label: {
                                    if model.materialOverrideID(for: node) == entry.id {
                                        Label("\(entry.name) · \(String(format: "%.2f", entry.density)) g/cm³", systemImage: "checkmark")
                                    } else {
                                        Text("\(entry.name) · \(String(format: "%.2f", entry.density)) g/cm³")
                                    }
                                }
                            }
                        } label: {
                            HStack(spacing: 2) {
                                Text(model.bomMaterial(for: node) ?? "—")
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.system(size: 7, weight: .bold))
                            }
                        }
                        .buttonStyle(.plain)
                        if let volume = node.volume {
                            Text(String(format: "%.1f cm³", volume / 1000.0))
                        }
                        if let mass = model.bomMass(for: node) {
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
