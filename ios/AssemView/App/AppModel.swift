import Foundation
import Observation
import UIKit
import CoreText
import CryptoKit

enum MeasurementMode: String, CaseIterable, Identifiable, Codable {
    case distance
    case angle
    case edge
    case face

    var id: String { rawValue }
    var title: String {
        switch self {
        case .distance: L10n.text("Distance")
        case .angle: L10n.text("Angle")
        case .edge: L10n.text("Edge")
        case .face: L10n.text("Face")
        }
    }
}

enum SectionAxis: String, CaseIterable, Identifiable {
    case x
    case y
    case z

    var id: String { rawValue }
    var title: String { L10n.text(rawValue.uppercased()) }
}

enum SnapMode: String, CaseIterable, Identifiable {
    case auto
    case nearest
    case endpoint
    case midpoint
    case center

    var id: String { rawValue }

    var title: String {
        switch self {
        case .auto: L10n.text("Auto")
        case .nearest: L10n.text("Nearest")
        case .endpoint: L10n.text("Endpoint")
        case .midpoint: L10n.text("Midpoint")
        case .center: L10n.text("Center")
        }
    }
}

struct NodeBounds: Hashable, Decodable, Sendable {
    let min: [Double]
    let max: [Double]
}

struct AssemblyNode: Identifiable, Hashable, Decodable, Sendable {
    let id: String
    let name: String
    let kind: String
    let children: [AssemblyNode]?
    let color: [Double]?
    let bounds: NodeBounds?
    let material: String?
    let density: Double?
    let volume: Double?
    let mass: Double?
    let geometryKey: String?
    let transform: [Double]?

    init(
        id: String,
        name: String,
        kind: String,
        children: [AssemblyNode]?,
        color: [Double]?,
        bounds: NodeBounds?,
        material: String?,
        density: Double?,
        volume: Double?,
        mass: Double?,
        geometryKey: String? = nil,
        transform: [Double]? = nil
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.children = children
        self.color = color
        self.bounds = bounds
        self.material = material
        self.density = density
        self.volume = volume
        self.mass = mass
        self.geometryKey = geometryKey
        self.transform = transform
    }

    var isPart: Bool { kind == "part" }
}

struct Measurement: Identifiable, Equatable {
    let id = UUID()
    let sourceID: String?
    let value: Double
    let unit: String
    let exact: Bool
    let angle: Double?
    let mode: MeasurementMode

    init(
        value: Double,
        unit: String,
        exact: Bool,
        angle: Double? = nil,
        mode: MeasurementMode = .distance,
        sourceID: String? = nil
    ) {
        self.sourceID = sourceID
        self.value = value
        self.unit = unit
        self.exact = exact
        self.angle = angle
        self.mode = mode
    }

    var displayExact: Bool { exact }

    var angleDisplay: String? {
        guard let angle else { return nil }
        return "\(angle.formatted(.number.precision(.fractionLength(0...2))))°"
    }

    var display: String {
        switch unit {
        case "mm": String(format: "%.2f mm", value)
        case "cm": String(format: "%.2f cm", value)
        case "m": String(format: "%.3f m", value)
        case "in": String(format: "%.2f in", value)
        default: String(format: "%.2f %@", value, unit)
        }
    }
}

struct MeasurementRecord: Identifiable, Equatable, Codable {
    let id: String
    let name: String
    let mode: MeasurementMode
    let value: Double
    let unit: String
    let angle: Double?
    let exact: Bool
    let createdAt: Date

    init(
        id: String,
        name: String = "",
        mode: MeasurementMode,
        value: Double,
        unit: String,
        angle: Double?,
        exact: Bool,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.mode = mode
        self.value = value
        self.unit = unit
        self.angle = angle
        self.exact = exact
        self.createdAt = createdAt
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, mode, value, unit, angle, exact, createdAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        mode = try container.decode(MeasurementMode.self, forKey: .mode)
        value = try container.decode(Double.self, forKey: .value)
        unit = try container.decode(String.self, forKey: .unit)
        angle = try container.decodeIfPresent(Double.self, forKey: .angle)
        exact = try container.decode(Bool.self, forKey: .exact)
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? .distantPast
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(mode, forKey: .mode)
        try container.encode(value, forKey: .value)
        try container.encode(unit, forKey: .unit)
        try container.encodeIfPresent(angle, forKey: .angle)
        try container.encode(exact, forKey: .exact)
        try container.encode(createdAt, forKey: .createdAt)
    }

