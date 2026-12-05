import SwiftUI

struct FeatureNominalPanel: View {
    @Bindable var model: AppModel
    let feature: SectionFeature
    @Environment(\.dismiss) private var dismiss

    @State private var sizeEnabled: Bool
    @State private var nominal: Double
    @State private var upperTolerance: Double
    @State private var lowerTolerance: Double

    @State private var gdtEnabled: Bool
    @State private var gdtType: GDTFrameType
    @State private var gdtTolerance: Double
    @State private var gdtModifier: GDTMaterialModifier
    @State private var datumA: String
    @State private var datumB: String
    @State private var datumC: String
    @State private var nominalX: Double
    @State private var nominalY: Double

    init(model: AppModel, feature: SectionFeature) {
        self._model = Bindable(wrappedValue: model)
        self.feature = feature
        let size = model.featureNominal(featureID: feature.id)
        let gdt = model.gdtFrame(featureID: feature.id)
        let actual = feature.center.map { model.datumCoordinates(for: $0) }

        self._sizeEnabled = State(initialValue: size != nil)
        self._nominal = State(initialValue: size?.nominal ?? feature.measuredValue ?? 0)
        self._upperTolerance = State(initialValue: size?.upperTolerance ?? 0.1)
        self._lowerTolerance = State(initialValue: size?.lowerTolerance ?? 0.1)

        self._gdtEnabled = State(initialValue: gdt != nil)
        self._gdtType = State(initialValue: gdt?.type ?? .position)
        self._gdtTolerance = State(initialValue: gdt?.tolerance ?? 0.1)
        self._gdtModifier = State(initialValue: gdt?.modifier ?? .rfs)
        self._datumA = State(initialValue: gdt?.datumA ?? "A")
        self._datumB = State(initialValue: gdt?.datumB ?? "B")
        self._datumC = State(initialValue: gdt?.datumC ?? "")
        self._nominalX = State(initialValue: gdt?.nominalX ?? actual?.x ?? 0)
        self._nominalY = State(initialValue: gdt?.nominalY ?? actual?.y ?? 0)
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
                    Toggle("Use Size Nominal", isOn: $sizeEnabled)
                    if sizeEnabled {
                        numberRow("Nominal", value: $nominal)
                        numberRow("Upper Tolerance", value: $upperTolerance, prefix: "+")
                        numberRow("Lower Tolerance", value: $lowerTolerance, prefix: "-")
                        HStack {
                            Text("Nominal Deviation")
                            Spacer()
                            Text(deviationText)
                                .monospacedDigit()
                                .foregroundStyle(sizeResultColor)
                        }
                    }
                } header: {
                    Text("Size Nominal")
                } footer: {
                    Text("A size nominal takes precedence over the geometric profile tolerance.")
                }

