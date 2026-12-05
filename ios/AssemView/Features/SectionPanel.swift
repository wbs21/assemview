import SwiftUI

struct SectionPanel: View {
    @Bindable var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle(isOn: Binding(
                        get: { model.isSectionEnabled },
                        set: { model.setSectionEnabled($0) }
                    )) {
                        Label("Enable Section", systemImage: "scissors")
                    }
                }

                Section {
                    Button {
                        model.beginSectionFacePick()
                    } label: {
                        Label("Pick Face", systemImage: "scope")
                    }

                    Button {
                        model.beginSectionThreePointPick()
                    } label: {
                        Label("Pick 3 Points", systemImage: "point.3.connected.trianglepath.dotted")
                    }

                    Button {
                        model.isSectionPanelPresented = false
                        model.measureSection()
                    } label: {
                        Label("Measure Profile", systemImage: "ruler")
                    }
                    .disabled(!model.isSectionEnabled)

                    if let svg = model.sectionSVGURL {
                        ShareLink(item: svg) {
                            Label("Export SVG", systemImage: "square.and.arrow.up")
                        }
                    }

                    if let dxf = model.sectionDXFURL {
                        ShareLink(item: dxf) {
                            Label("Export DXF", systemImage: "square.and.arrow.up")
                        }
                    }

                    if model.sectionIsCustom {
                        Label("Custom plane", systemImage: "checkmark.circle")
                            .foregroundStyle(.secondary)
                    }

                    Picker("Axis", selection: Binding(
                        get: { model.sectionAxis },
                        set: { model.setSectionAxis($0) }
                    )) {
                        ForEach(SectionAxis.allCases) { axis in
                            Text(axis.title).tag(axis)
                        }
                    }
                    .pickerStyle(.segmented)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Offset")
                            Spacer()
                            Text("\(Int(model.sectionOffset * 100))%")
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                        Slider(
                            value: Binding(
                                get: { model.sectionOffset },
                                set: { model.setSectionOffset($0) }
                            ),
                            in: 0...1
                        )
                        .tint(.accentColor)
                    }

                    HStack {
                        Button {
                            model.flipSection()
                        } label: {
                            Label("Flip", systemImage: "arrow.left.arrow.right")
                        }
                        Spacer()
                        Button(role: .destructive) {
                            model.resetSection()
                        } label: {
                            Label("Reset", systemImage: "arrow.counterclockwise")
                        }
                    }
                } footer: {
                    Text("The section plane is shown in orange. Use Flip to keep the other side of the model.")
                }

                if let profile = model.sectionProfile {
                    let analysis = model.analyzeSection(profile)
                    Section("Feature Dimensions") {
                        HStack {
                            Text("Tolerance")
                            Spacer()
                            TextField(
                                "mm",
                                value: $model.sectionTolerance,
                                format: .number.precision(.fractionLength(0...3))
                            )
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 76)
                            Text("mm")
                                .foregroundStyle(.secondary)
                        }
                        HStack {
                            Text("Max Deviation")
                            Spacer()
                            Text(analysis.maxDeviation.map { String(format: "%.3f mm", $0) } ?? "—")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        HStack {
                            Text(L10n.format("Checked %d", analysis.checkedCount))
                            Spacer()
                            Text(analysis.passed ? "PASS" : "FAIL")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(analysis.passed ? Color.green : Color.orange)
                        }
                        ForEach(analysis.features) { feature in
                            HStack(alignment: .top, spacing: 8) {
                                Text("\(feature.loopIndex + 1)")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(.tertiary)
                                    .frame(width: 16, alignment: .trailing)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(feature.kind) · \(feature.sizeText)")
                                        .font(.system(size: 12, weight: .medium))
                                    Text("Center \(feature.centerText)")
                                        .font(.system(size: 9, weight: .regular))
                                        .foregroundStyle(.secondary)
                                        .monospacedDigit()
                                }
                                Spacer(minLength: 4)
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text(feature.deviationText == "—" ? "—" : "\(feature.deviationText) mm")
                                        .font(.system(size: 10, weight: .medium))
                                        .monospacedDigit()
                                    Text(feature.statusText)
                                        .font(.system(size: 8, weight: .bold))
                                        .foregroundStyle(feature.deviation == nil ? Color.secondary : (feature.passed ? Color.green : Color.orange))
                                }
                            }
                        }
                        if let csv = model.exportSectionFeaturesCSV() {
                            ShareLink(item: csv) {
                                Label("Export Features CSV", systemImage: "tablecells")
                            }
                        }
                    }
                }
            }
            .navigationTitle("Section")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