    private var hasAngle: Bool {
        mode == .angle && angle != nil
    }

    var title: String {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedName.isEmpty { return trimmedName }
        if hasAngle { return L10n.text("Angle") }
        switch mode {
        case .edge: return L10n.text("Edge Length")
        case .face: return L10n.text("Face Area")
        default: return L10n.text("Distance")
        }
    }

    var valueText: String {
        switch unit {
        case "mm": String(format: "%.2f mm", value)
        case "cm": String(format: "%.2f cm", value)
        case "m": String(format: "%.3f m", value)
        case "in": String(format: "%.2f in", value)
        default: String(format: "%.2f %@", value, unit)
        }
    }

    var angleText: String? {
        guard let angle else { return nil }
        return "\(angle.formatted(.number.precision(.fractionLength(0...2))))°"
    }

    var primaryText: String {
        if hasAngle, let angleText { return angleText }
        return valueText
    }

}

struct EdgeInfo: Equatable {
    let length: Double

    var lengthText: String {
        "\(length.formatted(.number.precision(.fractionLength(2)))) mm"
    }
}

struct FaceInfo: Equatable {
    let type: String
    let area: Double
    let radius: Double?
    let diameter: Double?
    let secondaryRadius: Double?

    var typeTitle: String {
        L10n.text(type.capitalized)
    }

    var areaText: String {
        "\(area.formatted(.number.precision(.fractionLength(0...1)))) mm²"
    }

    var radiusText: String? {
        guard let radius else { return nil }
        return "R \(radius.formatted(.number.precision(.fractionLength(2)))) mm"
    }

    var diameterText: String? {
        guard let diameter else { return nil }
        return "Ø \(diameter.formatted(.number.precision(.fractionLength(2)))) mm"
    }
}

struct KernelMesh: Sendable {
    let id: String
    let name: String
    let url: String
    let fileName: String
    let color: [Double]?
    let edgesJSON: String?
    let transform: [Double]?
}

private struct ViewerMeshPayload: Encodable {
    let id: String
    let name: String
    let url: String
    let color: [Double]?
    let edges: String?
    let transform: [Double]?
}

@MainActor
@Observable
final class AppModel {
    var roots: [AssemblyNode] = []
    var selectedNode: AssemblyNode?
    var screenshotImage: UIImage?
    var isScreenshotPresented = false
    var status = L10n.text("Loading 3D viewport…")
    var explode: Double = 0
    var isTreePresented = false
    var hidden: Set<String> = []
    var ghosted: Set<String> = []
    private(set) var isolatedNodeID: String?
    @ObservationIgnored private var hiddenBeforeIsolation: Set<String>?

    private let measurements = MeasurementStore()
    @ObservationIgnored private lazy var measurementService = MeasurementService(
        kernel: documents.kernel,
        store: measurements
    )

    var measurement: Measurement? { measurements.measurement }
    var faceInfo: FaceInfo? { measurements.faceInfo }
    var edgeInfo: EdgeInfo? { measurements.edgeInfo }
    var measurementHistory: [MeasurementRecord] { measurements.history }
    var isMeasuring: Bool { measurements.isMeasuring }
    var measurementMode: MeasurementMode { measurements.mode }
    var suggestedMeasurementName: String {
        L10n.format("Measurement %d", measurementHistory.count + 1)
    }

