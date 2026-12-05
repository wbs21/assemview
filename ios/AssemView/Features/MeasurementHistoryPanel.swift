import SwiftUI
import PhotosUI
import UIKit
import UniformTypeIdentifiers

struct MeasurementHistoryPanel: View {
    @Bindable var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var isExportingPDF = false
    @State private var isPreviewing = false
    @State private var logoItem: PhotosPickerItem?
    @State private var secondaryLogoItem: PhotosPickerItem?
    @State private var activeSheet: ActiveSheet?
    @State private var showResetConfirm = false
    @State private var showTemplatePrompt = false
    @State private var templateName = ""
    @State private var renamingTemplateID: String?
    @State private var showTemplateImporter = false
    @State private var showFontImporter = false
    @State private var templateStatus: String?
    @State private var fontStatus: String?
    @State private var importStrategy: TemplateImportStrategy = .keepNewest

    var body: some View {
        NavigationStack {
            List {
                contentsSection
                settingsSection
                brandingSection
                templatesSection
                actionsSection
                if !model.roots.isEmpty {
                    bomSection
                }
                exportSection
                measurementsSection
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
            .onChange(of: secondaryLogoItem) { _, newItem in
                guard let newItem else { return }
                Task { @MainActor in
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        model.setSecondaryLogo(image)
                    }
                }
            }
            .navigationTitle("Inspection Report")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .share(let url):
                    ShareSheet(items: [url])
                case .preview(let data):
                    ReportPreviewPanel(data: data)
                }
            }
            .alert(
                renamingTemplateID == nil ? "Save Report Template" : "Rename Template",
                isPresented: $showTemplatePrompt
            ) {
                TextField("Template Name", text: $templateName)
                Button("Cancel", role: .cancel) {}
                Button("Save") {
                    if let renamingTemplateID {
                        model.renameReportTemplate(id: renamingTemplateID, name: templateName)
                    } else {
                        model.saveCurrentReportTemplate(named: templateName)
                    }
                    renamingTemplateID = nil
                }
            } message: {
                Text(
                    renamingTemplateID == nil
                        ? "Save the current report settings as a reusable template."
                        : "Enter a new name for this report template."
                )
            }
            .fileImporter(
                isPresented: $showFontImporter,
                allowedContentTypes: fontContentTypes
            ) { result in
                switch result {
                case .success(let url):
                    do {
                        try model.importCustomHeaderFont(from: url)
                        fontStatus = nil
                    } catch {
                        fontStatus = error.localizedDescription
                    }
                case .failure(let error):
                    fontStatus = error.localizedDescription
                }
            }
            .fileImporter(
                isPresented: $showTemplateImporter,
                allowedContentTypes: [.json, UTType(filenameExtension: "avtemplates") ?? .data]
            ) { result in
                switch result {
                case .success(let url):
                    let accessed = url.startAccessingSecurityScopedResource()
                    defer {
                        if accessed { url.stopAccessingSecurityScopedResource() }
                    }
                    do {
                        let result = try model.importReportTemplates(from: url, strategy: importStrategy)
                        templateStatus = L10n.format(
                            "Added %d, updated %d, kept %d.",
                            result.added,
                            result.updated,
                            result.kept
                        )
                    } catch {
                        templateStatus = error.localizedDescription
                    }
                case .failure(let error):
                    templateStatus = error.localizedDescription
                }
            }
            .confirmationDialog(
                "Reset Report Settings?",
                isPresented: $showResetConfirm,
                titleVisibility: .visible
            ) {
                Button("Reset", role: .destructive) {
                    model.resetReportSettings()
                    logoItem = nil
                    secondaryLogoItem = nil
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This restores the default title, company, logo, header template, density, tolerance and toggles. Saved templates are kept.")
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

    private var contentsSection: some View {
        Section("Report Contents") {
            Toggle("Model Information", isOn: $model.reportIncludesModelInfo)
            Toggle("Bill of Materials", isOn: $model.reportIncludesBOM)
            Toggle("Viewport Snapshot", isOn: $model.reportIncludesSnapshot)
            Toggle("Hierarchical BOM", isOn: $model.bomHierarchical)
        }
    }

    private var settingsSection: some View {
        Section("Report Settings") {
            TextField("Report Title", text: $model.reportTitle)
            TextField("Company", text: $model.reportCompany)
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
            HStack {
                Text("Geometric Tolerance")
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
        }
    }

    private var brandingSection: some View {
        Section("Report Branding") {
            Picker("Header Template", selection: $model.reportHeaderTemplate) {
                ForEach(ReportHeaderTemplate.allCases) { template in
                    Text(template.title).tag(template)
                }
            }
            Picker("Header Font", selection: $model.reportHeaderFont) {
                ForEach(ReportHeaderFont.allCases.filter { $0 != .custom || model.customHeaderFontName != nil }) { font in
                    Text(font.title).tag(font)
                }
            }
            if let displayName = model.customHeaderFontDisplayName {
                HStack {
                    Text("Custom Font")
                    Spacer()
                    Text(displayName)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Button("Remove Custom Font", role: .destructive) {
                    model.removeCustomHeaderFont()
                    fontStatus = nil
                }
            }
            Button {
                showFontImporter = true
            } label: {
                Label("Import Font File", systemImage: "textformat")
            }
            if let fontStatus {
                Text(fontStatus)
                    .font(.system(size: 10, weight: .regular))
                    .foregroundStyle(.secondary)
            }
            Picker("Logo Position", selection: $model.reportLogoPosition) {
                ForEach(ReportLogoPosition.allCases) { position in
                    Text(position.title).tag(position)
                }
            }
            ColorPicker(
                "Header Color",
                selection: Binding(
                    get: { Color(hex: model.reportHeaderColorHex) },
                    set: { model.reportHeaderColorHex = $0.hexString }
                ),
                supportsOpacity: false
            )
            ColorPicker(
                "Title Color",
                selection: Binding(
                    get: { Color(hex: model.reportHeaderTitleColorHex) },
                    set: { model.reportHeaderTitleColorHex = $0.hexString }
                ),
                supportsOpacity: false
            )
            ColorPicker(
                "Header Background",
                selection: Binding(
                    get: { Color(hex: model.reportHeaderBackgroundHex) },
                    set: { model.reportHeaderBackgroundHex = $0.hexString }
                ),
                supportsOpacity: false
            )
            Toggle("Dual Logo Layout", isOn: $model.reportDualLogoEnabled)
            Picker("Secondary Logo Position", selection: $model.reportSecondaryLogoPosition) {
                ForEach(ReportLogoPosition.allCases) { position in
                    Text(position.title).tag(position)
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Primary Logo Size")
                    Spacer()
                    Text(String(format: "%.1f×", model.reportLogoScale))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Slider(value: $model.reportLogoScale, in: 0.5...1.8, step: 0.1)
                    .tint(.accentColor)
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Secondary Logo Size")
                    Spacer()
                    Text(String(format: "%.1f×", model.reportSecondaryLogoScale))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Slider(value: $model.reportSecondaryLogoScale, in: 0.5...1.8, step: 0.1)
                    .tint(.accentColor)
            }
            Picker("Background Pattern", selection: $model.reportHeaderPattern) {
                ForEach(HeaderBackgroundPattern.allCases) { pattern in
                    Text(pattern.title).tag(pattern)
                }
            }
            PhotosPicker(selection: $secondaryLogoItem, matching: .images) {
                Label(
                    model.reportSecondaryLogoImage == nil ? "Choose Secondary Logo" : "Replace Secondary Logo",
                    systemImage: "photo.on.rectangle.angled"
                )
            }
            if let secondaryLogo = model.reportSecondaryLogoImage {
                HStack {
                    Spacer()
                    Image(uiImage: secondaryLogo)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 40)
                    Spacer()
                }
                Button("Remove Secondary Logo", role: .destructive) {
                    model.setSecondaryLogo(nil)
                    secondaryLogoItem = nil
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Title Size")
                    Spacer()
                    Text(String(format: "%.0f pt", model.reportHeaderTitleSize))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Slider(
                    value: $model.reportHeaderTitleSize,
                    in: 16...30,
                    step: 1
                )
                .tint(.accentColor)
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
        }
    }

    private var templatesSection: some View {
        Section("Report Templates") {
            if model.reportTemplates.isEmpty {
                Text("No saved templates")
                    .foregroundStyle(.secondary)
            }
            ForEach(model.reportTemplates) { template in
                templateRow(template)
            }
            .onDelete { offsets in
                for index in offsets {
                    model.deleteReportTemplate(id: model.reportTemplates[index].id)
                }
            }
            Button {
                renamingTemplateID = nil
                templateName = ""
                showTemplatePrompt = true
            } label: {
                Label("Save Current as Template", systemImage: "plus")
            }
            Picker("Import Conflict", selection: $importStrategy) {
                ForEach(TemplateImportStrategy.allCases) { strategy in
                    Text(strategy.title).tag(strategy)
                }
            }
            Button {
                showTemplateImporter = true
            } label: {
                Label("Import Templates", systemImage: "square.and.arrow.down")
            }
            if let url = model.exportReportTemplates() {
                ShareLink(item: url) {
                    Label("Export Templates", systemImage: "square.and.arrow.up")
                }
            }
            if let templateStatus {
                Text(templateStatus)
                    .font(.system(size: 10, weight: .regular))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func templateRow(_ template: ReportTemplate) -> some View {
        Button {
            model.applyReportTemplate(template)
            logoItem = nil
            secondaryLogoItem = nil
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(template.name)
                        .font(.system(size: 14, weight: .medium))
                    Text(templateSubtitle(template))
                        .font(.system(size: 10, weight: .regular))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                if isActive(template) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                model.deleteReportTemplate(id: template.id)
            } label: {
                Label("Delete", systemImage: "trash")
            }
            Button {
                renamingTemplateID = template.id
                templateName = template.name
                showTemplatePrompt = true
            } label: {
                Label("Rename", systemImage: "pencil")
            }
            .tint(.blue)
        }
    }

    private func templateSubtitle(_ template: ReportTemplate) -> String {
        template.title + " · " + template.headerTemplate.title + " · " + template.effectiveHeaderFont.title
    }

    private var actionsSection: some View {
        Section {
            Button {
                Task {
                    isPreviewing = true
                    if let data = await model.makeReportPreviewPDFAsync() {
                        activeSheet = .preview(data)
                    }
                    isPreviewing = false
                }
            } label: {
                HStack {
                    Label("Preview Report", systemImage: "doc.text.magnifyingglass")
                    Spacer()
                    if isPreviewing {
                        ProgressView()
                    }
                }
            }
            .disabled(isPreviewing || !hasReportContent)
            Button(role: .destructive) {
                showResetConfirm = true
            } label: {
                Label("Reset Report Settings", systemImage: "arrow.counterclockwise")
            }
        }
    }

    private var bomSection: some View {
        Section {
            NavigationLink {
                BOMPanel(model: model)
            } label: {
                Label("BOM Hierarchy", systemImage: "square.stack.3d.up")
            }
            NavigationLink {
                BOMTableEditor(model: model)
            } label: {
                Label("BOM Table", systemImage: "tablecells")
            }
        }
    }

    private var exportSection: some View {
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
                    if let url = await model.exportHistoryPDF() {
                        activeSheet = .share(url)
                    }
                    isExportingPDF = false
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
    }

    private var measurementsSection: some View {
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

    private func isActive(_ template: ReportTemplate) -> Bool {
        template.title == model.reportTitle
            && template.company == model.reportCompany
            && template.logoPNG == model.reportLogoPNG
            && template.headerTemplate == model.reportHeaderTemplate
            && template.includesModelInfo == model.reportIncludesModelInfo
            && template.includesBOM == model.reportIncludesBOM
            && template.includesSnapshot == model.reportIncludesSnapshot
            && template.hierarchicalBOM == model.bomHierarchical
            && template.defaultDensity == model.modelDefaultDensity
            && template.sectionTolerance == model.sectionTolerance
            && template.effectiveHeaderFont == model.reportHeaderFont
            && abs(template.effectiveHeaderTitleSize - model.reportHeaderTitleSize) < 0.01
            && (template.headerColor ?? "#FF8A3D") == model.reportHeaderColorHex
            && (template.headerTitleColor ?? "#191C21") == model.reportHeaderTitleColorHex
            && (template.headerBackground ?? "#FFFFFF") == model.reportHeaderBackgroundHex
            && (template.logoPosition ?? .automatic) == model.reportLogoPosition
            && (template.dualLogo ?? false) == model.reportDualLogoEnabled
            && (template.secondaryLogoPosition ?? .right) == model.reportSecondaryLogoPosition
            && (template.logoScale ?? 1) == model.reportLogoScale
            && (template.secondaryLogoScale ?? 1) == model.reportSecondaryLogoScale
            && (template.headerPattern ?? .solid) == model.reportHeaderPattern
            && template.secondaryLogoPNG == model.reportSecondaryLogoPNG
            && (template.effectiveHeaderFont != .custom || template.customFontName == model.customHeaderFontName)
    }

    private var fontContentTypes: [UTType] {
        [UTType(filenameExtension: "ttf"), UTType(filenameExtension: "otf")].compactMap { $0 }
    }

    private var hasReportContent: Bool {
        !model.measurementHistory.isEmpty
            || model.reportIncludesModelInfo
            || model.reportIncludesBOM
            || model.reportIncludesSnapshot
            || model.sectionProfile != nil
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

private enum ActiveSheet: Identifiable {
    case share(URL)
    case preview(Data)

    var id: String {
        switch self {
        case .share(let url): "share-\(url.path)"
        case .preview: "preview"
        }
    }
}

private extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")).uppercased()
        let value = UInt64(cleaned, radix: 16) ?? 0xFF8A3D
        self.init(
            .sRGB,
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255,
            opacity: 1
        )
    }

    var hexString: String {
        let color = UIColor(self)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        guard color.getRed(&red, green: &green, blue: &blue, alpha: &alpha) else {
            return "#FF8A3D"
        }
        return String(
            format: "#%02X%02X%02X",
            Int(round(red * 255)),
            Int(round(green * 255)),
            Int(round(blue * 255))
        )
    }
}
