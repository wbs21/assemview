import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct BOMTableEditor: View {
    @Bindable var model: AppModel
    @State private var showImporter = false
    @State private var csvDocument: BOMCSVDocument?
    @State private var statusMessage: String?

    var body: some View {
        List {
            Section {
                LabeledContent("Parts", value: "\(model.allPartNodes().count)")
                LabeledContent(
                    "Overridden Quantities",
                    value: "\(model.allPartNodes().filter { model.bomQuantity(for: $0) != 1 }.count)"
                )
                LabeledContent(
                    "Material Overrides",
                    value: "\(model.allPartNodes().filter { model.materialOverrideID(for: $0) != nil }.count)"
                )
                Button(role: .destructive) {
                    model.clearAllBOMQuantities()
                    statusMessage = L10n.text("All quantity overrides reset.")
                } label: {
                    Label("Reset All Quantities", systemImage: "arrow.counterclockwise")
                }
                Button(role: .destructive) {
                    model.clearAllMaterialOverrides()
                    statusMessage = L10n.text("All material overrides reset.")
                } label: {
                    Label("Reset All Material Overrides", systemImage: "paintbrush")
                }
            } header: {
                Text("Batch Edit")
            }

            Section("Parts") {
                ForEach(model.allPartNodes()) { node in
                    BOMTableRow(node: node, model: model)
                }
            }

            if let statusMessage {
                Section {
                    Text(statusMessage)
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("BOM Table")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        showImporter = true
                    } label: {
                        Label("Import Overrides", systemImage: "square.and.arrow.down")
                    }
                    Button {
                        guard let text = UIPasteboard.general.string,
                              let document = model.bomCSVDocument(from: text) else {
                            statusMessage = L10n.text("The clipboard does not contain a valid BOM table.")
                            return
                        }
                        csvDocument = document
                    } label: {
                        Label("Paste Clipboard", systemImage: "doc.on.clipboard")
                    }
                    if let json = model.exportBOMOverrides() {
                        ShareLink(item: json) {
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
        }
        .sheet(item: $csvDocument) { document in
            BOMCSVImportPanel(model: model, document: document)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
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
                    if url.pathExtension.lowercased() == "csv" {
                        csvDocument = try model.bomCSVDocument(from: url)
                        return
                    }
                    let summary = try model.importBOMOverrides(from: url)
                    var message = L10n.format(
                        "Updated %d quantities and %d materials.",
                        summary.quantities,
                        summary.materials
                    )
                    if summary.created > 0 {
                        message += " " + L10n.format("Created %d materials.", summary.created)
                    }
                    statusMessage = message
                } catch {
                    statusMessage = error.localizedDescription
                }
            case .failure(let error):
                statusMessage = error.localizedDescription
            }
        }
    }
}

private struct BOMTableRow: View {
    let node: AssemblyNode
    let model: AppModel

    var body: some View {
        let aggregate = model.bomAggregate(for: node)
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(node.name)
                        .font(.system(size: 14, weight: .medium))
                    Text(model.bomPath(for: node))
                        .font(.system(size: 9, weight: .regular))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Stepper(
                    value: Binding(
                        get: { model.bomQuantity(for: node) },
                        set: { model.setBOMQuantity(nodeID: node.id, quantity: $0) }
                    ),
                    in: 0...999
                ) {
                    Text("Qty \(model.bomQuantity(for: node))")
                        .font(.system(size: 11, weight: .semibold))
                        .monospacedDigit()
                }
                .fixedSize()
            }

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
                                Label(
                                    "\(entry.name) · \(String(format: "%.2f", entry.density)) g/cm³",
                                    systemImage: "checkmark"
                                )
                            } else {
                                Text("\(entry.name) · \(String(format: "%.2f", entry.density)) g/cm³")
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 3) {
                        Text(model.bomMaterial(for: node) ?? "—")
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 7, weight: .bold))
                    }
                    .font(.system(size: 10, weight: .medium))
                }
                .buttonStyle(.plain)

                Spacer(minLength: 4)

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
        .padding(.vertical, 3)
    }
}
