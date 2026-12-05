import SwiftUI

struct MaterialPanel: View {
    @Bindable var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(Array(model.materialEntries.enumerated()), id: \.element.id) { index, entry in
                    VStack(alignment: .leading, spacing: 6) {
                        TextField(
                            "Material Name",
                            text: Binding(
                                get: { model.materialEntries[index].name },
                                set: { model.materialEntries[index].name = $0 }
                            )
                        )
                        .font(.system(size: 15, weight: .semibold))
                        HStack {
                            Text("Density")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(.secondary)
                            Spacer()
                            TextField(
                                "g/cm³",
                                value: Binding(
                                    get: { model.materialEntries[index].density },
                                    set: { model.materialEntries[index].density = $0 }
                                ),
                                format: .number.precision(.fractionLength(0...3))
                            )
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 90)
                            Text("g/cm³")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            model.materialEntries.remove(at: index)
                            model.saveMaterialEntries()
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Materials")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        model.materialEntries.append(
                            MaterialEntry(
                                id: UUID().uuidString,
                                name: L10n.format("Material %d", model.materialEntries.count + 1),
                                density: 1.0
                            )
                        )
                        model.saveMaterialEntries()
                    } label: {
                        Label("Add Material", systemImage: "plus")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .onChange(of: model.materialEntries) {
                model.saveMaterialEntries()
            }
        }
    }
}