    init() {
        LegacyDataCleanup.runIfNeeded()
        measurementService.onStatus = { [weak self] message in
            self?.status = message
        }
        measurementService.onSelectionResult = { [weak self] text in
            self?.bridge.setSelectionMeasurementResult(text)
        }
        documents.onStart = { [weak self] fileName in
            guard let self else { return }
            self.isLoading = true
            self.loadProgress = 0
            self.loadStatus = L10n.format("Opening %@…", fileName)
            self.status = self.loadStatus
        }
        documents.onTree = { [weak self] treeJSON, root, fingerprint in
            guard let self else { return }
            self.commitPendingDocument(fingerprint: fingerprint)
            self.applyTree(root: root)
            self.isDemo = false
            self.bridge.beginModel(treeJSON)
            self.loadStatus = L10n.text("Loading cached meshes…")
            self.status = self.loadStatus
            self.loadProgress = 0
        }
        documents.onPart = { [weak self] mesh in
            guard let self, let json = self.meshJSON(mesh) else { return }
            self.bridge.addModelPart(json)
        }
        documents.onPartEdges = { [weak self] id, json in
            self?.bridge.setPartEdges(id, json: json)
        }
        documents.onProgress = { [weak self] progress, status in
            guard let self else { return }
            self.loadProgress = progress
            self.loadStatus = status
            self.status = status
        }
        documents.onFinish = { [weak self] cancelled in
            guard let self else { return }
            if cancelled {
                self.pendingDocumentURL = nil
                self.pendingDocumentName = nil
            }
            self.bridge.endModel()
            self.isLoading = false
            self.loadProgress = 0
            self.loadStatus = ""
            self.status = cancelled
                ? L10n.text("Loading cancelled")
                : L10n.text("Model loaded")
        }
        documents.onError = { [weak self] error in
            guard let self else { return }
            self.pendingDocumentURL = nil
            self.pendingDocumentName = nil
            self.bridge.endModel()
            self.isLoading = false
            self.loadProgress = 0
            self.loadStatus = ""
            self.status = L10n.format("Unable to open file: %@", error.localizedDescription)
        }
    }
    var isHistoryPresented = false
    var isDemo = true
    var lastFileName: String?
    var isSectionEnabled = false
    var sectionAxis: SectionAxis = .x
    var sectionOffset: Double = 0.5
    var sectionFlipped = false
    var snapMode: SnapMode = .auto
    var isLoading = false
    var loadProgress: Double = 0
    var loadStatus = ""
    let bridge = ViewerBridge()
    private let documents = DocumentSession()
    private var measurementLogURL: URL?
    private var pendingDocumentURL: URL?
    private var pendingDocumentName: String?
    private var kernel: KernelClient { documents.kernel }

    private var nodeIndex: [String: AssemblyNode] = [:]

    func handle(_ message: [String: Any]) {
        guard let event = ViewerEvent(message) else { return }

        switch event {
        case let .ready(demo, tree):
            bridge.markReady()
            if !isDemo && !roots.isEmpty {
                status = L10n.text("Model loaded")
                return
            }
            isDemo = demo
            if let tree {
                roots = [tree]
                nodeIndex = [:]
                index(tree)
            }
            status = isDemo
                ? L10n.text("Sample assembly ready")
                : L10n.text("Model loaded")

        case let .selection(id):
            selectedNode = id.flatMap(node(id:))

        case let .measurement(id, value, unit, exact, angle, mode, pending):
            let resolvedMode = mode ?? measurementMode
            let result = Measurement(
                value: value,
                unit: unit,
                exact: exact,
                angle: angle,
                mode: resolvedMode,
                sourceID: id
            )
            measurements.apply(result)

        case let .explode(value):
            explode = value

        case let .status(text):
            if !isDemo && !roots.isEmpty {
                return
            }
            status = text

        case let .inspect(target):
            measurementService.inspect(target)

        case let .edgeMeasure(target, edgeIndex):
            measurementService.measureEdge(target, edgeIndex: edgeIndex)

        case let .entityMeasure(a, b, mode, id):
            measurementService.measureEntities(a: a, b: b, mode: mode, recordID: id)

        case let .measure(a, b, mode, id):
            measurementService.measure(a: a, b: b, mode: mode, recordID: id)

        case let .error(text):
            status = text
        }
    }

    func index(_ node: AssemblyNode) {
        nodeIndex[node.id] = node
        node.children?.forEach(index)
    }

