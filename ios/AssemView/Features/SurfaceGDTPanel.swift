import SwiftUI

struct SurfaceGDTPanel: View {
    @Bindable var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Surface") {
                    LabeledContent("Face", value: model.faceInfo?.typeTitle ?? "—")
                    LabeledContent("Vertices", value: "\(model.surfaceGDTResult?.vertexCount ?? 0)")
                    HStack {
                        Text("Tolerance")
                        Spacer()
                        TextField(
                            "mm",
                            value: $model.surfaceGDTTolerance,
                            format: .number.precision(.fractionLength(0...3))
                        )
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 80)
                        Text("mm")
                            .foregroundStyle(.secondary)
                    }
                    Button {
                        model.runSurfaceGDT()
                    } label: {
                        Label("Re-run 3D Analysis", systemImage: "arrow.clockwise")
                    }
                }

                if let result = model.surfaceGDTResult {
                    Section("Form") {
                        resultRow("Flatness", result.flatness)
                        resultRow("Profile", result.profile)
                        resultRow("RMS", result.rms)
                        HStack {
                            Text("Result")
                            Spacer()
                            Text(result.passed ? L10n.text("PASS") : L10n.text("FAIL"))
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(result.passed ? Color.green : Color.red)
                        }
                    }

                    if result.faceType != "plane" {
                        Section {
                            Text("Form values are best-fit-plane residuals; true flatness is only meaningful for planar faces.")
                                .font(.system(size: 10, weight: .regular))
                                .foregroundStyle(.secondary)
                        }
                    }

                    Section {
                        vectorRow("Origin", result.centroid)
                        vectorRow("Normal", result.normal)
                        vectorRow("Axis B", result.axisB)
                        vectorRow("Axis C", result.axisC)
                    } header: {
                        Text("Datum A Frame")
                    } footer: {
                        Text("Datum A is the least-squares local plane from the selected face mesh. B and C are the in-plane and normal directions of that local frame.")
                    }
                } else {
                    Section {
                        Text("Select a face, then run 3D GD&T.")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("3D Surface GD&T")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func resultRow(_ title: LocalizedStringKey, _ value: Double) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(String(format: "%.4f mm", value))
                .monospacedDigit()
        }
    }

    private func vectorRow(_ title: LocalizedStringKey, _ values: [Double]) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(values.map { String(format: "%.3f", $0) }.joined(separator: ", "))
                .font(.system(size: 10, weight: .regular, design: .monospaced))
                .foregroundStyle(.secondary)
        }
    }
}
