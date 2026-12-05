import Foundation
import Observation
import UIKit
import CoreText
import CryptoKit

enum DisplayMode: String, CaseIterable, Identifiable {
    case shadedEdges
    case shaded
    case wireframe
    case xray

    var id: String { rawValue }

    var title: String {
        switch self {
        case .shadedEdges: L10n.text("Shaded + Edges")
        case .shaded: L10n.text("Shaded")
        case .wireframe: L10n.text("Wireframe")
        case .xray: L10n.text("X-Ray")
        }
    }

    var icon: String {
        switch self {
        case .shadedEdges: "cube.fill"
        case .shaded: "square.fill"
        case .wireframe: "grid"
        case .xray: "cube.transparent"
        }
    }
}

enum MeasurementMode: String, CaseIterable, Identifiable {
    case smart
    case distance
    case angle
    case edge
    case face

    var id: String { rawValue }
    var title: String {
        switch self {
        case .smart: L10n.text("Smart")
        case .distance: L10n.text("Distance")
        case .angle: L10n.text("Angle")
        case .edge: L10n.text("Edge")
        case .face: L10n.text("Face")
        }
    }
}

enum SectionPickMode: String {
    case face
    case three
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
    let angleExact: Bool?
    let supplementAngle: Double?
    let directedAngle: Double?
    let directedSource: String?
    let referenceDirection: [Double]?
    let mode: MeasurementMode

    init(
        value: Double,
        unit: String,
        exact: Bool,
        angle: Double? = nil,
        angleExact: Bool? = nil,
        supplementAngle: Double? = nil,
        directedAngle: Double? = nil,
        directedSource: String? = nil,
        referenceDirection: [Double]? = nil,
        mode: MeasurementMode = .distance
    ) {
        self.value = value
        self.unit = unit
        self.exact = exact
        self.angle = angle
        self.angleExact = angleExact
        self.supplementAngle = supplementAngle
        self.directedAngle = directedAngle
        self.directedSource = directedSource
        self.referenceDirection = referenceDirection
        self.mode = mode
    }

    var directedDisplay: String? {
        guard let directedAngle, abs(directedAngle) > 0.01 else { return nil }
        let sign = directedAngle > 0 ? "+" : ""
        return "\(sign)\(directedAngle.formatted(.number.precision(.fractionLength(0...2))))°"
    }

    var supplementDisplay: String? {
        guard let supplementAngle, let angle else { return nil }
        guard abs(supplementAngle - angle) > 0.01 else { return nil }
        return "\(supplementAngle.formatted(.number.precision(.fractionLength(0...2))))°"
    }

    var displayExact: Bool {
        if mode == .angle, angle != nil {
            return exact && (angleExact ?? true)
        }
        return exact
    }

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
    let supplementAngle: Double?
    let directedAngle: Double?
    let directedSource: String?
    let exact: Bool
    let date: Date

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

    var supplementValueText: String? {
        guard let supplementAngle, let angle, abs(supplementAngle - angle) > 0.01 else {
            return nil
        }
        return "\(supplementAngle.formatted(.number.precision(.fractionLength(0...2))))°"
    }

    var supplementText: String? {
        guard let supplementValueText else { return nil }
        return L10n.format("Supplement %@", supplementValueText)
    }

    var directedValueText: String? {
        guard let directedAngle, abs(directedAngle) > 0.01 else { return nil }
        let sign = directedAngle > 0 ? "+" : ""
        return "\(sign)\(directedAngle.formatted(.number.precision(.fractionLength(0...2))))°"
    }

    var angleColumnText: String? {
        guard let angleText else { return nil }
        var parts = [angleText]
        if let supplementValueText { parts.append(supplementValueText) }
        if let directedValueText { parts.append(directedValueText) }
        return parts.joined(separator: " / ")
    }

    var primaryText: String {
        if hasAngle, let angleText { return angleText }
        return valueText
    }

    var secondaryText: String? {
        if hasAngle {
            var parts: [String] = []
            if value > 0.005 {
                parts.append(L10n.format("Gap %@", valueText))
            }
            if let supplementText {
                parts.append(supplementText)
            }
            if let directedValueText {
                let label = directedSource == "reference" ? "Directed (reference) %@" : "Directed (view) %@"
                parts.append(L10n.format(label, directedValueText))
            }
            return parts.isEmpty ? nil : parts.joined(separator: " · ")
        }
        if let angleText { return L10n.format("Angle %@", angleText) }
        return nil
    }
}

struct EdgeInfo: Equatable {
    let length: Double

