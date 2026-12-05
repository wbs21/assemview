import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct ViewportView: View {
    @Bindable var model: AppModel
    @State private var showImporter = false

    private var isPhone: Bool {
        UIDevice.current.userInterfaceIdiom == .phone
    }

    private func demoSecondaryLogo() -> UIImage {
        let size = CGSize(width: 240, height: 72)
        return UIGraphicsImageRenderer(size: size).image { _ in
            UIColor(red: 0.10, green: 0.35, blue: 0.65, alpha: 1).setFill()
            UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 14).fill()
            ("ISO" as NSString).draw(
                at: CGPoint(x: 20, y: 12),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 28, weight: .heavy),
                    .foregroundColor: UIColor.white
                ]
            )
            ("9001" as NSString).draw(
                at: CGPoint(x: 110, y: 20),
                withAttributes: [
                    .font: UIFont.monospacedSystemFont(ofSize: 20, weight: .bold),
                    .foregroundColor: UIColor.white
                ]
            )
        }
    }

    private func demoLogo() -> UIImage {
        let size = CGSize(width: 320, height: 96)
        return UIGraphicsImageRenderer(size: size).image { _ in
            UIColor(red: 0.10, green: 0.11, blue: 0.13, alpha: 1).setFill()
            UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 20).fill()
            UIColor(red: 1.00, green: 0.54, blue: 0.24, alpha: 1).setFill()
            UIBezierPath(ovalIn: CGRect(x: 18, y: 18, width: 60, height: 60)).fill()
            ("ACME" as NSString).draw(
                at: CGPoint(x: 94, y: 16),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 34, weight: .heavy),
                    .foregroundColor: UIColor.white
                ]
            )
            ("ENGINEERING" as NSString).draw(
                at: CGPoint(x: 96, y: 58),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 13, weight: .semibold),
                    .foregroundColor: UIColor(white: 0.75, alpha: 1)
                ]
            )
        }
    }

    var body: some View {
        ZStack {
            ViewerWebView(bridge: model.bridge) { message in
                model.handle(message)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                Spacer(minLength: 0)
                bottomArea
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 22)

            if model.isLoading {
                loadingOverlay
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
        .sheet(isPresented: $model.isTreePresented) {
            TreePanel(model: model)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $model.isSectionPanelPresented) {
            SectionPanel(model: model)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $model.isHistoryPresented) {
            MeasurementHistoryPanel(model: model)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $model.isReferencePresetManagerPresented) {
            ReferencePresetPanel(model: model)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $model.isScreenshotPresented, onDismiss: {
            model.screenshotImage = nil
        }) {
            if let image = model.screenshotImage {
                ShareSheet(items: [image])
            }
        }
        .alert("Save Reference", isPresented: $model.isReferencePresetPromptPresented) {
            TextField("Name", text: $model.newReferencePresetName)
            Button("Save") {
                model.saveCurrentReferencePreset()
            }
            Button("Cancel", role: .cancel) {
                model.newReferencePresetName = ""
            }
        } message: {
            Text("Save the current directed-angle reference for reuse.")
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.stepModel],
            allowsMultipleSelection: false
        ) { result in
            model.handlePickedFile(result)
        }
        .onAppear {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-OpenTree") {
                model.isTreePresented = true
            }
            if ProcessInfo.processInfo.arguments.contains("-OpenSample"),
               let sample = Bundle.main.url(forResource: "as1_pe_203", withExtension: "stp") {
                model.handlePickedFile(.success([sample]))
            }
            if ProcessInfo.processInfo.arguments.contains("-OpenColoredSample"),
               let colored = Bundle.main.url(forResource: "as1-oc-214", withExtension: "stp") {
                model.handlePickedFile(.success([colored]))
            }
            if ProcessInfo.processInfo.arguments.contains("-DemoDiameterSection"),
               let diameter = Bundle.main.url(forResource: "diameter_sample", withExtension: "stp") {
                model.handlePickedFile(.success([diameter]))
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    model.setSectionAxis(.z)
                    model.setSectionOffset(0.5)
                    model.setSectionEnabled(true)
                    model.measureSection()
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-DemoExplode") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 6) {
                    model.setExplode(1)
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-FocusHistory") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 12) {
                    if let record = model.measurementHistory.first {
                        model.selectHistoryRecord(record)
                    }
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-ExportHistory") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 12) {
                    if let url = model.exportHistoryCSV() {
                        NSLog("[AssemView] history CSV: %@", url.path)
                    }
                    Task {
                        if let url = await model.exportHistoryPDF() {
                            NSLog("[AssemView] history PDF: %@", url.path)
                        }
                    }
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-ReportBranding") {
                model.reportTitle = "Acme Inspection Report"
                model.reportCompany = "Acme Engineering"
                model.modelDefaultDensity = 7.85
                model.bomHierarchical = true
            }
            if ProcessInfo.processInfo.arguments.contains("-ReportLogo") {
                model.reportTitle = "Acme Inspection Report"
                model.reportCompany = "Acme Engineering"
                model.modelDefaultDensity = 7.85
                model.bomHierarchical = true
                model.reportHeaderTemplate = .centered
                model.setReportLogo(demoLogo())
            }
            if ProcessInfo.processInfo.arguments.contains("-OpenHistory") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 11) {
                    model.isHistoryPresented = true
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestScreenshot") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    model.captureScreenshot()
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-MeasureModes") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                    if !model.isMeasuring {
                        model.toggleMeasure()
                    }
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestMeasure") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                    model.bridge.debugMeasure()
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestAngle") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                    model.setMeasurementMode(.angle)
                    if !model.isMeasuring {
                        model.toggleMeasure()
                    }
                    model.bridge.debugMeasure()
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestEdgeAngle") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                    model.setMeasurementMode(.angle)
                    if !model.isMeasuring {
                        model.toggleMeasure()
                    }
                    model.bridge.debugEdgeAnglePick()
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestAngleReference") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 11) {
                    model.debugAngleReferencePick()
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestReferencePreset") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 14) {
                    model.debugSaveReferencePreset()
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 16) {
                    if let preset = model.referencePresets.first {
                        model.applyReferencePreset(preset)
                    }
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-ApplyFirstPreset") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    if let preset = model.referencePresets.first {
                        model.applyReferencePreset(preset)
                    }
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestReferencePresetManager") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 18) {
                    model.isReferencePresetManagerPresented = true
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestPresetMerge") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 15) {
                    model.debugMergePresetsJSON("""
                    [{"id":"cloud-1","name":"Cloud Preset","direction":[1,0,0],"mode":"angle","a":{"nodeID":"root/0/0","kind":2,"index":0},"b":{"nodeID":"root/0/0","kind":2,"index":1}}]
                    """)
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 17) {
                    model.isReferencePresetManagerPresented = true
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-ExportReferencePresets") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 15) {
                    if let url = model.exportReferencePresetsJSON() {
                        NSLog("[AssemView] reference presets JSON: %@", url.path)
                    }
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestSurfaceGDT") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 9) {
                    model.bridge.debugInspect()
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 13) {
                    model.runSurfaceGDT()
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 16) {
                    if let result = model.surfaceGDTResult {
                        NSLog(
                            "[AssemView] surface gdt type=%@ vertices=%d flatness=%.4f profile=%.4f rms=%.4f pass=%d",
                            result.faceType,
                            result.vertexCount,
                            result.flatness,
                            result.profile,
                            result.rms,
                            result.passed ? 1 : 0
                        )
                    } else {
                        NSLog("[AssemView] surface gdt result=nil face=%@/%d", model.selectedFaceNodeID ?? "nil", model.selectedFaceIndex ?? -1)
                    }
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestInspect") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                    model.bridge.debugInspect()
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-HidePart") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                    if let part = model.firstPart() {
                        model.toggleVisibility(part)
                    }
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-DemoSection") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                    model.setSectionEnabled(true)
                    model.setSectionOffset(0.5)
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-OpenSectionPanel") {
                model.isSectionPanelPresented = true
            }
            if ProcessInfo.processInfo.arguments.contains("-DemoSectionFace") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                    model.bridge.debugSectionFace()
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-DemoSectionBRepFace") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                    model.bridge.debugSectionBRepFace()
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-DemoSectionCurvedFace") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                    model.bridge.debugSectionBRepCurvedFace()
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-DemoSectionThreePoints") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                    model.bridge.debugSectionThreePoints()
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestVertex") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                    model.bridge.debugVertexMeasure()
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestEdge") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                    model.bridge.debugEdgeMeasure()
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestDualLogo") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    model.reportHeaderTemplate = .centered
                    model.reportHeaderFont = .serif
                    model.reportHeaderTitleSize = 24
                    model.reportHeaderColorHex = "#6A1B9A"
                    model.reportHeaderTitleColorHex = "#4A148C"
                    model.reportHeaderBackgroundHex = "#FFF3E0"
                    model.reportDualLogoEnabled = true
                    model.reportSecondaryLogoPosition = .left
                    model.reportLogoScale = 0.8
                    model.reportSecondaryLogoScale = 1.2
                    model.reportHeaderPattern = .grid
                    model.setReportLogo(demoLogo())
                    model.setSecondaryLogo(demoSecondaryLogo())
                    model.reportTitle = "Dual Logo Report"
                    model.reportCompany = "Dual Brand QA"
                    if let data = model.makeReportPreviewPDF() {
                        let url = FileManager.default.temporaryDirectory
                            .appendingPathComponent("assemview-dual-logo.pdf")
                        try? data.write(to: url)
                        NSLog("[AssemView] dual logo preview: %@", url.path)
                    }
                    NSLog(
                        "[AssemView] dual logo enabled=%d bg=%@ title=%@ accent=%@",
                        model.reportDualLogoEnabled ? 1 : 0,
                        model.reportHeaderBackgroundHex,
                        model.reportHeaderTitleColorHex,
                        model.reportHeaderColorHex
                    )
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestGDTForm") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 14) {
                    guard let profile = model.sectionProfile else { return }
                    let analysis = model.analyzeSection(profile)
                    if let line = analysis.features.first(where: { $0.kind == L10n.text("Line") }) {
                        model.setGDTFrame(
                            featureID: line.id,
                            frame: FeatureGDT(
                                type: .straightness,
                                tolerance: 0.05,
                                modifier: .rfs,
                                datumA: "",
                                datumB: "",
                                datumC: "",
                                nominalX: 0,
                                nominalY: 0
                            )
                        )
                    }
                    if let circle = analysis.features.first(where: { $0.kind == L10n.text("Arc") || $0.kind == L10n.text("Circle") }) {
                        model.setGDTFrame(
                            featureID: circle.id,
                            frame: FeatureGDT(
                                type: .circularity,
                                tolerance: 0.05,
                                modifier: .rfs,
                                datumA: "",
                                datumB: "",
                                datumC: "",
                                nominalX: 0,
                                nominalY: 0
                            )
                        )
                    }
                    let after = model.analyzeSection(profile)
                    for feature in after.features where feature.gdtEvaluation != nil {
                        NSLog(
                            "[AssemView] gdt form type=%@ value=%@ status=%@",
                            feature.gdt?.type.rawValue ?? "nil",
                            feature.gdtValueText,
                            feature.statusText
                        )
                    }
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestGDT") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 14) {
                    guard let profile = model.sectionProfile else { return }
                    let analysis = model.analyzeSection(profile)
                    guard let feature = analysis.features.first(where: { $0.center != nil }),
                          let center = feature.center else { return }
                    let actual = model.datumCoordinates(for: center)
                    model.setGDTFrame(
                        featureID: feature.id,
                        frame: FeatureGDT(
                            type: .position,
                            tolerance: 0.05,
                            modifier: .mmc,
                            datumA: "A",
                            datumB: "B",
                            datumC: "",
                            nominalX: actual.x + 0.05,
                            nominalY: actual.y
                        )
                    )
                    let after = model.analyzeSection(profile)
                    let updated = after.features.first(where: { $0.id == feature.id })
                    NSLog(
                        "[AssemView] gdt frame=%@ truePosition=%@ status=%@ failed=%d",
                        updated?.gdtFrameText ?? "nil",
                        updated?.truePositionText ?? "nil",
                        updated?.statusText ?? "nil",
                        after.failedCount
                    )
                    NSLog("[AssemView] gdt CSV: %@", model.exportSectionFeaturesCSV()?.path ?? "nil")
                    if let data = model.makeReportPreviewPDF() {
                        let url = FileManager.default.temporaryDirectory
                            .appendingPathComponent("assemview-gdt-preview.pdf")
                        try? data.write(to: url)
                        NSLog("[AssemView] gdt preview: %@", url.path)
                    }
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestCustomFont") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                        .appendingPathComponent("TestFont.ttf")
                    do {
                        try model.importCustomHeaderFont(from: url)
                        model.reportHeaderFont = .custom
                        model.reportTitle = "Custom Font Report"
                        model.reportCompany = "Font File QA"
                        if let data = model.makeReportPreviewPDF() {
                            let preview = FileManager.default.temporaryDirectory
                                .appendingPathComponent("assemview-custom-font.pdf")
                            try? data.write(to: preview)
                            NSLog("[AssemView] custom font preview: %@", preview.path)
                        }
                        model.saveCurrentReportTemplate(named: "Custom Font Template")
                        let templateURL = model.exportReportTemplates()
                        let templateSize = templateURL.flatMap { try? Data(contentsOf: $0).count } ?? 0
                        let embeddedBytes = model.reportTemplates
                            .first(where: { $0.name == "Custom Font Template" })?
                            .customFontData?.count ?? 0
                        model.removeCustomHeaderFont()
                        if let template = model.reportTemplates.first(where: { $0.name == "Custom Font Template" }) {
                            model.applyReportTemplate(template)
                        }
                        NSLog(
                            "[AssemView] custom font=%@ display=%@ file=%@ templateBytes=%d embeddedFont=%d applied=%@",
                            model.customHeaderFontName ?? "nil",
                            model.customHeaderFontDisplayName ?? "nil",
                            model.customHeaderFontFile ?? "nil",
                            templateSize,
                            embeddedBytes,
                            model.reportHeaderFont.rawValue
                        )
                        if let data = model.makeReportPreviewPDF() {
                            let url = FileManager.default.temporaryDirectory
                                .appendingPathComponent("assemview-custom-font-subset.pdf")
                            try? data.write(to: url)
                            NSLog("[AssemView] custom subset preview: %@", url.path)
                        }
                    } catch {
                        NSLog("[AssemView] custom font error: %@", error.localizedDescription)
                    }
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestHeaderStyle") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    model.reportHeaderColorHex = "#1565C0"
                    model.reportLogoPosition = .left
                    model.reportHeaderFont = .rounded
                    model.reportHeaderTitleSize = 26
                    model.reportTitle = "Styled Header Report"
                    model.reportCompany = "Style QA"
                    NSLog(
                        "[AssemView] header style color=%@ logo=%@ font=%@ size=%.0f",
                        model.reportHeaderColorHex,
                        model.reportLogoPosition.rawValue,
                        model.reportHeaderFont.rawValue,
                        model.reportHeaderTitleSize
                    )
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestBOMCSVMapping") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    let text = "Part;Qty;Material;NodeID\nPLATE;6;Brass;root/0/0\nBOLT;2;Steel;root/0/1/1/0\n"
                    guard let document = model.bomCSVDocument(from: text) else { return }
                    let result = try? model.importBOMOverridesCSV(
                        document: document,
                        mapping: document.suggestedMapping
                    )
                    NSLog(
                        "[AssemView] bom mapping header=%d version=%@ hash=%@ qtyCol=%@ nameCol=%@ q=%d m=%d",
                        document.hasHeader ? 1 : 0,
                        document.formatVersion.map(String.init) ?? "nil",
                        document.modelHash?.prefix(8).description ?? "nil",
                        document.suggestedMapping.quantity.map(String.init) ?? "nil",
                        document.suggestedMapping.name.map(String.init) ?? "nil",
                        result?.quantities ?? -1,
                        result?.materials ?? -1
                    )
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestNominal") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 14) {
                    guard let profile = model.sectionProfile else { return }
                    let before = model.analyzeSection(profile)
                    guard let feature = before.features.first(where: { $0.measuredValue != nil }) else { return }
                    let measured = feature.measuredValue ?? 0
                    model.setFeatureNominal(
                        featureID: feature.id,
                        nominal: measured + 0.02,
                        upperTolerance: 0.01,
                        lowerTolerance: 0.01
                    )
                    let after = model.analyzeSection(profile)
                    NSLog(
                        "[AssemView] nominal feature=%@ measured=%.4f nominal=%.4f status=%@ failed=%d",
                        feature.kind,
                        measured,
                        measured + 0.02,
                        after.features.first(where: { $0.id == feature.id })?.statusText ?? "nil",
                        after.failedCount
                    )
                    NSLog("[AssemView] nominal CSV: %@", model.exportSectionFeaturesCSV()?.path ?? "nil")
                    if let data = model.makeReportPreviewPDF() {
                        let url = FileManager.default.temporaryDirectory
                            .appendingPathComponent("assemview-nominal-preview.pdf")
                        try? data.write(to: url)
                        NSLog("[AssemView] nominal preview: %@", url.path)
                    }
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestHeaderFont") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    model.reportHeaderFont = .serif
                    model.reportHeaderTitleSize = 27
                    model.reportTitle = "Serif Header Report"
                    model.reportCompany = "Font QA"
                    NSLog(
                        "[AssemView] header font=%@ size=%.0f",
                        model.reportHeaderFont.rawValue,
                        model.reportHeaderTitleSize
                    )
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestTemplateRoundTrip") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    model.reportTitle = "Template Export"
                    model.reportCompany = "Template QA"
                    model.reportHeaderFont = .rounded
                    model.reportHeaderTitleSize = 24
                    model.saveCurrentReportTemplate(named: "Round Trip")
                    let url = model.exportReportTemplates()
                    if let template = model.reportTemplates.first(where: { $0.name == "Round Trip" }) {
                        model.renameReportTemplate(id: template.id, name: "Renamed Template")
                    }
                    var importResult: TemplateImportResult?
                    if let url {
                        importResult = try? model.importReportTemplates(from: url, strategy: .replaceAll)
                    }
                    NSLog(
                        "[AssemView] templates export=%@ added=%d updated=%d kept=%d count=%d names=%@",
                        url?.lastPathComponent ?? "nil",
                        importResult?.added ?? -1,
                        importResult?.updated ?? -1,
                        importResult?.kept ?? -1,
                        model.reportTemplates.count,
                        model.reportTemplates.map(\.name).joined(separator: "|")
                    )
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestBOMCSV") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    if let part = model.firstPart() {
                        model.setBOMQuantity(nodeID: part.id, quantity: 4)
                        if let material = model.materialEntries.first(where: { $0.name == "Copper" }) {
                            model.setMaterialOverride(nodeID: part.id, materialID: material.id)
                        }
                    }
                    guard let url = model.exportBOMOverridesCSV() else { return }
                    let summary = try? model.importBOMOverridesCSV(from: url)
                    NSLog(
                        "[AssemView] bom csv=%@ import q=%d m=%d c=%d",
                        url.lastPathComponent,
                        summary?.quantities ?? -1,
                        summary?.materials ?? -1,
                        summary?.created ?? -1
                    )
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestLongReport") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    let records = (1...36).map { index in
                        MeasurementRecord(
                            id: "long-\(index)",
                            mode: .distance,
                            value: Double(index) * 12.34,
                            unit: "mm",
                            angle: nil,
                            supplementAngle: nil,
                            directedAngle: nil,
                            directedSource: nil,
                            exact: true,
                            date: .now
                        )
                    }
                    model.measurementHistory.append(contentsOf: records)
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestBOMExport") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    if let part = model.firstPart() {
                        model.setBOMQuantity(nodeID: part.id, quantity: 3)
                        if let material = model.materialEntries.first(where: { $0.name == "Aluminum" }) {
                            model.setMaterialOverride(nodeID: part.id, materialID: material.id)
                        }
                    }
                    NSLog("[AssemView] bom export: %@", model.exportBOMOverrides()?.path ?? "nil")
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestBOMImport") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    let url = FileManager.default.temporaryDirectory
                        .appendingPathComponent("assemview-bom-overrides.json")
                    do {
                        let result = try model.importBOMOverrides(from: url)
                        NSLog(
                            "[AssemView] bom import q=%d m=%d c=%d",
                            result.quantities,
                            result.materials,
                            result.created
                        )
                    } catch {
                        NSLog("[AssemView] bom import error: %@", error.localizedDescription)
                    }
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestReportTemplate") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    model.reportTitle = "QA Template"
                    model.reportCompany = "QA Engineering"
                    model.reportHeaderTemplate = .minimal
                    model.reportIncludesSnapshot = false
                    model.sectionTolerance = 0.25
                    model.saveCurrentReportTemplate(named: "QA Template")
                    model.reportTitle = "Changed"
                    model.reportCompany = ""
                    model.reportHeaderTemplate = .classic
                    if let template = model.reportTemplates.first(where: { $0.name == "QA Template" }) {
                        model.applyReportTemplate(template)
                    }
                    NSLog(
                        "[AssemView] template restored=%@ company=%@ tolerance=%.3f",
                        model.reportTitle,
                        model.reportCompany,
                        model.sectionTolerance
                    )
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestReportReset") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    model.reportTitle = "Reset Test"
                    model.reportCompany = "Reset Co"
                    model.reportHeaderTemplate = .centered
                    model.modelDefaultDensity = 3.2
                    model.sectionTolerance = 0.05
                    model.saveCurrentReportTemplate(named: "Keep Me")
                    model.resetReportSettings()
                    NSLog(
                        "[AssemView] report reset title=%@ company=%@ template=%@ density=%.2f tolerance=%.2f templates=%d",
                        model.reportTitle,
                        model.reportCompany,
                        model.reportHeaderTemplate.rawValue,
                        model.modelDefaultDensity,
                        model.sectionTolerance,
                        model.reportTemplates.count
                    )
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestReportPreview") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    Task {
                        if let data = await model.makeReportPreviewPDFAsync() {
                            let url = FileManager.default.temporaryDirectory
                                .appendingPathComponent("assemview-preview.pdf")
                            try? data.write(to: url)
                            NSLog("[AssemView] report preview: %@", url.path)
                        }
                    }
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-TestSectionFeatures") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 12) {
                    if let example = model.sectionProfile {
                        let analysis = model.analyzeSection(example)
                        NSLog(
                            "[AssemView] section features=%d max=%@ failed=%d tol=%.3f",
                            analysis.features.count,
                            analysis.maxDeviation.map { String(format: "%.4f", $0) } ?? "nil",
                            analysis.failedCount,
                            analysis.tolerance
                        )
                    }
                    NSLog("[AssemView] features CSV: %@", model.exportSectionFeaturesCSV()?.path ?? "nil")
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-DemoSectionProfile") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                    model.setSectionEnabled(true)
                    model.setSectionOffset(0.5)
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 9) {
                    model.measureSection()
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-CancelLoad") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    model.cancelLoading()
                }
            }
            #endif
        }
    }

    private var loadingOverlay: some View {
        ZStack {
            Color(red: 0.035, green: 0.045, blue: 0.06).opacity(0.92)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Loading")
                        .font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Text("\(Int(model.loadProgress * 100))%")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(.secondary)
                }

                ProgressView(value: model.loadProgress)
                    .tint(.accentColor)

                Text(model.loadStatus)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                HStack {
                    Spacer()
                    Button("Cancel") {
                        model.cancelLoading()
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .buttonStyle(.bordered)
                    .tint(.accentColor)
                }
            }
            .padding(18)
            .frame(maxWidth: 300)
            .background(
                Color(red: 0.09, green: 0.11, blue: 0.14).opacity(0.97),
                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(.white.opacity(0.1), lineWidth: 0.5)
            )
            .shadow(color: .black.opacity(0.45), radius: 24, y: 12)
        }
    }

    private var topBar: some View {
        HStack(spacing: 8) {
            statusPill
            Spacer(minLength: 4)

            if !isPhone {
                iconButton("viewfinder", label: "Fit") {
                    model.frameAll()
                }
                iconButton("folder", label: "Open") {
                    showImporter = true
                }
            }

            iconButton("list.bullet.rectangle", label: "Inspection Report") {
                model.isHistoryPresented = true
            }
            displayMenu
            measureButton
            iconButton("camera", label: "Screenshot") {
                model.captureScreenshot()
            }
            iconButton("scissors", label: "Section") {
                model.isSectionPanelPresented = true
            }
        }
    }

    private var statusPill: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(model.isDemo ? Color.orange : Color.green)
                .frame(width: 7, height: 7)
            Text(model.status)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.primary.opacity(0.9))
                .lineLimit(1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(.white.opacity(0.08), lineWidth: 0.5))
        .accessibilityElement(children: .combine)
    }

    private var displayMenu: some View {
        Menu {
            ForEach(DisplayMode.allCases) { mode in
                Button {
                    model.setDisplayMode(mode)
                } label: {
                    Label(mode.title, systemImage: mode.icon)
                }
            }
        } label: {
            iconLabel("cube")
        }
        .accessibilityLabel(Text("Display"))
    }

    private var measureButton: some View {
        Button {
            model.toggleMeasure()
        } label: {
            Image(systemName: "ruler")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(model.isMeasuring ? Color.black : Color.primary)
                .frame(width: 40, height: 40)
                .background(
                    model.isMeasuring ? Color.accentColor : Color.clear,
                    in: Circle()
                )
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.08), lineWidth: 0.5))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(model.isMeasuring ? Text("Stop Measuring") : Text("Measure"))
    }

    private var bottomArea: some View {
        VStack(spacing: 10) {
            if model.isMeasuring {
                measureModePicker
            }

            if let measurement = model.measurement {
                measurementCard(measurement)
            } else if let edgeInfo = model.edgeInfo {
                edgeInfoCard(edgeInfo)
            } else if let faceInfo = model.faceInfo {
                faceInfoCard(faceInfo)
            } else if let profile = model.sectionProfile {
                sectionProfileCard(profile)
            } else if model.sectionPickMode != nil {
                sectionPickHint
            } else if model.isMeasuring {
                hintPill
            }

            explodeControl

            if isPhone {
                compactToolbar
            }
        }
    }

    private var measureModePicker: some View {
        Picker("Measure", selection: Binding(
            get: { model.measurementMode },
            set: { model.setMeasurementMode($0) }
        )) {
            ForEach(MeasurementMode.allCases) { mode in
                Text(mode.title).tag(mode)
            }
        }
        .pickerStyle(.segmented)
        .padding(4)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var sectionPickHint: some View {
        Label(
            model.sectionPickMode == .three
                ? "Tap three points to set the section plane"
                : "Tap a face to set the section plane",
            systemImage: "scope"
        )
        .font(.system(size: 11, weight: .medium))
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: Capsule())
    }

    private var hintPill: some View {
        Label(hintText, systemImage: "hand.tap")
            .font(.system(size: 11, weight: .medium))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial, in: Capsule())
    }

    private var hintText: LocalizedStringKey {
        switch model.measurementMode {
        case .smart: "Tap an entity to measure"
        case .distance: "Choose two points to measure"
        case .angle: "Tap two faces or edges to measure the angle"
        case .edge: "Tap an edge to measure its length"
        case .face: "Tap a face to inspect"
        }
    }

    private func measurementCard(_ measurement: Measurement) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                if measurement.mode == .angle, let angleDisplay = measurement.angleDisplay {
                    Text("Angle")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                    Text(angleDisplay)
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    if measurement.value > 0.005 {
                        Text("Gap \(measurement.display)")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    if let supplement = measurement.supplementDisplay {
                        Text("Supplement \(supplement)")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    if let directed = measurement.directedDisplay {
                        Text(measurement.directedSource == "reference"
                            ? "Directed (reference) \(directed)"
                            : "Directed (view) \(directed)")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    if measurement.mode == .angle,
                       measurement.angle != nil,
                       model.canPickAngleReference {
                        HStack(spacing: 16) {
                            Button {
                                model.beginAngleReferencePick()
                            } label: {
                                Label("Pick Reference", systemImage: "scope")
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(Color.accentColor)

                            if measurement.referenceDirection != nil || !model.referencePresets.isEmpty {
                                Menu {
                                    if measurement.referenceDirection != nil {
                                        Button {
                                            model.beginSavingReferencePreset()
                                        } label: {
                                            Label("Save Reference", systemImage: "bookmark")
                                        }
                                    }
                                    if !model.referencePresets.isEmpty {
                                        Divider()
                                        ForEach(model.referencePresets) { preset in
                                            Button(preset.name) {
                                                model.applyReferencePreset(preset)
                                            }
                                        }
                                    }
                                    Divider()
                                    Button {
                                        model.isReferencePresetManagerPresented = true
                                    } label: {
                                        Label("Manage Presets", systemImage: "slider.horizontal.3")
                                    }
                                } label: {
                                    Label("Presets", systemImage: "bookmark.fill")
                                }
                                .foregroundStyle(Color.accentColor)
                            }
                        }
                        .font(.system(size: 10, weight: .semibold))
                        .lineLimit(1)
                    }
                } else {
                    Text("Distance")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                    Text(measurement.display)
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .monospacedDigit()

                    if let angle = measurement.angle {
                        Text("Angle \(angle.formatted(.number.precision(.fractionLength(0...2))))°")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
            }

            Spacer(minLength: 8)

            Text(measurement.displayExact ? "Exact" : "Approx")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(measurement.displayExact ? Color.green : Color.orange)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    (measurement.displayExact ? Color.green : Color.orange).opacity(0.12),
                    in: Capsule()
                )

            Button {
                model.dismissMeasurement()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .frame(width: 30, height: 30)
                    .background(.white.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Clear"))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.white.opacity(0.08), lineWidth: 0.5)
        )
    }

    private func edgeInfoCard(_ info: EdgeInfo) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Edge Length")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                Text(info.lengthText)
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .monospacedDigit()
            }

            Spacer(minLength: 8)

            Text("Exact")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.green)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.green.opacity(0.12), in: Capsule())

            Button {
                model.dismissMeasurement()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .frame(width: 30, height: 30)
                    .background(.white.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Clear"))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.white.opacity(0.08), lineWidth: 0.5)
        )
    }

    private func toleranceColor(_ status: FeatureToleranceStatus) -> Color {
        switch status {
        case .pass: .green
        case .geometricFail: .orange
        case .nominalFail: .red
        case .gdtFail: .red
        case .unchecked: .secondary
        }
    }

    private func sectionProfileCard(_ profile: SectionProfile) -> some View {
        let analysis = model.analyzeSection(profile)
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Section Profile")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                Text(profile.areaText)
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                HStack(spacing: 10) {
                    Text("Perimeter \(profile.perimeterText)")
                    Text("Loops \(profile.loops)")
                    Text(L10n.format("%d features", analysis.features.count))
                }
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .monospacedDigit()
            }

            Spacer(minLength: 8)

            Text(analysis.worstStatus.title)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(toleranceColor(analysis.worstStatus))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(toleranceColor(analysis.worstStatus).opacity(0.12), in: Capsule())

            Button {
                model.sectionProfile = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .frame(width: 30, height: 30)
                    .background(.white.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Clear"))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.white.opacity(0.08), lineWidth: 0.5)
        )
    }

    private func faceInfoCard(_ info: FaceInfo) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Face Info")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                Text(info.typeTitle)
                    .font(.system(size: 18, weight: .semibold))
                HStack(spacing: 10) {
                    Text(info.areaText)
                    if let radius = info.radiusText {
                        Text(radius)
                    } else if let diameter = info.diameterText {
                        Text(diameter)
                    }
                }
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .monospacedDigit()
            }

            Spacer(minLength: 8)

            Button {
                model.runSurfaceGDT()
            } label: {
                Image(systemName: "ruler")
                    .font(.system(size: 12, weight: .bold))
                    .frame(width: 30, height: 30)
                    .background(.white.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("3D GD&T"))
            .sheet(isPresented: $model.isSurfaceGDTOpen) {
                SurfaceGDTPanel(model: model)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }

            Button {
                model.dismissMeasurement()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .frame(width: 30, height: 30)
                    .background(.white.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Clear"))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.white.opacity(0.08), lineWidth: 0.5)
        )
    }

    private var explodeControl: some View {
        HStack(spacing: 10) {
            Button {
                model.toggleExplode()
            } label: {
                Image(systemName: "square.3.layers.3d")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 32, height: 32)
                    .background(.white.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Explode"))

            Slider(
                value: Binding(
                    get: { model.explode },
                    set: { model.setExplode($0) }
                ),
                in: 0...1
            )
            .tint(.accentColor)
            .accessibilityLabel(Text("Explode"))

            Text("\(Int(model.explode * 100))%")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(width: 36, alignment: .trailing)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(.white.opacity(0.08), lineWidth: 0.5))
    }

    private var compactToolbar: some View {
        HStack(spacing: 0) {
            toolbarButton("folder", title: "Open") {
                showImporter = true
            }
            toolbarButton("square.3.layers.3d", title: "Tree") {
                model.isTreePresented = true
            }
            toolbarButton("ruler", title: "Measure") {
                model.toggleMeasure()
            }
            toolbarButton("viewfinder", title: "Fit") {
                model.frameAll()
            }
        }
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(.white.opacity(0.08), lineWidth: 0.5)
        )
    }

    private func toolbarButton(_ systemName: String, title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: systemName)
                    .font(.system(size: 17, weight: .medium))
                Text(title)
                    .font(.system(size: 10, weight: .medium))
            }
            .frame(maxWidth: .infinity)
            .foregroundStyle(.primary)
        }
        .buttonStyle(.plain)
    }

    private func iconButton(_ systemName: String, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            iconLabel(systemName)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
    }

    private func iconLabel(_ systemName: String) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(.primary)
            .frame(width: 40, height: 40)
            .background(.ultraThinMaterial, in: Circle())
            .overlay(Circle().stroke(.white.opacity(0.08), lineWidth: 0.5))
    }
}

#Preview {
    ViewportView(model: AppModel())
        .preferredColorScheme(.dark)
}
