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
            }
            .navigationTitle("Section")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !model.sectionHistory.isEmpty {
                        Button {
                            model.isSectionHistoryPresented = true
                        } label: {
                            Label("History", systemImage: "clock.arrow.circlepath")
                        }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $model.isSectionHistoryPresented) {
                SectionHistoryPanel(model: model)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
    }
}
