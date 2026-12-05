import SwiftUI
import UniformTypeIdentifiers

struct BOMPanel: View {
    @Bindable var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var showMaterials = false
    @State private var showImporter = false
    @State private var showImportAlert = false
    @State private var importMessage = ""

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
                    Menu {
                        Button {
                            showMaterials = true
                        } label: {
                            Label("Materials", systemImage: "square.stack.3d.up")
                        }
                        Button {
                            showImporter = true
                        } label: {
                            Label("Import Overrides", systemImage: "square.and.arrow.down")
                        }
                        if let url = model.exportBOMOverrides() {
                            ShareLink(item: url) {
                                Label("Export JSON", systemImage: "doc.text")
                            }
                        }
                        if let csv = model.exportBOMOverridesCSV() {
                            ShareLink(item: csv) {
                                Label("Export CSV", systemImage: "tablecells")
                            }
                        }
                    } label: {
                        Label("Tools", systemImage: "ellipsis.circle")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.json, .commaSeparatedText]
            ) { result in
                switch result {
                case .success(let url):
                    let accessed = url.startAccessingSecurityScopedResource()
                    defer {
                        if accessed { url.stopAccessingSecurityScopedResource() }
                    }
                    do {
                        let summary: (quantities: Int, materials: Int, created: Int)
                        if url.pathExtension.lowercased() == "csv" {
                            summary = try model.importBOMOverridesCSV(from: url)
                        } else {
                            summary = try model.importBOMOverrides(from: url)
                        }
                        importMessage = L10n.format(
                            "Updated %d quantities and %d materials.",
                            summary.quantities,
                            summary.materials
                        )
                        if summary.created > 0 {
                            importMessage += " " + L10n.format(
                                "Created %d materials.",
                                summary.created
                            )
                        }
                    } catch {
                        importMessage = error.localizedDescription
                    }
                case .failure(let error):
                    importMessage = error.localizedDescription
                }
                showImportAlert = true
            }
            .alert("BOM Overrides", isPresented: $showImportAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(importMessage)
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
                    let aggregate = model.bomAggregate(for: node)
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
                Menu {
                    ForEach(0...20, id: \.self) { quantity in
                        Button {
                            model.setBOMQuantity(nodeID: node.id, quantity: quantity)
                        } label: {
                            if model.bomQuantity(for: node) == quantity {
                                Label("Qty \(quantity)", systemImage: "checkmark")
                            } else {
                                Text("Qty \(quantity)")
                            }
                        }
                    }
                } label: {
                    Text("Qty \(model.bomQuantity(for: node))")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(.white.opacity(0.08), in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 2)
    }
}