    func node(id: String) -> AssemblyNode? {
        nodeIndex[id]
    }

    func firstPart() -> AssemblyNode? {
        func find(_ node: AssemblyNode) -> AssemblyNode? {
            if node.isPart { return node }
            for child in node.children ?? [] {
                if let part = find(child) { return part }
            }
            return nil
        }
        for root in roots {
            if let part = find(root) { return part }
        }
        return nil
    }

    func toggleVisibility(_ node: AssemblyNode) {
        let ids = collectIDs(node)
        let shouldHide = !hidden.contains(node.id)
        if shouldHide {
            ids.forEach { hidden.insert($0) }
            bridge.setVisibility(node.id, visible: false)
        } else {
            ids.forEach { hidden.remove($0) }
            bridge.setVisibility(node.id, visible: true)
        }
    }

    func isHidden(_ node: AssemblyNode) -> Bool {
        hidden.contains(node.id)
    }

    func select(_ node: AssemblyNode) {
        selectedNode = node
        bridge.select(node.id)
    }

    private func collectPartIDs(_ node: AssemblyNode) -> [String] {
        var result: [String] = []
        func walk(_ node: AssemblyNode) {
            if node.isPart {
                result.append(node.id)
            } else {
                node.children?.forEach(walk)
            }
        }
        walk(node)
        return result
    }

    func isGhosted(_ node: AssemblyNode) -> Bool {
        let parts = collectPartIDs(node)
        return !parts.isEmpty && parts.allSatisfy { ghosted.contains($0) }
    }

    func toggleGhost(_ node: AssemblyNode) {
        let parts = collectPartIDs(node)
        guard !parts.isEmpty else { return }
        let shouldGhost = !parts.allSatisfy { ghosted.contains($0) }
        for id in parts {
            if shouldGhost {
                ghosted.insert(id)
            } else {
                ghosted.remove(id)
            }
            bridge.setPartGhost(id, enabled: shouldGhost)
        }
        status = shouldGhost
            ? L10n.format("Ghosted: %@", node.name)
            : L10n.format("Restored: %@", node.name)
    }

    func showAll() {
        hidden.removeAll()
        isolatedNodeID = nil
        hiddenBeforeIsolation = nil
        bridge.showAll()
    }

    func isolateSelection() {
        guard let node = selectedNode else { return }
        if isolatedNodeID == node.id {
            endIsolation()
            return
        }
        if hiddenBeforeIsolation == nil {
            hiddenBeforeIsolation = hidden
        }
        let keep = Set(collectIDs(node))
        let all = Set(nodeIndex.keys)
        hidden = all.subtracting(keep)
        isolatedNodeID = node.id
        bridge.isolate(node.id)
        status = L10n.format("Isolated: %@", node.name)
    }

    func isIsolated(_ node: AssemblyNode) -> Bool {
        isolatedNodeID == node.id
    }

    private func endIsolation() {
        let restoredHidden = hiddenBeforeIsolation ?? []
        hidden = restoredHidden
        isolatedNodeID = nil
        hiddenBeforeIsolation = nil
        bridge.showAll()
        for id in restoredHidden {
            bridge.setVisibility(id, visible: false)
        }
        status = L10n.text("Show All")
    }

    func setExplode(_ value: Double) {
        let clamped = min(max(value, 0), 1)
        if clamped > 0 && isSectionEnabled {
            setSectionEnabled(false)
        }
        explode = clamped
        bridge.setExplode(explode)
    }

    func animateExplode(_ value: Double) {
        let clamped = min(max(value, 0), 1)
        if clamped > 0 && isSectionEnabled {
            setSectionEnabled(false)
        }
        explode = clamped
        bridge.animateExplode(explode)
    }

    func toggleExplode() {
        let target: Double = explode > 0.5 ? 0 : 1
        if target > 0 && isSectionEnabled {
            setSectionEnabled(false)
        }
        explode = target
        bridge.animateExplode(target)
    }