                Section {
                    Toggle("Enable GD&T Frame", isOn: $gdtEnabled)
                    if gdtEnabled {
                        Picker("Type", selection: $gdtType) {
                            ForEach(GDTFrameType.allCases) { type in
                                Text("\(type.symbol)  \(type.title)").tag(type)
                            }
                        }
                        numberRow("Tolerance", value: $gdtTolerance)
                        Picker("Modifier", selection: $gdtModifier) {
                            ForEach(GDTMaterialModifier.allCases) { modifier in
                                Text(modifier.symbol.isEmpty ? modifier.title : "\(modifier.symbol)  \(modifier.title)").tag(modifier)
                            }
                        }
                        HStack {
                            Text("Datum A")
                            Spacer()
                            TextField("A", text: $datumA)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 80)
                        }
                        HStack {
                            Text("Datum B")
                            Spacer()
                            TextField("B", text: $datumB)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 80)
                        }
                        HStack {
                            Text("Datum C")
                            Spacer()
                            TextField("C", text: $datumC)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 80)
                        }
                        numberRow("Nominal X", value: $nominalX)
                        numberRow("Nominal Y", value: $nominalY)
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Frame Preview")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(.secondary)
                            Text(frameText)
                                .font(.system(size: 15, weight: .semibold, design: .monospaced))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4)
                                        .stroke(.primary.opacity(0.5), lineWidth: 1)
                                )
                        }
                        if gdtType == .position, let position = positionResult {
                            HStack {
                                Text("True Position")
                                Spacer()
                                Text(String(format: "⌀%.3f mm", position.truePosition))
                                    .monospacedDigit()
                                    .foregroundStyle(position.passed ? Color.green : Color.red)
                            }
                        }
                    }
                } header: {
                    Text("GD&T Frame")
                } footer: {
                    Text("Position uses datum A as origin, datum B as rotation and optional datum C as a secondary shift. Form results are evaluated against the sampled section after saving.")
                }

                Section {
                    Button {
                        model.clearFeatureNominal(featureID: feature.id)
                        model.clearGDTFrame(featureID: feature.id)
                        dismiss()
                    } label: {
                        Label("Reset Nominal", systemImage: "arrow.counterclockwise")
                    }
                    .disabled(model.featureNominal(featureID: feature.id) == nil && model.gdtFrame(featureID: feature.id) == nil)
                }
            }
            .navigationTitle("Tolerance & GD&T")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(!canSave)
                }
            }
        }
    }

    private func save() {
        if sizeEnabled, nominal > 0 {
            model.setFeatureNominal(
                featureID: feature.id,
                nominal: nominal,
                upperTolerance: upperTolerance,
                lowerTolerance: lowerTolerance
            )
        } else {
            model.clearFeatureNominal(featureID: feature.id)
        }
        if gdtEnabled, gdtTolerance > 0, feature.center != nil {
            model.setGDTFrame(
                featureID: feature.id,
                frame: FeatureGDT(
                    type: gdtType,
                    tolerance: gdtTolerance,
                    modifier: gdtModifier,
                    datumA: datumA.trimmingCharacters(in: .whitespacesAndNewlines),
                    datumB: datumB.trimmingCharacters(in: .whitespacesAndNewlines),
                    datumC: datumC.trimmingCharacters(in: .whitespacesAndNewlines),
                    nominalX: nominalX,
                    nominalY: nominalY
                )
            )
        } else {
            model.clearGDTFrame(featureID: feature.id)
        }
        dismiss()
    }

    private var canSave: Bool {
        if sizeEnabled && (feature.measuredValue == nil || nominal <= 0) { return false }
        if upperTolerance < 0 || lowerTolerance < 0 { return false }
        if gdtEnabled && (gdtTolerance <= 0 || feature.center == nil) { return false }
        return true
    }

    private var nominalDeviation: Double? {
        guard let measured = feature.measuredValue, sizeEnabled else { return nil }
        return measured - nominal
    }

    private var deviationText: String {
        guard let nominalDeviation else { return "—" }
        return String(format: "%+.3f mm", nominalDeviation)
    }

    private var sizeResultColor: Color {
        guard let nominalDeviation else { return .secondary }
        if nominalDeviation > upperTolerance + 1e-9 || nominalDeviation < -lowerTolerance - 1e-9 {
            return .red
        }
        return .green
    }

    private var positionResult: GDTPositionResult? {
        guard gdtType == .position, let center = feature.center else { return nil }
        let actual = model.datumCoordinates(for: center)
        let radial = hypot(actual.x - nominalX, actual.y - nominalY)
        let truePosition = radial * 2
        return GDTPositionResult(
            actualX: actual.x,
            actualY: actual.y,
            deviation: radial,
            truePosition: truePosition,
            passed: truePosition <= gdtTolerance + 1e-9
        )
    }

    private var frameText: String {
        var parts = [gdtType.symbol]
        let diameter = gdtType == .position ? "⌀" : ""
        parts.append("\(diameter)\(String(format: "%.3f", gdtTolerance))\(gdtModifier.symbol)")
        for datum in [datumA, datumB, datumC] where !datum.isEmpty {
            parts.append(datum)
        }
        return parts.joined(separator: " | ")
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
}
