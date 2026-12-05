import SwiftUI

struct SectionHistoryPanel: View {
    @Bindable var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if model.sectionHistory.isEmpty {
                    ContentUnavailableView(
                        "No saved sections",
                        systemImage: "square.stack.3d.up",
                        description: Text("Measure a section profile to save it here.")
                    )
                } else {
                    List {
                        Section {
                            TextField("Report Title", text: $model.sectionReportTitle)
                                .textInputAutocapitalization(.words)
                        }
                        Section {
                            if let pdf = model.exportSectionHistoryPDF() {
                                ShareLink(item: pdf) {
                                    Label("Export PDF", systemImage: "doc.richtext")
                                }
                            }
                            if let zip = model.exportSectionHistoryZIP() {
                                ShareLink(item: zip) {
                                    Label("Export All (ZIP)", systemImage: "archivebox")
                                }
                            }
                        }
                        Section {
                            ForEach(model.sectionHistory) { record in
                                row(record)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        model.selectSectionRecord(record)
                                        dismiss()
                                    }
                                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                        Button(role: .destructive) {
                                            model.removeSectionRecord(record)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Section History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Clear All", role: .destructive) {
                        model.clearSectionHistory()
                    }
                    .disabled(model.sectionHistory.isEmpty)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func row(_ record: SectionRecord) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(record.label)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                Text(record.profile.areaText)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                Text("Perimeter \(record.profile.perimeterText) · Loops \(record.profile.loops)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 6) {
                Text(record.date, style: .time)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.tertiary)
                    .monospacedDigit()
                Menu {
                    if let svg = record.svgURL {
                        ShareLink(item: svg) {
                            Label("Export SVG", systemImage: "square.and.arrow.up")
                        }
                    }
                    if let dxf = record.dxfURL {
                        ShareLink(item: dxf) {
                            Label("Export DXF", systemImage: "square.and.arrow.up")
                        }
                    }
                    Button(role: .destructive) {
                        model.removeSectionRecord(record)
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
