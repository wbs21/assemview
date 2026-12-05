import SwiftUI
import PhotosUI
import UIKit

struct MeasurementHistoryPanel: View {
    @Bindable var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var pdfExportURL: URL?
    @State private var isExportingPDF = false
    @State private var isPDFSharePresented = false
    @State private var logoItem: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            List {
                Section("Report Contents") {
                    Toggle("Model Information", isOn: $model.reportIncludesModelInfo)
                    Toggle("Bill of Materials", isOn: $model.reportIncludesBOM)
                    Toggle("Viewport Snapshot", isOn: $model.reportIncludesSnapshot)
                    Toggle("Hierarchical BOM", isOn: $model.bomHierarchical)
                }
                Section("Report Settings") {
                    TextField("Report Title", text: $model.reportTitle)
                    TextField("Company", text: $model.reportCompany)
                    Picker("Header Template", selection: $model.reportHeaderTemplate) {
                        ForEach(ReportHeaderTemplate.allCases) { template in
                            Text(template.title).tag(template)
                        }
                    }
                    PhotosPicker(selection: $logoItem, matching: .images) {
                        Label(
                            model.reportLogoImage == nil ? "Choose Logo" : "Replace Logo",
                            systemImage: "photo"
                        )
                    }
                    if let logo = model.reportLogoImage {
                        HStack {
                            Spacer()
                            Image(uiImage: logo)
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 48)
                            Spacer()
                        }
                        .listRowBackground(Color.clear)
                        Button("Remove Logo", role: .destructive) {
                            model.setReportLogo(nil)
                            logoItem = nil
                        }
                    }
                    HStack {
                        Text("Default Density")
                        Spacer()
                        TextField(
                            "g/cm³",
                            value: $model.modelDefaultDensity,
                            format: .number.precision(.fractionLength(0...3))
                        )
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 90)
                    }
                }
                if !model.roots.isEmpty {
                    Section {
                        NavigationLink {
                            BOMPanel(model: model)
                        } label: {
                            Label("BOM Hierarchy", systemImage: "square.stack.3d.up")
                        }
                    }
                }
                Section {
                    if !model.measurementHistory.isEmpty,
                       let exportURL = model.exportHistoryCSV() {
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
                    .disabled(isExportingPDF || !hasReportContent)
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
            .onChange(of: logoItem) { _, newItem in
                guard let newItem else { return }
                Task { @MainActor in
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        model.setReportLogo(image)
                    }
                }
            }
            .navigationTitle("Inspection Report")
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

    private var hasReportContent: Bool {
        !model.measurementHistory.isEmpty
            || model.reportIncludesModelInfo
            || model.reportIncludesBOM
            || model.reportIncludesSnapshot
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
