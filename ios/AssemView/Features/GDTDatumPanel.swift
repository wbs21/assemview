import SwiftUI

struct GDTDatumPanel: View {
    @Bindable var model: AppModel
    let datum: GDTDatum
    @Environment(\.dismiss) private var dismiss
    @State private var x: Double
    @State private var y: Double
    @State private var angle: Double
    @State private var active: Bool

    init(model: AppModel, datum: GDTDatum) {
        self._model = Bindable(wrappedValue: model)
        self.datum = datum
        self._x = State(initialValue: datum.x)
        self._y = State(initialValue: datum.y)
        self._angle = State(initialValue: datum.angle)
        self._active = State(initialValue: datum.isActive)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    numberRow("Origin X", value: $x)
                    numberRow("Origin Y", value: $y)
                    numberRow("Rotation", value: $angle, suffix: "°")
                    if datum.label == "C" {
                        Toggle("Use in Position Frame", isOn: $active)
                    }
                } header: {
                    Text("Datum \(datum.label)")
                } footer: {
                    Text("Datum A defines the position origin. Datum B defines the rotation used by position tolerances.")
                }

                Section {
                    Button("Reset Datum", role: .destructive) {
                        x = 0
                        y = 0
                        angle = 0
                    }
                }
            }
            .navigationTitle("Datum \(datum.label)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        model.setGDTDatum(
                            GDTDatum(label: datum.label, x: x, y: y, angle: angle, active: active)
                        )
                        dismiss()
                    }
                }
            }
        }
    }

    private func numberRow(
        _ title: LocalizedStringKey,
        value: Binding<Double>,
        suffix: String = "mm"
    ) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField(
                "0",
                value: value,
                format: .number.precision(.fractionLength(0...3))
            )
            .keyboardType(.numbersAndPunctuation)
            .multilineTextAlignment(.trailing)
            .frame(width: 86)
            Text(suffix)
                .foregroundStyle(.secondary)
        }
    }
}
