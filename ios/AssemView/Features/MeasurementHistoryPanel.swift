import SwiftUI
import UIKit

struct MeasurementHistoryPanel: View {
    @Bindable var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var isExportingPDF = false
    @State private var pdfExportURL: URL?
    @State private var isPDFSharePresented = false
    @State private var exportError: String?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        Task {
                            isExportingPDF = true
                            pdfExportURL = await model.exportHistoryPDF()
                            isExportingPDF = false
                            if pdfExportURL != nil {
                                isPDFSharePresented = true
                            } else {
                                exportError = model.status
                            }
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
                    .disabled(isExportingPDF || model.measurementHistory.isEmpty)
                }

                Section("Measurements") {
                    if model.measurementHistory.isEmpty {
                        Text("No measurements yet")
                            .foregroundStyle(.secondary)
                    } else {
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
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Measurements")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $isPDFSharePresented) {
                if let pdfExportURL {
                    ShareSheet(items: [pdfExportURL])
                }
            }
            .alert(
                "Export Failed",
                isPresented: Binding(
                    get: { exportError != nil },
                    set: { if !$0 { exportError = nil } }
                )
            ) {
                Button("OK", role: .cancel) { exportError = nil }
            } message: {
                Text(exportError ?? "")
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
            }

            Spacer(minLength: 8)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}