    var lengthText: String {
        "\(length.formatted(.number.precision(.fractionLength(2)))) mm"
    }
}

enum SectionPrimitive: Equatable {
    case line(a: [Double], b: [Double])
    case arc(center: [Double], radius: Double, start: Double, end: Double)
    case circle(center: [Double], radius: Double)
    case ellipse(center: [Double], major: [Double], majorRadius: Double, ratio: Double, start: Double, end: Double)
    case spline(degree: Int, rational: Bool, periodic: Bool, closed: Bool, knots: [Double], weights: [Double], poles: [[Double]])
    case polyline(points: [[Double]])
}

struct SectionProfile: Equatable {
    let area: Double
    let perimeter: Double
    let loops: Int
    let profiles: [[[Double]]]
    let primitives: [[SectionPrimitive]]

    var areaText: String {
        "\(area.formatted(.number.precision(.fractionLength(0...1)))) mm²"
    }

    var perimeterText: String {
        "\(perimeter.formatted(.number.precision(.fractionLength(1)))) mm"
    }
}

private struct AngleRequest {
    let a: MeasureEntity
    let b: MeasureEntity
    let annotationID: String?
    let mode: MeasurementMode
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
    var sectionProfile: SectionProfile?
    var edgeInfo: EdgeInfo?
    var screenshotImage: UIImage?
    var isScreenshotPresented = false
    var isMeasuringSection = false
    var status = L10n.text("Loading 3D viewport…")
    var explode: Double = 0
    var isTreePresented = false
    var hidden: Set<String> = []
    var displayMode: DisplayMode = .shadedEdges
    var isMeasuring = false
    var measurementMode: MeasurementMode = .smart
    var isPickingAngleReference = false
    @ObservationIgnored private var lastAngleRequest: AngleRequest?

    init() {
    }
    var measurementHistory: [MeasurementRecord] = []
    var isHistoryPresented = false
    var reportIncludesModelInfo: Bool = UserDefaults.standard.object(forKey: "reportIncludesModelInfo") as? Bool ?? true {
        didSet { UserDefaults.standard.set(reportIncludesModelInfo, forKey: "reportIncludesModelInfo") }
    }
    var reportIncludesBOM: Bool = UserDefaults.standard.object(forKey: "reportIncludesBOM") as? Bool ?? true {
        didSet { UserDefaults.standard.set(reportIncludesBOM, forKey: "reportIncludesBOM") }
    }
    var reportIncludesSnapshot: Bool = UserDefaults.standard.object(forKey: "reportIncludesSnapshot") as? Bool ?? true {
        didSet { UserDefaults.standard.set(reportIncludesSnapshot, forKey: "reportIncludesSnapshot") }
    }
    var bomHierarchical: Bool = UserDefaults.standard.object(forKey: "bomHierarchical") as? Bool ?? false {
        didSet { UserDefaults.standard.set(bomHierarchical, forKey: "bomHierarchical") }
    }
    var lastFileHash: String?
    var isDemo = true
    var lastFileName: String?
    var isSectionEnabled = false
    var sectionAxis: SectionAxis = .x
    var sectionOffset: Double = 0.5
    var sectionFlipped = false
    var isSectionPanelPresented = false
    var sectionPickMode: SectionPickMode?
    var sectionIsCustom = false
    var isLoading = false
    var loadProgress: Double = 0
    var loadStatus = ""
    @ObservationIgnored private var loadTask: Task<Void, Never>?
    @ObservationIgnored private var loadToken = UUID()

    let bridge = ViewerBridge()
    private let kernel = KernelClient()
    private let fileManager = FileManager.default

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
            if result.mode == .angle, message["pending"] as? Bool == true {
                lastAngleRequest = nil
            }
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

        case "sectionPlane":
            handleSectionPlane(message)

        case "sectionFace":
            sectionPickMode = nil
            sectionIsCustom = true
            isSectionEnabled = true
            status = (message["kind"] as? String) == "three"
                ? L10n.text("Section set from three points")
                : L10n.text("Section set from face")

        case "sectionFacePick":
            handleSectionFacePick(message)

        case "edgeMeasureRequest":
            handleEdgeMeasureRequest(message)

        case "entityMeasureRequest":
            handleEntityMeasureRequest(message)

