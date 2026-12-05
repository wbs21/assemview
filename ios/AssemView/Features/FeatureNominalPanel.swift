import SwiftUI

struct FeatureNominalPanel: View {
    @Bindable var model: AppModel
    let feature: SectionFeature
    @Environment(\.dismiss) private var dismiss
    @State private var nominal: Double
    @State private var upperTolerance: Double
    @State private var lowerTolerance: Double

    init(model: AppModel, feature: SectionFeature) {
        self._model = Bindable(wrappedValue: model)
        self.feature = feature
        let existing = model.featureNominal(featureID: feature.id)
        self._nominal = State(initialValue: existing?.nominal ?? feature.measuredValue ?? 0)
        self._upperTolerance = State(initialValue: existing?.upperTolerance ?? 0.1)
        self._lowerTolerance = State(initialValue: existing?.lowerTolerance ?? 0.1)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Feature") {
                    LabeledContent("Type", value: feature.kind)
                    LabeledContent("Size", value: feature.sizeText)
                    LabeledContent(
                        "Measured",
                        value: feature.measuredValue.map { String(format: "%.3f mm", $0) } ?? "—"
                    )
                    LabeledContent("Center", value: feature.centerText)
                }

                Section {
                    numberRow("Nominal", value: $nominal)
                    numberRow("Upper Tolerance", value: $upperTolerance, prefix: "+")
                    numberRow("Lower Tolerance", value: $lowerTolerance, prefix: "-")
                } header: {
                    Text("Nominal")
                } footer: {
                    Text("Nominal values are stored per model and section feature. A nominal overrides the geometric tolerance status.")
                }

                Section("Status") {
                    HStack {
                        Text("Nominal Deviation")
                        Spacer()
                        Text(deviationText)
                            .monospacedDigit()
                    }
                    HStack {
                        Text("Result")
                        Spacer()
                        Text(resultText)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(resultColor)
                    }
                }

                Section {
                    Button {
                        model.clearFeatureNominal(featureID: feature.id)
                        dismiss()
                    } label: {
                        Label("Reset Nominal", systemImage: "arrow.counterclockwise")
                    }
                    .disabled(model.featureNominal(featureID: feature.id) == nil)
                }
            }
            .navigationTitle("Nominal Dimension")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        model.setFeatureNominal(
                            featureID: feature.id,
                            nominal: nominal,
                            upperTolerance: upperTolerance,
                            lowerTolerance: lowerTolerance
                        )
                        dismiss()
                    }
                    .disabled(feature.measuredValue == nil || nominal <= 0 || upperTolerance < 0 || lowerTolerance < 0)
                }
            }
        }
    }

    private func numberRow(_ title: LocalizedStringKey, value: Binding<Double>, prefix: String = "") -> some View {
        HStack {
            Text(title)
            Spacer()
            if !prefix.isEmpty {
                Text(prefix)
                    .foregroundStyle(.secondary)
            }
            TextField(
                "mm",
                value: value,
                format: .number.precision(.fractionLength(0...3))
            )
            .keyboardType(.decimalPad)
            .multilineTextAlignment(.trailing)
            .frame(width: 86)
            Text("mm")
                .foregroundStyle(.secondary)
        }
    }

    private var nominalDeviation: Double? {
        guard let measured = feature.measuredValue else { return nil }
        return measured - nominal
    }

    private var deviationText: String {
        guard let nominalDeviation else { return "—" }
        return String(format: "%+.3f mm", nominalDeviation)
    }

    private var resultText: String {
        guard let nominalDeviation else { return "—" }
        if nominalDeviation > upperTolerance + 1e-9 || nominalDeviation < -lowerTolerance - 1e-9 {
            return L10n.text("NOM FAIL")
        }
        return L10n.text("PASS")
    }

    private var resultColor: Color {
        guard let nominalDeviation else { return .secondary }
        if nominalDeviation > upperTolerance + 1e-9 || nominalDeviation < -lowerTolerance - 1e-9 {
            return .red
        }
        return .green
    }
}
