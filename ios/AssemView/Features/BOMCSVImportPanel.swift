import SwiftUI

struct BOMCSVImportPanel: View {
    @Bindable var model: AppModel
    let document: BOMCSVDocument
    @Environment(\.dismiss) private var dismiss
    @State private var mapping: BOMCSVColumnMapping
    @State private var status: String?

    init(model: AppModel, document: BOMCSVDocument) {
        self._model = Bindable(wrappedValue: model)
        self.document = document
        self._mapping = State(initialValue: document.suggestedMapping)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Source") {
                    LabeledContent("Rows", value: "\(document.rows.count)")
                    LabeledContent(
                        "Header",
                        value: document.hasHeader ? L10n.text("Detected") : L10n.text("None")
                    )
                }

                Section("Column Mapping") {
                    mappingPicker("Node ID", binding: $mapping.nodeID)
                    mappingPicker("Name", binding: $mapping.name)
                    mappingPicker("Path", binding: $mapping.path)
                    mappingPicker("Quantity", binding: $mapping.quantity)
                    mappingPicker("Material", binding: $mapping.material)
                    mappingPicker("Material ID", binding: $mapping.materialID)
                    mappingPicker("Density", binding: $mapping.density)
                }

                Section("Preview") {
                    ForEach(Array(document.rows.prefix(3).enumerated()), id: \.offset) { _, row in
                        Text(row.joined(separator: "  ·  "))
                            .font(.system(size: 10, weight: .regular, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }

                Section {
                    Button {
                        do {
                            let result = try model.importBOMOverridesCSV(document: document, mapping: mapping)
                            var message = L10n.format(
                                "Updated %d quantities and %d materials.",
                                result.quantities,
                                result.materials
                            )
                            if result.created > 0 {
                                message += " " + L10n.format("Created %d materials.", result.created)
                            }
                            status = message
                        } catch {
                            status = error.localizedDescription
                        }
                    } label: {
                        Label("Import", systemImage: "square.and.arrow.down")
                    }
                    if let status {
                        Text(status)
                            .font(.system(size: 10, weight: .regular))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Import BOM CSV")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func mappingPicker(_ title: LocalizedStringKey, binding: Binding<Int?>) -> some View {
        Picker(title, selection: binding) {
            Text("—").tag(Int?.none)
            ForEach(Array(document.headers.enumerated()), id: \.offset) { index, header in
                Text(header.isEmpty ? L10n.format("Column %d", index + 1) : header)
                    .tag(Int?.some(index))
            }
        }
    }
}