        case "angleReferencePick":
            handleAngleReferencePick(message)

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
            lastAngleRequest = nil
            isPickingAngleReference = false
            bridge.setAngleReferencePickMode(false)
        }
    }

    func setMeasurementMode(_ mode: MeasurementMode) {
        measurementMode = mode
        if isMeasuring {
            bridge.setMeasureMode(true, mode: mode.rawValue)
        }
    }

    var canPickAngleReference: Bool {
        lastAngleRequest != nil
    }

    func beginAngleReferencePick() {
        guard lastAngleRequest != nil else { return }
        isPickingAngleReference = true
        bridge.setAngleReferencePickMode(true)
        status = L10n.text("Pick a reference edge or face")
    }

    func debugAngleReferencePick() {
        handleAngleReferencePick([
            "nodeId": "root/0/0",
            "kind": "face",
            "index": NSNumber(value: 0)
        ])
    }

    func dismissMeasurement() {
        measurement = nil
        faceInfo = nil
        edgeInfo = nil
        lastAngleRequest = nil
        isPickingAngleReference = false
        bridge.setAngleReferencePickMode(false)
    }

    func clearMeasurement() {
        measurement = nil
        faceInfo = nil
        edgeInfo = nil
        lastAngleRequest = nil
        isPickingAngleReference = false
        measurementHistory.removeAll()
        bridge.setAngleReferencePickMode(false)
        bridge.clearMeasurement()
    }

    func removeHistoryRecord(_ record: MeasurementRecord) {
        measurementHistory.removeAll { $0.id == record.id }
        bridge.removeAnnotation(record.id)
    }

    func exportHistoryPDF() async -> URL? {
        let snapshot: UIImage? = reportIncludesSnapshot
            ? await withCheckedContinuation { continuation in
                bridge.takeSnapshot { image in
                    continuation.resume(returning: image)
                }
            }
            : nil
        guard let data = MeasurementReport.makePDF(
            records: measurementHistory,
            documentName: lastFileName,
            modelInfo: reportIncludesModelInfo ? buildModelReportInfo() : nil,
            bom: reportIncludesBOM ? buildBOM() : [],
            snapshot: snapshot
        ) else {
            return nil
        }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("assemview-measurements.pdf")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    private func buildModelReportInfo() -> ModelReportInfo {
        var partCount = 0
        var assemblyCount = 0
        func walk(_ node: AssemblyNode) {
            if node.isPart {
                partCount += 1
            } else {
                assemblyCount += 1
                node.children?.forEach(walk)
            }
        }
        roots.forEach(walk)

        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        let section: String
        if !isSectionEnabled {
            section = L10n.text("Off")
        } else if sectionIsCustom {
            section = L10n.text("Custom plane")
        } else {
            section = "\(sectionAxis.rawValue.uppercased()) \(Int((sectionOffset * 100).rounded()))%"
        }

        return ModelReportInfo(
            partCount: partCount,
            assemblyCount: assemblyCount,
            measurementCount: measurementHistory.count,
            displayMode: displayMode.title,
            section: section,
            explodePercent: Int((explode * 100).rounded()),
            units: "mm",
            appVersion: "\(version) (\(build))"
        )
    }

    func bomAggregate(for node: AssemblyNode) -> (quantity: Int, volumeCM3: Double?, massGrams: Double?) {
        if node.isPart {
            return (1, node.volume.map { $0 / 1000.0 }, node.mass)
        }
        var quantity = 0
        var volume = 0.0
        var mass = 0.0
        var volumeKnown = true
        var massKnown = true
        for child in node.children ?? [] {
            let aggregate = bomAggregate(for: child)
            quantity += aggregate.quantity
            if volumeKnown {
                if let childVolume = aggregate.volumeCM3 {
                    volume += childVolume
                } else {
                    volumeKnown = false
                }
            }
            if massKnown {
                if let childMass = aggregate.massGrams {
                    mass += childMass
                } else {
                    massKnown = false
                }
            }
        }
        return (quantity, volumeKnown ? volume : nil, massKnown ? mass : nil)
    }

    private func buildBOM() -> [BOMRow] {
        if bomHierarchical {
            var rows: [BOMRow] = []
            func walk(_ node: AssemblyNode, level: Int, path: [String]) {
                if node.isPart {
                    let name = node.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    rows.append(
                        BOMRow(
                            name: name.isEmpty ? node.id : name,
                            quantity: 1,
                            nodeIDs: [node.id],
                            path: (path + [node.name]).joined(separator: " / "),
                            material: node.material,
                            volumeCM3: node.volume.map { $0 / 1000.0 },
                            massGrams: node.mass,
                            level: level,
                            isAssembly: false
                        )
                    )
                } else {
                    let aggregate = bomAggregate(for: node)
                    rows.append(
                        BOMRow(
                            name: node.name,
                            quantity: aggregate.quantity,
                            nodeIDs: [node.id],
                            path: path.joined(separator: " / "),
                            material: nil,
                            volumeCM3: aggregate.volumeCM3,
                            massGrams: aggregate.massGrams,
                            level: level,
                            isAssembly: true
                        )
                    )
                    let nextPath = path + [node.name]
                    node.children?.forEach { walk($0, level: level + 1, path: nextPath) }
                }
            }
            roots.forEach { walk($0, level: 0, path: []) }
            return rows
        }

        struct Group {
            var quantity = 0
            var nodes: [String] = []
            var material: String?
            var mixedMaterial = false
            var volume: Double? = 0
            var mass: Double? = 0
            var volumeKnown = true
            var massKnown = true
            var path = ""
        }
        var grouped: [String: Group] = [:]

        func walk(_ node: AssemblyNode, path: [String]) {
            if node.isPart {
                let name = node.name.trimmingCharacters(in: .whitespacesAndNewlines)
                let key = name.isEmpty ? node.id : name
                var group = grouped[key] ?? Group()
                if group.quantity == 0 {
                    group.path = (path + [name]).joined(separator: " / ")
                }
                group.quantity += 1
                group.nodes.append(node.id)
                if let material = node.material, !material.isEmpty {
                    if group.material == nil {
                        group.material = material
                    } else if group.material != material {
                        group.mixedMaterial = true
                    }
                }
                if group.volumeKnown {
                    if let volume = node.volume {
                        group.volume = (group.volume ?? 0) + volume / 1000.0
                    } else {
                        group.volumeKnown = false
                        group.volume = nil
                    }
                }
                if group.massKnown {
                    if let mass = node.mass {
                        group.mass = (group.mass ?? 0) + mass
                    } else {
                        group.massKnown = false
                        group.mass = nil
                    }
                }
                grouped[key] = group
            } else {
                let nextPath = path + [node.name]
                node.children?.forEach { walk($0, path: nextPath) }
            }
        }
        roots.forEach { walk($0, path: []) }

        return grouped.map { key, value in
            BOMRow(
                name: key,
                quantity: value.quantity,
                nodeIDs: value.nodes,
                path: value.path,
                material: value.mixedMaterial ? L10n.text("Mixed") : value.material,
                volumeCM3: value.volume,
                massGrams: value.mass,
                level: 0,
                isAssembly: false
            )
        }
        .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func selectHistoryRecord(_ record: MeasurementRecord) {
        isHistoryPresented = false
        bridge.focusAnnotation(record.id)
        lastAngleRequest = nil
        isPickingAngleReference = false
        bridge.setAngleReferencePickMode(false)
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
        guard let id, !id.isEmpty else { return }
        let record = MeasurementRecord(
            id: id,
            mode: measurement.mode,
            value: measurement.value,
            unit: measurement.unit,
            angle: measurement.angle,
            supplementAngle: measurement.supplementAngle,
            directedAngle: measurement.directedAngle,
            directedSource: measurement.directedSource,
            exact: measurement.displayExact,
            date: .now
        )
        if let index = measurementHistory.firstIndex(where: { $0.id == id }) {
            measurementHistory[index] = record
        } else {
            measurementHistory.insert(record, at: 0)
            if measurementHistory.count > 100 {
                measurementHistory.removeLast(measurementHistory.count - 100)
            }
        }
    }

    func cancelLoading() {
        loadToken = UUID()
        loadTask?.cancel()
        kernel.cancel()
        isLoading = false
        loadProgress = 0
        loadStatus = ""
        status = L10n.text("Loading cancelled")
        bridge.endModel()
    }

    func setSectionEnabled(_ enabled: Bool) {
        isSectionEnabled = enabled
        sectionIsCustom = false
        clearSectionProfile()
        applySection()
    }

    func setSectionAxis(_ axis: SectionAxis) {
        sectionAxis = axis
        sectionIsCustom = false
        clearSectionProfile()
        applySection()
    }

    func setSectionOffset(_ value: Double) {
        sectionOffset = min(max(value, 0), 1)
        sectionIsCustom = false
        clearSectionProfile()
        applySection()
    }

    func flipSection() {
        sectionFlipped.toggle()
        sectionIsCustom = false
        clearSectionProfile()
        applySection()
    }

    func resetSection() {
        isSectionEnabled = false
        sectionAxis = .x
        sectionOffset = 0.5
        sectionFlipped = false
        sectionIsCustom = false
        sectionPickMode = nil
        clearSectionProfile()
        isMeasuringSection = false
        bridge.setSectionPickMode(false)
        applySection()
    }

    private func updateSectionProfile(_ profile: SectionProfile) {
        sectionProfile = profile
    }

    private func clearSectionProfile() {
        sectionProfile = nil
    }

    func measureSection() {
        guard isSectionEnabled else {
            status = L10n.text("Section is off")
            return
        }
        isMeasuringSection = true
        bridge.measureSection()
    }

    private func handleSectionFacePick(_ message: [String: Any]) {
        guard let nodeID = message["nodeId"] as? String,
              let faceIndex = (message["faceIndex"] as? NSNumber)?.int32Value,
              faceIndex >= 0,
              let point = message["point"] as? [Double],
              point.count == 3,
              let normal = message["normal"] as? [Double],
              normal.count == 3 else { return }
        let kernel = self.kernel

        Task { [weak self] in
            let normalJSON = try? await Task.detached(priority: .userInitiated) {
                try kernel.faceNormal(
                    nodeID: nodeID,
                    faceIndex: faceIndex,
                    x: point[0],
                    y: point[1],
                    z: point[2]
                )
            }.value

            var resolvedPoint = point
            var resolvedNormal = normal
            var exact = false

            if let normalJSON,
               let data = normalJSON.data(using: .utf8),
               let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let surfacePoint = (object["point"] as? [NSNumber])?.map(\.doubleValue),
               surfacePoint.count == 3,
               let surfaceNormal = (object["normal"] as? [NSNumber])?.map(\.doubleValue),
               surfaceNormal.count == 3 {
                resolvedPoint = surfacePoint
                resolvedNormal = surfaceNormal
                exact = true
            }

            await MainActor.run {
                guard let self else { return }
                self.bridge.setSectionFromFaceExact(point: resolvedPoint, normal: resolvedNormal)
                self.sectionPickMode = nil
                self.sectionIsCustom = true
                self.isSectionEnabled = true
                self.clearSectionProfile()
                self.isMeasuringSection = false
                self.status = exact
                    ? L10n.text("Section set from B-Rep face")
                    : L10n.text("Section set from mesh face")
            }
        }
    }

    private func handleSectionPlane(_ message: [String: Any]) {
        guard let normal = message["normal"] as? [Double],
              let point = message["point"] as? [Double],
              normal.count == 3, point.count == 3 else { return }
        let kernel = self.kernel
        Task { [weak self] in
            do {
                let json = try await Task.detached(priority: .userInitiated) {
                    try kernel.section(normal: normal, point: point)
                }.value
                await MainActor.run {
                    guard let self,
                          let data = json.data(using: .utf8),
                          let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                          let area = object["area"] as? Double,
                          let perimeter = object["perimeter"] as? Double,
                          let loops = object["loops"] as? Int else {
                        self?.isMeasuringSection = false
                        return
                    }
                    let profiles = (object["profiles"] as? [[[NSNumber]]])?.map {
                        $0.map { $0.map(\.doubleValue) }
                    } ?? []
                    let primitives = (object["primitives"] as? [[[String: Any]]])?.map { loop in
                        loop.compactMap { primitive -> SectionPrimitive? in
                            guard let type = primitive["type"] as? String else { return nil }
                            switch type {
                            case "line":
                                guard let a = (primitive["a"] as? [NSNumber])?.map(\.doubleValue),
                                      let b = (primitive["b"] as? [NSNumber])?.map(\.doubleValue),
                                      a.count == 2, b.count == 2 else { return nil }
                                return .line(a: a, b: b)
                            case "arc":
                                guard let center = (primitive["center"] as? [NSNumber])?.map(\.doubleValue),
                                      let radius = (primitive["radius"] as? NSNumber)?.doubleValue,
                                      let start = (primitive["start"] as? NSNumber)?.doubleValue,
                                      let end = (primitive["end"] as? NSNumber)?.doubleValue,
                                      center.count == 2 else { return nil }
                                return .arc(center: center, radius: radius, start: start, end: end)
                            case "circle":
                                guard let center = (primitive["center"] as? [NSNumber])?.map(\.doubleValue),
                                      let radius = (primitive["radius"] as? NSNumber)?.doubleValue,
                                      center.count == 2 else { return nil }
                                return .circle(center: center, radius: radius)
                            case "ellipse":
                                guard let center = (primitive["center"] as? [NSNumber])?.map(\.doubleValue),
                                      let major = (primitive["major"] as? [NSNumber])?.map(\.doubleValue),
                                      let majorRadius = (primitive["majorRadius"] as? NSNumber)?.doubleValue,
                                      let ratio = (primitive["ratio"] as? NSNumber)?.doubleValue,
                                      let start = (primitive["start"] as? NSNumber)?.doubleValue,
                                      let end = (primitive["end"] as? NSNumber)?.doubleValue,
                                      center.count == 2, major.count == 2 else { return nil }
                                return .ellipse(center: center, major: major, majorRadius: majorRadius, ratio: ratio, start: start, end: end)
                            case "spline":
                                guard let degree = (primitive["degree"] as? NSNumber)?.intValue,
                                      let knots = (primitive["knots"] as? [NSNumber])?.map(\.doubleValue),
                                      let weights = (primitive["weights"] as? [NSNumber])?.map(\.doubleValue),
                                      let poles = (primitive["poles"] as? [[NSNumber]])?.map({ $0.map(\.doubleValue) }) else {
                                    return nil
                                }
                                return .spline(
                                    degree: degree,
                                    rational: primitive["rational"] as? Bool ?? false,
                                    periodic: primitive["periodic"] as? Bool ?? false,
                                    closed: primitive["closed"] as? Bool ?? false,
                                    knots: knots,
                                    weights: weights,
                                    poles: poles
                                )
                            case "polyline":
                                guard let points = (primitive["points"] as? [[NSNumber]])?.map({ $0.map(\.doubleValue) }) else {
                                    return nil
                                }
                                return .polyline(points: points)
                            default:
                                return nil
                            }
                        }
                    } ?? []
                    self.updateSectionProfile(
                        SectionProfile(
                            area: area,
                            perimeter: perimeter,
                            loops: loops,
                            profiles: profiles,
                            primitives: primitives
                        )
                    )
                    self.isMeasuringSection = false
                }
            } catch {
                await MainActor.run {
                    self?.isMeasuringSection = false
                    self?.status = L10n.format("Measurement failed: %@", error.localizedDescription)
                }
            }
        }
    }

    func beginSectionFacePick() {
        isSectionPanelPresented = false
        sectionPickMode = .face
        isSectionEnabled = true
        bridge.setSectionPickMode(true, mode: "face")
        status = L10n.text("Tap a face to set the section plane")
    }

    func beginSectionThreePointPick() {
        isSectionPanelPresented = false
        sectionPickMode = .three
        isSectionEnabled = true
        bridge.setSectionPickMode(true, mode: "three")
        status = L10n.text("Tap three points to set the section plane")
    }

    func cancelSectionPick() {
        sectionPickMode = nil
        bridge.setSectionPickMode(false)
        status = L10n.text("Model loaded")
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
            let accessed = url.startAccessingSecurityScopedResource()
            defer {
                if accessed { url.stopAccessingSecurityScopedResource() }
            }
            do {
                let localURL = try copyToCache(url)
                lastFileName = url.lastPathComponent
                status = L10n.format("Opening %@…", url.lastPathComponent)
                openInKernel(localURL)
            } catch {
                status = L10n.format("Unable to open file: %@", error.localizedDescription)
            }
        case .failure(let error):
            status = L10n.format("Unable to open file: %@", error.localizedDescription)
        }
    }

    private func openInKernel(_ url: URL) {
        loadTask?.cancel()
        kernel.cancel()

        let token = UUID()
        loadToken = token
        let kernel = self.kernel
        isLoading = true
        loadProgress = 0
        loadStatus = L10n.format("Opening %@…", url.lastPathComponent)

        loadTask = Task { [weak self] in
            do {
                let hash = try await Task.detached(priority: .userInitiated) {
                    try kernel.fileHash(url)
                }.value
                try Task.checkCancellation()

                // Native B-Rep is still needed for exact measurement; the cache
                // only skips tessellation.
                let treeJSON = try await Task.detached(priority: .userInitiated) {
                    try kernel.open(path: url.path)
                }.value
                try Task.checkCancellation()

                guard let root = Self.decodeTree(treeJSON) else {
                    throw KernelError(message: "Could not decode the STEP tree")
                }
                let parts = Self.partNodes(in: root)
                guard !parts.isEmpty else {
                    throw KernelError(message: "The STEP file contains no parts")
                }

                if let cached = kernel.cachedModel(hash: hash) {
                    NSLog("[AssemView] cache hit: %@", hash)
                    await MainActor.run {
                        guard let self, self.loadToken == token else { return }
                        self.lastFileHash = hash
                        self.applyTree(treeJSON)
                        self.isDemo = false
                        self.bridge.beginModel(treeJSON)
                        self.loadStatus = L10n.text("Loading cached meshes…")
                        self.status = self.loadStatus
                        self.loadProgress = 0
                    }

                    for (index, mesh) in cached.meshes.enumerated() {
                        try Task.checkCancellation()
                        let url = "assemview://viewer/mesh/\(mesh.file)"
                        let part = KernelMesh(
                            id: mesh.id,
                            name: mesh.name,
                            url: url,
                            fileName: mesh.file,
                            color: mesh.color,
                            edgesJSON: mesh.edges
                        )
                        await MainActor.run {
                            guard let self, self.loadToken == token else { return }
                            if let json = self.meshJSON(part) {
                                self.bridge.addModelPart(json)
                            }
                            self.loadProgress = Double(index + 1) / Double(cached.meshes.count)
                        }
                    }

                    await MainActor.run {
                        guard let self, self.loadToken == token else { return }
                        self.bridge.endModel()
                        self.isLoading = false
                        self.loadProgress = 0
                        self.loadStatus = ""
                        self.status = L10n.text("Model loaded")
                    }
                    return
                }

                await MainActor.run {
                    guard let self, self.loadToken == token else { return }
                    self.lastFileHash = hash
                    self.applyTree(treeJSON)
                    self.isDemo = false
                    self.bridge.beginModel(treeJSON)
                    self.loadStatus = L10n.format("Preparing part %d of %d…", 1, parts.count)
                    self.status = self.loadStatus
                    self.loadProgress = 0
                }

                var produced: [KernelMesh] = []
                let slowLoad = ProcessInfo.processInfo.arguments.contains("-SlowLoad")
                for (index, part) in parts.enumerated() {
                    try Task.checkCancellation()
                    if slowLoad {
                        try? await Task.sleep(nanoseconds: 250_000_000)
                    }
                    let file = try await Task.detached(priority: .userInitiated) {
                        try kernel.tessellate(
                            nodeID: part.id,
                            fileName: "\(hash)-part-\(index).bin"
                        )
                    }.value
                    try Task.checkCancellation()
                    let edgesJSON = try? await Task.detached(priority: .utility) {
                        try kernel.edgesJSON(nodeID: part.id)
                    }.value
                    let mesh = KernelMesh(
                        id: part.id,
                        name: part.name,
                        url: "assemview://viewer/mesh/\(file.lastPathComponent)",
                        fileName: file.lastPathComponent,
                        color: part.color,
                        edgesJSON: edgesJSON
                    )
                    produced.append(mesh)

                    await MainActor.run {
                        guard let self, self.loadToken == token else { return }
                        if let json = self.meshJSON(mesh) {
                            self.bridge.addModelPart(json)
                        }
                        self.loadProgress = Double(index + 1) / Double(parts.count)
                        self.loadStatus = L10n.format(
                            "Preparing part %d of %d…",
                            index + 1,
                            parts.count
                        )
                        self.status = self.loadStatus
                    }
                }

                let cancelled = Task.isCancelled
                if !cancelled {
                    try kernel.saveCache(hash: hash, treeJSON: treeJSON, meshes: produced)
                    kernel.evictCaches(keeping: hash)
                }
                await MainActor.run {
                    guard let self, self.loadToken == token else { return }
                    self.bridge.endModel()
                    self.isLoading = false
                    self.loadProgress = 0
                    self.loadStatus = ""
                    self.status = cancelled
                        ? L10n.text("Loading cancelled")
                        : L10n.text("Model loaded")
                }
            } catch {
                let cancelled = Task.isCancelled
                await MainActor.run {
                    guard let self, self.loadToken == token else { return }
                    self.bridge.endModel()
                    self.isLoading = false
                    self.loadProgress = 0
                    self.loadStatus = ""
                    self.status = cancelled
                        ? L10n.text("Loading cancelled")
                        : L10n.format("Unable to open file: %@", error.localizedDescription)
                }
            }
        }
    }

    private nonisolated static func decodeTree(_ json: String) -> AssemblyNode? {
        guard let data = json.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(AssemblyNode.self, from: data)
    }

    private nonisolated static func partNodes(in node: AssemblyNode) -> [AssemblyNode] {
        var result: [AssemblyNode] = []
        if node.isPart { result.append(node) }
        node.children?.forEach { result.append(contentsOf: partNodes(in: $0)) }
        return result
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
        let annotationID = message["id"] as? String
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
                        id: annotationID
                    )
                    if let annotationID {
                        self.bridge.showEdgeMeasurement(
                            id: annotationID,
                            nodeID: nodeID,
                            edgeIndex: Int(edgeIndex),
                            json: json
                        )
                    }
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
        let annotationID = message["id"] as? String
        let mode = (message["mode"] as? String).flatMap(MeasurementMode.init(rawValue:)) ?? .angle
        let reference = message["reference"] as? [Double]
        let kernel = self.kernel
        let first = MeasureEntity(nodeID: nodeA, kind: kindA, index: indexA)
        let second = MeasureEntity(nodeID: nodeB, kind: kindB, index: indexB)
        lastAngleRequest = AngleRequest(a: first, b: second, annotationID: annotationID, mode: mode)

        Task { [weak self] in
            do {
                let json = try await Task.detached(priority: .userInitiated) {
                    try kernel.measureEntities(a: first, b: second, reference: reference)
                }.value
                await MainActor.run {
                    self?.applyEntityMeasurement(
                        json: json,
                        annotationID: annotationID,
                        mode: mode,
                        directedSource: "view",
                        referenceDirection: reference
                    )
                }
            } catch {
                await MainActor.run {
                    self?.status = L10n.format("Measurement failed: %@", error.localizedDescription)
                }
            }
        }
    }

    private func handleAngleReferencePick(_ message: [String: Any]) {
        if message["cancelled"] as? Bool == true {
            isPickingAngleReference = false
            return
        }
        guard let nodeID = message["nodeId"] as? String,
              let kind = entityKind(message["kind"]),
              let index = (message["index"] as? NSNumber)?.int32Value,
              let request = lastAngleRequest else { return }
        isPickingAngleReference = false
        let kernel = self.kernel

        Task { [weak self] in
            do {
                let directionJSON = try await Task.detached(priority: .userInitiated) {
                    try kernel.entityDirection(nodeID: nodeID, kind: kind, index: index)
                }.value
                guard let data = directionJSON.data(using: .utf8),
                      let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let direction = object["direction"] as? [Double],
                      direction.count == 3 else {
                    await MainActor.run {
                        self?.status = L10n.text("Reference direction unavailable")
                    }
                    return
                }
                let json = try await Task.detached(priority: .userInitiated) {
                    try kernel.measureEntities(a: request.a, b: request.b, reference: direction)
                }.value
                await MainActor.run {
                    self?.applyEntityMeasurement(
                        json: json,
                        annotationID: request.annotationID,
                        mode: request.mode,
                        directedSource: "reference",
                        referenceDirection: direction
                    )
                    self?.status = L10n.text("Reference updated")
                }
            } catch {
                await MainActor.run {
                    self?.status = L10n.format("Measurement failed: %@", error.localizedDescription)
                }
            }
        }
    }

    private func applyEntityMeasurement(
        json: String,
        annotationID: String?,
        mode: MeasurementMode,
        directedSource: String?,
        referenceDirection: [Double]? = nil
    ) {
        guard let data = json.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let value = object["value"] as? Double else { return }
        let result = Measurement(
            value: value,
            unit: object["unit"] as? String ?? "mm",
            exact: object["exact"] as? Bool ?? true,
            angle: object["angle"] as? Double,
            angleExact: object["angleExact"] as? Bool,
            supplementAngle: object["supplement"] as? Double,
            directedAngle: object["directedAngle"] as? Double,
            directedSource: directedSource,
            referenceDirection: referenceDirection,
            mode: mode
        )
        measurement = result
        faceInfo = nil
        edgeInfo = nil
        remember(result, id: annotationID)
        bridge.showMeasurement(json, id: annotationID)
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
        let annotationID = message["id"] as? String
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
                        supplementAngle: object["supplement"] as? Double,
                        mode: mode
                    )
                    self.measurement = result
                    self.faceInfo = nil
                    self.edgeInfo = nil
                    self.remember(result, id: annotationID)
                    self.bridge.showMeasurement(json, id: annotationID)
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
        lastAngleRequest = nil
        isPickingAngleReference = false
        bridge.setAngleReferencePickMode(false)
        sectionPickMode = nil
        clearSectionProfile()
        isMeasuringSection = false
        explode = 0
        hidden.removeAll()
        isSectionEnabled = false
        sectionAxis = .x
        sectionOffset = 0.5
        sectionFlipped = false
        applySection()
    }

    private func copyToCache(_ url: URL) throws -> URL {
        let models = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Kernel/Models", isDirectory: true)
        try fileManager.createDirectory(at: models, withIntermediateDirectories: true)
        let destination = models.appendingPathComponent("\(UUID().uuidString)-\(url.lastPathComponent)")
        try fileManager.copyItem(at: url, to: destination)
        kernel.cleanupModels(keeping: destination)
        return destination
    }

    private func collectIDs(_ node: AssemblyNode) -> [String] {
        var ids = [node.id]
        node.children?.forEach { ids.append(contentsOf: collectIDs($0)) }
        return ids
    }
}
