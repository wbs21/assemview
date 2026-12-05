import Foundation
import Observation
import UIKit
import CoreText
import CryptoKit

enum DisplayMode: String, CaseIterable, Identifiable {
    case shadedEdges
    case wireframe

    var id: String { rawValue }

    var title: String {
        switch self {
        case .shadedEdges: L10n.text("Shaded + Edges")
        case .wireframe: L10n.text("Wireframe")
        }
    }

    var icon: String {
        switch self {
        case .shadedEdges: "cube.fill"
        case .wireframe: "grid"
        }
    }
}

enum MeasurementMode: String, CaseIterable, Identifiable {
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

    var isPart: Bool { kind == "part" }
}

struct Measurement: Identifiable, Equatable {
    let id = UUID()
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
        mode: MeasurementMode = .distance
    ) {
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

struct MeasurementRecord: Identifiable, Equatable {
    let id: String
    let mode: MeasurementMode
    let value: Double
    let unit: String
    let angle: Double?
    let exact: Bool

    private var hasAngle: Bool {
        mode == .angle && angle != nil
    }

    var title: String {
        if hasAngle { return L10n.text("Angle") }
        switch mode {
        case .edge: return L10n.text("Edge Length")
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
}

private struct ViewerMeshPayload: Encodable {
    let id: String
    let name: String
    let url: String
    let color: [Double]?
    let edges: String?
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
    var displayMode: DisplayMode = .shadedEdges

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

    init() {
        LegacyDataCleanup.runIfNeeded()
        measurementService.onStatus = { [weak self] message in
            self?.status = message
        }
        documents.onStart = { [weak self] fileName in
            guard let self else { return }
            self.lastFileName = fileName
            self.isLoading = true
            self.loadProgress = 0
            self.loadStatus = L10n.format("Opening %@…", fileName)
            self.status = self.loadStatus
        }
        documents.onTree = { [weak self] treeJSON, root in
            guard let self else { return }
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
        documents.onProgress = { [weak self] progress, status in
            guard let self else { return }
            self.loadProgress = progress
            self.loadStatus = status
            self.status = status
        }
        documents.onFinish = { [weak self] cancelled in
            guard let self else { return }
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
    var isSectionPanelPresented = false
    var isLoading = false
    var loadProgress: Double = 0
    var loadStatus = ""
    let bridge = ViewerBridge()
    private let documents = DocumentSession()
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
                ? L10n.text("Demo assembly · native OCCT kernel pending")
                : L10n.text("Model loaded")

        case let .selection(id):
            selectedNode = id.flatMap(node(id:))

        case let .measurement(value, unit, exact, mode, pending):
            let result = Measurement(
                value: value,
                unit: unit,
                exact: exact,
                mode: mode ?? measurementMode
            )
            measurements.apply(result, remember: !pending)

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

        case let .entityMeasure(a, b, mode):
            measurementService.measureEntities(a: a, b: b, mode: mode)

        case let .measure(a, b, mode):
            measurementService.measure(a: a, b: b, mode: mode)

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
        bridge.showAll()
    }

    func isolateSelection() {
        guard let node = selectedNode else { return }
        let keep = Set(collectIDs(node))
        let all = Set(nodeIndex.keys)
        hidden = all.subtracting(keep)
        bridge.isolate(node.id)
        status = L10n.format("Isolated: %@", node.name)
    }

    func setExplode(_ value: Double) {
        explode = min(max(value, 0), 1)
        bridge.setExplode(explode)
    }

    func toggleExplode() {
        let target: Double = explode > 0.5 ? 0 : 1
        explode = target
        bridge.animateExplode(target)
    }

    func setDisplayMode(_ mode: DisplayMode) {
        displayMode = mode
        bridge.setDisplayMode(mode.rawValue)
    }

    func toggleMeasure() {
        measurements.toggleMeasuring()
        bridge.setMeasureMode(measurements.isMeasuring, mode: measurements.mode.rawValue)
    }

    func setMeasurementMode(_ mode: MeasurementMode) {
        measurements.setMode(mode)
        if measurements.isMeasuring {
            bridge.setMeasureMode(true, mode: mode.rawValue)
        }
    }

    func dismissMeasurement() {
        measurements.dismiss()
    }

    func clearMeasurement() {
        measurements.clear()
        bridge.clearMeasurement()
    }

    func removeHistoryRecord(_ record: MeasurementRecord) {
        measurements.remove(record)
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

    func setSectionEnabled(_ enabled: Bool) {
        isSectionEnabled = enabled
        applySection()
    }

    func setSectionAxis(_ axis: SectionAxis) {
        sectionAxis = axis
        applySection()
    }

    func setSectionOffset(_ value: Double) {
        sectionOffset = min(max(value, 0), 1)
        applySection()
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

    private func applySection() {
        bridge.setSection(
            enabled: isSectionEnabled,
            axis: sectionAxis.rawValue,
            offset: sectionOffset,
            flipped: sectionFlipped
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

    func handlePickedFile(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            documents.open(url: url)
        case .failure(let error):
            status = L10n.format("Unable to open file: %@", error.localizedDescription)
        }
    }

    private func meshJSON(_ mesh: KernelMesh) -> String? {
        let payload = ViewerMeshPayload(
            id: mesh.id,
            name: mesh.name,
            url: mesh.url,
            color: mesh.color?.count == 3 ? mesh.color : nil,
            edges: mesh.edgesJSON
        )
        do {
            let data = try JSONEncoder().encode(payload)
            return String(decoding: data, as: UTF8.self)
        } catch {
            status = L10n.format("Unable to prepare part: %@", error.localizedDescription)
            return nil
        }
    }

    private func applyTree(root: AssemblyNode) {
        measurementService.reset()
        roots = [root]
        nodeIndex = [:]
        index(root)
        selectedNode = nil
        measurements.clear()
        explode = 0
        hidden.removeAll()
        ghosted.removeAll()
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
