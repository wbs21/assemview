import SwiftUI

struct MeasurementHistoryPanel: View {
    @Bindable var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var pdfExportURL: URL?
    @State private var isExportingPDF = false
    @State private var isPDFSharePresented = false

    var body: some View {
        NavigationStack {
            Group {
                if model.measurementHistory.isEmpty {
                    ContentUnavailableView(
                        "No measurements yet",
                        systemImage: "ruler",
                        description: Text("Measurements you take in the viewport appear here.")
                    )
                } else {
                    List {
                        Section {
                            if let exportURL = model.exportHistoryCSV() {
                                ShareLink(item: exportURL) {
                                    Label("Export CSV", systemImage: "square.and.arrow.up")
                                }
                            }
                            Button {
                                Task {
                                    isExportingPDF = true
                                    pdfExportURL = await model.exportHistoryPDF()
                                    isExportingPDF = false
                                    isPDFSharePresented = pdfExportURL != nil
                                }
                            } label: {
                                HStack {
                                    Label("Export PDF", systemImage: "doc.richtext")
                                    Spacer()
                                    if isExportingPDF {
                                        ProgressView()
                                    }
                                }
                            }
                            .disabled(isExportingPDF)
                        }
                        Section {
                            ForEach(model.measurementHistory) { record in
                                Button {
                                    model.selectHistoryRecord(record)
                                } label: {
                                    row(record)
                                }
                                .buttonStyle(.plain)
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        model.removeHistoryRecord(record)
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
            .navigationTitle("Measurements")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $isPDFSharePresented) {
                if let pdfExportURL {
                    ShareSheet(items: [pdfExportURL])
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Clear All", role: .destructive) {
                        model.clearMeasurement()
                    }
                    .disabled(model.measurementHistory.isEmpty)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func row(_ record: MeasurementRecord) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(record.title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                Text(record.primaryText)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                if let secondary = record.secondaryText {
                    Text(secondary)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 6) {
                Text(record.exact ? "Exact" : "Approx")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(record.exact ? Color.green : Color.orange)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(
                        (record.exact ? Color.green : Color.orange).opacity(0.12),
                        in: Capsule()
                    )
                Text(record.date, style: .time)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.tertiary)
                    .monospacedDigit()
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}


struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
