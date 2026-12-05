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

@MainActor
@Observable
final class AppModel {
    var roots: [AssemblyNode] = []
    var selectedNode: AssemblyNode?
    var measurement: Measurement?
    var faceInfo: FaceInfo?
    var edgeInfo: EdgeInfo?
    var screenshotImage: UIImage?
    var isScreenshotPresented = false
    var status = L10n.text("Loading 3D viewport…")
    var explode: Double = 0
    var isTreePresented = false
    var hidden: Set<String> = []
    var ghosted: Set<String> = []
    var displayMode: DisplayMode = .shadedEdges
    var isMeasuring = false
    var measurementMode: MeasurementMode = .distance

    init() {
        LegacyDataCleanup.runIfNeeded()
        documents.onStart = { [weak self] fileName in
            guard let self else { return }
            self.lastFileName = fileName
            self.isLoading = true
            self.loadProgress = 0
            self.loadStatus = L10n.format("Opening %@…", fileName)
            self.status = self.loadStatus
        }
        documents.onTree = { [weak self] treeJSON, hash in
            guard let self else { return }
            self.lastFileHash = hash
            self.applyTree(treeJSON)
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
    var measurementHistory: [MeasurementRecord] = []
    var isHistoryPresented = false
    var lastFileHash: String?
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
        guard let type = message["type"] as? String else { return }

        switch type {
        case "ready":
            bridge.markReady()
            if !isDemo && !roots.isEmpty {
                status = L10n.text("Model loaded")
                return
            }
            isDemo = message["demo"] as? Bool ?? false
            if let raw = message["tree"],
               let data = try? JSONSerialization.data(withJSONObject: raw),
               let root = try? JSONDecoder().decode(AssemblyNode.self, from: data) {
                roots = [root]
                nodeIndex = [:]
                index(root)
            }
            status = isDemo ? L10n.text("Demo assembly · native OCCT kernel pending") : L10n.text("Model loaded")

        case "selection":
            if let id = message["id"] as? String, let node = nodeIndex[id] {
                selectedNode = node
            } else {
                selectedNode = nil
            }

        case "measurement":
            guard let value = message["value"] as? Double else { return }
            let mode = (message["mode"] as? String).flatMap(MeasurementMode.init(rawValue:)) ?? measurementMode
            let result = Measurement(
                value: value,
                unit: message["unit"] as? String ?? "mm",
                exact: message["exact"] as? Bool ?? false,
                mode: mode
            )
            measurement = result
            if !(message["pending"] as? Bool ?? false) {
                remember(result, id: message["id"] as? String)
            }

        case "explode":
            if let value = message["value"] as? Double {
                explode = value
            }

        case "status":
            if !isDemo && !roots.isEmpty {
                return
            }
            if let text = message["message"] as? String {
                status = text
            }

        case "inspectRequest":
            handleInspectRequest(message)

        case "edgeMeasureRequest":
            handleEdgeMeasureRequest(message)

        case "entityMeasureRequest":
            handleEntityMeasureRequest(message)

        case "measureRequest":
            handleMeasureRequest(message)

        case "error":
            status = message["message"] as? String ?? L10n.text("3D viewport error")

        default:
            break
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
        isMeasuring.toggle()
        bridge.setMeasureMode(isMeasuring, mode: measurementMode.rawValue)
        if !isMeasuring {
            measurement = nil
            faceInfo = nil
            edgeInfo = nil
        }
    }

    func setMeasurementMode(_ mode: MeasurementMode) {
        measurementMode = mode
        if isMeasuring {
            bridge.setMeasureMode(true, mode: mode.rawValue)
        }
    }

    func dismissMeasurement() {
        measurement = nil
        faceInfo = nil
        edgeInfo = nil
    }

    func clearMeasurement() {
        measurement = nil
        faceInfo = nil
        edgeInfo = nil
        measurementHistory.removeAll()
        bridge.clearMeasurement()
    }

    func removeHistoryRecord(_ record: MeasurementRecord) {
        measurementHistory.removeAll { $0.id == record.id }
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
        faceInfo = nil
        switch record.mode {
        case .edge:
            edgeInfo = EdgeInfo(length: record.value)
            measurement = nil
        default:
            measurement = Measurement(
                value: record.value,
                unit: record.unit,
                exact: record.exact,
                angle: record.angle,
                mode: record.mode
            )
            edgeInfo = nil
        }
    }

    private func remember(_ measurement: Measurement, id: String?) {
        let record = MeasurementRecord(
            id: UUID().uuidString,
            mode: measurement.mode,
            value: measurement.value,
            unit: measurement.unit,
            angle: measurement.angle,
            exact: measurement.displayExact
        )
        measurementHistory.insert(record, at: 0)
        if measurementHistory.count > 100 {
            measurementHistory.removeLast(measurementHistory.count - 100)
        }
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
        var object: [String: Any] = [
            "id": mesh.id,
            "name": mesh.name,
            "url": mesh.url,
        ]
        if let color = mesh.color, color.count == 3 {
            object["color"] = color
        }
        if let edges = mesh.edgesJSON {
            object["edges"] = edges
        }
        guard let data = try? JSONSerialization.data(withJSONObject: object) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private func handleInspectRequest(_ message: [String: Any]) {
        guard let a = message["a"] as? [String: Any],
              let nodeID = a["nodeId"] as? String,
              let faceIndex = (a["faceIndex"] as? NSNumber)?.int32Value,
              faceIndex >= 0 else { return }
        let kernel = self.kernel

        Task { [weak self] in
            do {
                let json = try await Task.detached(priority: .userInitiated) {
                    try kernel.faceInfo(nodeID: nodeID, faceIndex: faceIndex)
                }.value
                await MainActor.run {
                    guard let self,
                          let data = json.data(using: .utf8),
                          let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                          let type = object["type"] as? String,
                          let area = object["area"] as? Double else { return }
                    self.faceInfo = FaceInfo(
                        type: type,
                        area: area,
                        radius: object["radius"] as? Double,
                        diameter: object["diameter"] as? Double,
                        secondaryRadius: object["secondaryRadius"] as? Double
                    )
                    self.measurement = nil
                    self.edgeInfo = nil
                }
            } catch {
                await MainActor.run {
                    self?.status = L10n.format("Measurement failed: %@", error.localizedDescription)
                }
            }
        }
    }

    private func handleEdgeMeasureRequest(_ message: [String: Any]) {
        guard let a = message["a"] as? [String: Any],
              let nodeID = a["nodeId"] as? String,
              let edgeIndex = (a["edgeIndex"] as? NSNumber)?.int32Value,
              edgeIndex >= 0 else { return }
        let kernel = self.kernel

        Task { [weak self] in
            do {
                let json = try await Task.detached(priority: .userInitiated) {
                    try kernel.edgeLength(nodeID: nodeID, edgeIndex: edgeIndex)
                }.value
                await MainActor.run {
                    guard let self,
                          let data = json.data(using: .utf8),
                          let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                          let length = object["length"] as? Double else { return }
                    self.edgeInfo = EdgeInfo(length: length)
                    self.measurement = nil
                    self.faceInfo = nil
                    self.status = L10n.text("Edge length measured")
                    self.remember(
                        Measurement(value: length, unit: "mm", exact: true, mode: .edge),
                        id: nil
                    )
                }
            } catch {
                await MainActor.run {
                    self?.status = L10n.format("Measurement failed: %@", error.localizedDescription)
                }
            }
        }
    }

    private func handleEntityMeasureRequest(_ message: [String: Any]) {
        guard let a = message["a"] as? [String: Any],
              let b = message["b"] as? [String: Any],
              let nodeA = a["nodeId"] as? String,
              let nodeB = b["nodeId"] as? String,
              let indexA = (a["index"] as? NSNumber)?.int32Value,
              let indexB = (b["index"] as? NSNumber)?.int32Value,
              let kindA = entityKind(a["kind"]),
              let kindB = entityKind(b["kind"]) else { return }
        let mode = (message["mode"] as? String).flatMap(MeasurementMode.init(rawValue:)) ?? .angle
        let kernel = self.kernel
        let first = MeasureEntity(nodeID: nodeA, kind: kindA, index: indexA)
        let second = MeasureEntity(nodeID: nodeB, kind: kindB, index: indexB)

        Task { [weak self] in
            do {
                let json = try await Task.detached(priority: .userInitiated) {
                    try kernel.measureEntities(a: first, b: second)
                }.value
                await MainActor.run {
                    self?.applyEntityMeasurement(json: json, mode: mode)
                }
            } catch {
                await MainActor.run {
                    self?.status = L10n.format("Measurement failed: %@", error.localizedDescription)
                }
            }
        }
    }

    private func applyEntityMeasurement(json: String, mode: MeasurementMode) {
        guard let data = json.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let value = object["value"] as? Double else { return }
        let result = Measurement(
            value: value,
            unit: object["unit"] as? String ?? "mm",
            exact: object["exact"] as? Bool ?? true,
            angle: object["angle"] as? Double,
            mode: mode
        )
        measurement = result
        faceInfo = nil
        edgeInfo = nil
        remember(result, id: nil)
        if let angle = result.angle {
            status = L10n.format(
                "Angle measured: %@",
                "\(angle.formatted(.number.precision(.fractionLength(0...2))))°"
            )
        }
    }

    private func entityKind(_ value: Any?) -> Int32? {
        guard let raw = value as? String else { return nil }
        switch raw {
        case "face": return 1
        case "edge": return 2
        default: return nil
        }
    }

    private func handleMeasureRequest(_ message: [String: Any]) {
        guard let a = message["a"] as? [String: Any],
              let b = message["b"] as? [String: Any],
              let nodeA = a["nodeId"] as? String,
              let nodeB = b["nodeId"] as? String else { return }
        let faceA = (a["faceIndex"] as? NSNumber)?.int32Value ?? -1
        let faceB = (b["faceIndex"] as? NSNumber)?.int32Value ?? -1
        let mode = (message["mode"] as? String).flatMap(MeasurementMode.init(rawValue:)) ?? measurementMode
        let kernel = self.kernel

        Task { [weak self] in
            do {
                let json = try await Task.detached(priority: .userInitiated) {
                    try kernel.measure(nodeA: nodeA, faceA: faceA, nodeB: nodeB, faceB: faceB)
                }.value
                await MainActor.run {
                    guard let self,
                          let data = json.data(using: .utf8),
                          let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                          let value = object["value"] as? Double else { return }
                    let result = Measurement(
                        value: value,
                        unit: object["unit"] as? String ?? "mm",
                        exact: object["exact"] as? Bool ?? true,
                        angle: object["angle"] as? Double,
                        mode: mode
                    )
                    self.measurement = result
                    self.faceInfo = nil
                    self.edgeInfo = nil
                    self.remember(result, id: nil)
                }
            } catch {
                await MainActor.run {
                    self?.status = L10n.format("Measurement failed: %@", error.localizedDescription)
                }
            }
        }
    }

    private func applyTree(_ json: String) {
        guard let data = json.data(using: .utf8),
              let root = try? JSONDecoder().decode(AssemblyNode.self, from: data) else {
            status = L10n.text("3D viewport error")
            return
        }
        roots = [root]
        nodeIndex = [:]
        index(root)
        selectedNode = nil
        measurement = nil
        faceInfo = nil
        edgeInfo = nil
        measurementHistory.removeAll()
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
