import SwiftUI
import UniformTypeIdentifiers

struct ReferencePresetPanel: View {
    @Bindable var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var showImporter = false

    var body: some View {
        NavigationStack {
            Group {
                if model.referencePresets.isEmpty {
                    ContentUnavailableView(
                        "No reference presets",
                        systemImage: "bookmark",
                        description: Text("Pick a reference in Angle mode, then Save Reference.")
                    )
                } else {
                    List {
                        ForEach(model.referencePresets) { preset in
                            Button {
                                model.beginRenamingReferencePreset(preset)
                            } label: {
                                row(preset)
                            }
                            .buttonStyle(.plain)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    model.deleteReferencePreset(preset)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Presets")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Import") {
                        showImporter = true
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if let exportURL = model.exportReferencePresetsJSON() {
                        ShareLink(item: exportURL) {
                            Label("Export", systemImage: "square.and.arrow.up")
                        }
                    }
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                if case .success(let urls) = result, let url = urls.first {
                    model.importReferencePresets(from: url)
                }
            }
            .alert("Rename Preset", isPresented: $model.isRenamePresetPromptPresented) {
                TextField("Name", text: $model.renamePresetName)
                Button("Save") {
                    model.renameReferencePreset()
                }
                Button("Cancel", role: .cancel) {
                    model.renamePresetID = nil
                    model.renamePresetName = ""
                }
            } message: {
                Text("Choose a name for this reference direction.")
            }
        }
    }

    private func row(_ preset: ReferencePreset) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(preset.name)
                .font(.system(size: 15, weight: .semibold))
            Text(directionText(preset.direction))
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private func directionText(_ direction: [Double]) -> String {
        let values = direction.map { String(format: "%.3f", $0) }.joined(separator: ", ")
        return "[\(values)]"
    }
}