    func toggleMeasure() {
        measurements.toggleMeasuring()
        if measurements.isMeasuring {
            documents.requestMeasurementEdges()
        } else {
            status = L10n.text("Measurement cancelled · saved results remain in the log")
        }
        bridge.setMeasureMode(measurements.isMeasuring, mode: measurements.mode.rawValue)
        if measurements.isMeasuring {
            bridge.setSnapMode(snapMode.rawValue)
        }
    }

    func prepareMeasurementData() {
        documents.requestMeasurementEdges()
    }

    func setMeasurementMode(_ mode: MeasurementMode) {
        measurements.setMode(mode)
        if measurements.isMeasuring {
            bridge.setMeasureMode(true, mode: mode.rawValue)
            if mode == .distance || mode == .angle {
                bridge.setSnapMode(snapMode.rawValue)
            }
        }
    }

    func setSnapMode(_ mode: SnapMode) {
        snapMode = mode
        if measurements.isMeasuring {
            bridge.setSnapMode(mode.rawValue)
        }
    }

    func dismissMeasurement() {
        measurements.dismiss()
    }

    func cancelMeasurement() {
        if measurements.isMeasuring {
            toggleMeasure()
        } else {
            measurements.dismiss()
            bridge.clearMeasurement()
            status = L10n.text("Measurement cancelled · saved results remain in the log")
        }
    }

    @discardableResult
    func saveCurrentMeasurement(named name: String) -> Bool {
        guard let record = measurements.saveCurrentMeasurement(named: name) else { return false }
        if persistMeasurementHistory() {
            status = L10n.format("Measurement saved: %@", record.title)
        } else {
            status = L10n.text("Measurement saved, but the history log could not be written")
        }
        return true
    }

    func startAdditionalMeasurement() {
        guard isMeasuring, measurementMode == .distance else { return }
        measurements.dismiss()
        bridge.clearMeasurement()
        bridge.beginDistanceMeasurement()
    }

    func clearMeasurement() {
        measurements.clear()
        if !persistMeasurementHistory() {
            status = L10n.text("Measurement history could not be updated")
        }
        bridge.clearMeasurement()
    }

    func removeHistoryRecord(_ record: MeasurementRecord) {
        measurements.remove(record)
        if !persistMeasurementHistory() {
            status = L10n.text("Measurement history could not be updated")
        }
    }

    func exportHistoryPDF() async -> URL? {
        let result = ReportService.exportPDF(
            records: measurementHistory,
            documentName: lastFileName,
            roots: roots
        )
        switch result {
        case .success(let url):
            return url
        case .failure(let error):
            status = error.localizedDescription
            return nil
        }
    }

    func selectHistoryRecord(_ record: MeasurementRecord) {
        isHistoryPresented = false
        measurements.selectHistoryRecord(record)
    }

    func cancelLoading() {
        documents.cancel()
    }

    func toggleSection() {
        if isSectionEnabled {
            setSectionEnabled(false)
        } else {
            sectionAxis = .x
            sectionOffset = 0.5
            sectionFlipped = false
            setSectionEnabled(true)
        }
    }

    func setSectionEnabled(_ enabled: Bool) {
        isSectionEnabled = enabled
        if enabled && explode != 0 {
            explode = 0
            bridge.setExplode(0)
        }
        applySection()
    }

    func setSectionAxis(_ axis: SectionAxis) {
        if sectionAxis != axis {
            sectionAxis = axis
            sectionOffset = 0.5
            sectionFlipped = false
        }
        applySection()
    }

    func setSectionOffset(_ value: Double, rebuildCaps: Bool = true) {
        sectionOffset = min(max(value, 0), 1)
        applySection(rebuildCaps: rebuildCaps)
    }

    func flipSection() {
        sectionFlipped.toggle()
        applySection()
    }

    func resetSection() {
        isSectionEnabled = false
        sectionAxis = .x
        sectionOffset = 0.5
        sectionFlipped = false
        applySection()
    }

    private func applySection(rebuildCaps: Bool = true) {
        bridge.setSection(
            enabled: isSectionEnabled,
            axis: sectionAxis.rawValue,
            offset: sectionOffset,
            flipped: sectionFlipped,
            rebuildCaps: rebuildCaps
        )
    }

    func frameAll() {
        bridge.frameAll()
    }

    func captureScreenshot() {
        guard !isLoading else {
            status = L10n.text("Wait for the model to finish loading")
            return
        }
        let bridge = self.bridge
        Task {
            let image: UIImage? = await withCheckedContinuation { continuation in
                bridge.takeSnapshot { image in
                    continuation.resume(returning: image)
                }
            }
            guard let image else {
                status = L10n.text("Screenshot failed")
                return
            }
            screenshotImage = image
            isScreenshotPresented = true
            status = L10n.text("Screenshot ready")
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            #if DEBUG
            if let data = image.pngData() {
                let url = FileManager.default.temporaryDirectory.appendingPathComponent("assemview-screenshot.png")
                try? data.write(to: url, options: .atomic)
                NSLog("[AssemView] screenshot: %@", url.path)
            }
            #endif
        }
    }

    func resetView() {
        bridge.resetView()
    }

    func open(url: URL) {
        pendingDocumentURL = url
        pendingDocumentName = url.lastPathComponent
        isHistoryPresented = false
        measurements.stopMeasuring()
        bridge.clearMeasurement()
        bridge.setMeasureMode(false, mode: measurements.mode.rawValue)
        documents.open(url: url)
    }

    func handlePickedFile(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            open(url: url)
        case .failure(let error):
            status = L10n.format("Unable to open file: %@", error.localizedDescription)
        }
    }

    func openBundledSample() {
        guard let sample = Bundle.main.url(forResource: "as1_pe_203", withExtension: "stp") else {
            status = L10n.text("The bundled sample model could not be opened.")
            return
        }
        open(url: sample)
    }

    private func meshJSON(_ mesh: KernelMesh) -> String? {
        let payload = ViewerMeshPayload(
            id: mesh.id,
            name: mesh.name,
            url: mesh.url,
            color: mesh.color?.count == 3 ? mesh.color : nil,
            edges: mesh.edgesJSON,
            transform: mesh.transform?.count == 16 ? mesh.transform : nil
        )
        do {
            let data = try JSONEncoder().encode(payload)
            return String(decoding: data, as: UTF8.self)
        } catch {
            status = L10n.format("Unable to prepare part: %@", error.localizedDescription)
            return nil
        }
    }

    @discardableResult
    private func persistMeasurementHistory() -> Bool {
        MeasurementLogStore.save(measurementHistory, to: measurementLogURL)
    }

    private func commitPendingDocument(fingerprint: String) {
        guard let url = pendingDocumentURL else { return }
        let logURL = MeasurementLogStore.logURL(
            fileName: pendingDocumentName,
            fingerprint: fingerprint
        )
        var records = MeasurementLogStore.load(from: logURL)
        if records.isEmpty,
           let legacyURL = MeasurementLogStore.legacyLogURL(for: url) {
            let legacyRecords = MeasurementLogStore.load(from: legacyURL)
            if !legacyRecords.isEmpty {
                records = legacyRecords
                MeasurementLogStore.save(legacyRecords, to: logURL)
            }
        }
        measurementLogURL = logURL
        measurements.replaceHistory(records)
        if let name = pendingDocumentName {
            lastFileName = name
        }
        pendingDocumentURL = nil
        pendingDocumentName = nil
    }

    private func applyTree(root: AssemblyNode) {
        measurementService.reset()
        roots = [root]
        nodeIndex = [:]
        index(root)
        selectedNode = nil
        measurements.resetPresentation()
        explode = 0
        hidden.removeAll()
        ghosted.removeAll()
        isolatedNodeID = nil
        hiddenBeforeIsolation = nil
        isSectionEnabled = false
        sectionAxis = .x
        sectionOffset = 0.5
        sectionFlipped = false
        applySection()
    }

    private func collectIDs(_ node: AssemblyNode) -> [String] {
        var ids = [node.id]
        node.children?.forEach { ids.append(contentsOf: collectIDs($0)) }
        return ids
    }
}
