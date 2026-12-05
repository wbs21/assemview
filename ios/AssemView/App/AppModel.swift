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

enum ReportHeaderTemplate: String, CaseIterable, Identifiable, Codable {
    case classic
    case centered
    case minimal

    var id: String { rawValue }

    var title: String {
        switch self {
        case .classic: L10n.text("Classic")
        case .centered: L10n.text("Centered")
        case .minimal: L10n.text("Minimal")
        }
    }
}

enum ReportHeaderFont: String, CaseIterable, Identifiable, Codable {
    case system
    case serif
    case rounded
    case monospaced
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: L10n.text("System")
        case .serif: L10n.text("Serif")
        case .rounded: L10n.text("Rounded")
        case .monospaced: L10n.text("Monospaced")
        case .custom: L10n.text("Custom Font")
        }
    }
}

enum HeaderBackgroundPattern: String, CaseIterable, Identifiable, Codable {
    case solid
    case dots
    case grid
    case diagonal

    var id: String { rawValue }

    var title: String {
        switch self {
        case .solid: L10n.text("Solid")
        case .dots: L10n.text("Dots")
        case .grid: L10n.text("Grid")
        case .diagonal: L10n.text("Diagonal")
        }
    }
}

enum ReportLogoPosition: String, CaseIterable, Identifiable, Codable {
    case automatic
    case left
    case right
    case center
    case hidden

    var id: String { rawValue }

    var title: String {
        switch self {
        case .automatic: L10n.text("Automatic")
        case .left: L10n.text("Left")
        case .right: L10n.text("Right")
        case .center: L10n.text("Center")
        case .hidden: L10n.text("Hidden")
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

struct MaterialEntry: Codable, Identifiable, Equatable {
    let id: String
    var name: String
    var density: Double
}

struct ReportTemplate: Codable, Identifiable, Equatable {
    let id: String
    var name: String
    var title: String
    var company: String
    var logoPNG: Data?
    var headerTemplate: ReportHeaderTemplate
    var includesModelInfo: Bool
    var includesBOM: Bool
    var includesSnapshot: Bool
    var hierarchicalBOM: Bool
    var defaultDensity: Double
    var sectionTolerance: Double
    var headerFont: ReportHeaderFont?
    var headerTitleSize: Double?
    var headerColor: String?
    var logoPosition: ReportLogoPosition?
    var customFontName: String?
    var customFontData: Data?
    var customFontFileName: String?
    var headerTitleColor: String?
    var headerBackground: String?
    var dualLogo: Bool?
    var secondaryLogoPNG: Data?
    var secondaryLogoPosition: ReportLogoPosition?
    var logoScale: Double?
    var secondaryLogoScale: Double?
    var headerPattern: HeaderBackgroundPattern?
    var updatedAt: Date?

    var effectiveHeaderFont: ReportHeaderFont { headerFont ?? .system }
    var effectiveHeaderTitleSize: Double { headerTitleSize ?? 22 }
}

struct ReportTemplateDocument: Codable, Equatable {
    var version: Int
    var exportedAt: Date
    var templates: [ReportTemplate]
}

enum TemplateImportStrategy: String, CaseIterable, Identifiable {
    case keepNewest
    case replaceAll
    case keepLocal

    var id: String { rawValue }

    var title: String {
        switch self {
        case .keepNewest: L10n.text("Keep Newest")
        case .replaceAll: L10n.text("Replace All")
        case .keepLocal: L10n.text("Keep Local")
        }
    }
}

struct TemplateImportResult: Equatable {
    let added: Int
    let updated: Int
    let kept: Int

    var conflicts: Int { updated + kept }
}

struct FeatureNominal: Codable, Equatable {
    var nominal: Double
    var upperTolerance: Double
    var lowerTolerance: Double
}

enum GDTFrameType: String, CaseIterable, Identifiable, Codable {
    case position
    case profile
    case flatness
    case straightness
    case circularity

    var id: String { rawValue }

    var title: String {
        switch self {
        case .position: L10n.text("Position")
        case .profile: L10n.text("Profile")
        case .flatness: L10n.text("Flatness")
        case .straightness: L10n.text("Straightness")
        case .circularity: L10n.text("Circularity")
        }
    }

    var symbol: String {
        switch self {
        case .position: "⌖"
        case .profile: "⌓"
        case .flatness: "⏥"
        case .straightness: "⏤"
        case .circularity: "○"
        }
    }
}

enum GDTMaterialModifier: String, CaseIterable, Identifiable, Codable {
    case rfs
    case mmc
    case lmc

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .rfs: ""
        case .mmc: "Ⓜ"
        case .lmc: "Ⓛ"
        }
    }

    var title: String {
        switch self {
        case .rfs: L10n.text("RFS")
        case .mmc: L10n.text("MMC")
        case .lmc: L10n.text("LMC")
        }
    }
}

struct GDTDatum: Codable, Identifiable, Equatable {
    var label: String
    var x: Double
    var y: Double
    var angle: Double
    var active: Bool? = nil

    var id: String { label }
    var isActive: Bool { active ?? (label != "C") }
}

struct FeatureGDT: Codable, Equatable {
    var type: GDTFrameType
    var tolerance: Double
    var modifier: GDTMaterialModifier
    var datumA: String
    var datumB: String
    var datumC: String
    var nominalX: Double
    var nominalY: Double
}

struct GDTPositionResult: Equatable {
    let actualX: Double
    let actualY: Double
    let deviation: Double
    let truePosition: Double
    let passed: Bool
}

struct GDTEvaluation: Equatable {
    let value: Double
    let passed: Bool
    let label: String
}

enum FeatureToleranceStatus: Equatable {
    case pass
    case geometricFail
    case nominalFail
    case gdtFail
    case unchecked

    var title: String {
        switch self {
        case .pass: L10n.text("PASS")
        case .geometricFail: L10n.text("GEOM FAIL")
        case .nominalFail: L10n.text("NOM FAIL")
        case .gdtFail: L10n.text("GDT FAIL")
        case .unchecked: "—"
        }
    }
}

struct BOMOverrideRow: Codable, Identifiable, Equatable {
    var nodeID: String
    var name: String
    var path: String
    var quantity: Int
    var materialID: String?
    var materialName: String?
    var density: Double?

    var id: String { nodeID }
}

struct BOMCSVColumnMapping: Equatable {
    var nodeID: Int?
    var name: Int?
    var path: Int?
    var quantity: Int?
    var material: Int?
    var materialID: Int?
    var density: Int?
}

struct BOMCSVDocument: Identifiable, Equatable {
    let id = UUID()
    let headers: [String]
    let rows: [[String]]
    let hasHeader: Bool
    let suggestedMapping: BOMCSVColumnMapping
    let formatVersion: Int?
    let modelHash: String?
    let metadataSignature: String?
}

struct BOMOverrideDocument: Codable, Equatable {
    var version: Int
    var modelHash: String?
    var document: String?
    var exportedAt: Date
    var rows: [BOMOverrideRow]
}

enum ReportTemplateImportError: LocalizedError {
    case invalidDocument

    var errorDescription: String? {
        L10n.text("The selected file is not a valid report template file.")
    }
}

enum CustomFontImportError: LocalizedError {
    case invalidFont
    case copyFailed

    var errorDescription: String? {
        switch self {
        case .invalidFont: L10n.text("The selected file is not a valid OpenType or TrueType font.")
        case .copyFailed: L10n.text("The font file could not be stored.")
        }
    }
}

enum BOMOverrideImportError: LocalizedError {
    case hashMismatch(String)
    case invalidDocument
    case unsupportedVersion(Int)
    case signatureMismatch

    var errorDescription: String? {
        switch self {
        case .hashMismatch(let hash):
            L10n.format("This BOM override file belongs to a different model (%@).", hash)
        case .invalidDocument:
            L10n.text("The selected file is not a valid BOM override file.")
        case .unsupportedVersion(let version):
            L10n.format("This BOM override file uses an unsupported format version (%d).", version)
        case .signatureMismatch:
            L10n.text("The BOM metadata signature is invalid. The file may have been modified.")
        }
    }
}

struct SectionFeature: Identifiable, Equatable {
    let id: Int
    let loopIndex: Int
    let kind: String
    let sizeText: String
    let measuredValue: Double?
    let center: [Double]?
    let deviation: Double?
    let nominal: FeatureNominal?
    let nominalDeviation: Double?
    let gdt: FeatureGDT?
    let gdtPosition: GDTPositionResult?
    let gdtEvaluation: GDTEvaluation?
    let gdtFrameText: String?
    let status: FeatureToleranceStatus

    var passed: Bool { status == .pass || status == .unchecked }

    var centerText: String {
        guard let center, center.count == 2 else { return "—" }
        return String(format: "%.2f, %.2f", normalizedZero(center[0]), normalizedZero(center[1]))
    }

    private func normalizedZero(_ value: Double) -> Double {
        abs(value) < 0.005 ? 0 : value
    }

    var deviationText: String {
        guard let deviation else { return "—" }
        return String(format: "%.3f", deviation)
    }

    var nominalText: String {
        guard let nominal else { return "—" }
        return String(format: "%.3f", nominal.nominal)
    }

    var toleranceText: String {
        guard let nominal else { return "—" }
        return String(format: "+%.3f/-%.3f", nominal.upperTolerance, nominal.lowerTolerance)
    }

    var nominalDeviationText: String {
        guard let nominalDeviation else { return "—" }
        return String(format: "%+.3f", nominalDeviation)
    }

    var truePositionText: String {
        guard let gdtPosition else { return "—" }
        return String(format: "⌀%.3f", gdtPosition.truePosition)
    }

    var gdtValueText: String {
        guard let gdtEvaluation else { return "—" }
        return gdtEvaluation.label + String(format: "%.3f", gdtEvaluation.value)
    }

    var statusText: String { status.title }
}

struct SectionAnalysis: Equatable {
    let tolerance: Double
    let features: [SectionFeature]
    let maxDeviation: Double?
    let maxNominalDeviation: Double?
    let checkedCount: Int
    let failedCount: Int
    let geometricFailedCount: Int
    let nominalCheckedCount: Int
    let nominalFailedCount: Int
    let gdtCheckedCount: Int
    let gdtFailedCount: Int

    var passed: Bool { failedCount == 0 }

    var worstStatus: FeatureToleranceStatus {
        if gdtFailedCount > 0 { return .gdtFail }
        if nominalFailedCount > 0 { return .nominalFail }
        if geometricFailedCount > 0 { return .geometricFail }
        if checkedCount > 0 || nominalCheckedCount > 0 || gdtCheckedCount > 0 { return .pass }
        return .unchecked
    }
}

struct PresetEntityRef: Codable, Equatable {
    let nodeID: String
    let kind: Int32
    let index: Int32
}

struct ReferencePreset: Codable, Identifiable, Equatable {
    let id: String
    var name: String
    let direction: [Double]
    var a: PresetEntityRef? = nil
    var b: PresetEntityRef? = nil
    var mode: String? = nil
    var updatedAt: Date? = nil

    var isFullMeasurement: Bool {
        a != nil && b != nil && mode != nil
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

struct SurfaceGDTResult: Equatable {
    let flatness: Double
    let profile: Double
    let rms: Double
    let vertexCount: Int
    let centroid: [Double]
    let normal: [Double]
    let axisB: [Double]
    let axisC: [Double]
    let tolerance: Double
    let faceType: String

    var passed: Bool { profile <= tolerance + 1e-9 }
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
    var selectedFaceNodeID: String?
    var selectedFaceIndex: Int32?
    var surfaceGDTResult: SurfaceGDTResult?
    var surfaceGDTTolerance: Double = 0.1
    var isSurfaceGDTOpen = false
    var sectionProfile: SectionProfile?
    var edgeInfo: EdgeInfo?
    var sectionSVGURL: URL?
    var sectionDXFURL: URL?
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
    var referencePresets: [ReferencePreset] = []
    var newReferencePresetName = ""
    var isReferencePresetPromptPresented = false
    var isReferencePresetManagerPresented = false
    var renamePresetID: String?
    var renamePresetName = ""
    var isRenamePresetPromptPresented = false
    var isICloudSyncEnabled = UserDefaults.standard.object(forKey: "icloudSyncEnabled") as? Bool ?? true
    @ObservationIgnored private var cloudObserver: NSObjectProtocol?
    @ObservationIgnored private var lastAngleRequest: AngleRequest?

    init() {
        if let data = UserDefaults.standard.data(forKey: "referencePresets"),
           let decoded = try? JSONDecoder().decode([ReferencePreset].self, from: data) {
            referencePresets = decoded
            sortReferencePresets()
        }
        cloudObserver = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: NSUbiquitousKeyValueStore.default,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.mergeCloudPresetsIntoLocal()
            }
        }
        NSUbiquitousKeyValueStore.default.synchronize()
        if isICloudSyncEnabled {
            mergeCloudPresetsIntoLocal()
        }
        if let data = UserDefaults.standard.data(forKey: "materialEntries"),
           let decoded = try? JSONDecoder().decode([MaterialEntry].self, from: data) {
            materialEntries = decoded
        } else {
            materialEntries = [
                MaterialEntry(id: UUID().uuidString, name: "Steel", density: 7.85),
                MaterialEntry(id: UUID().uuidString, name: "Aluminum", density: 2.70),
                MaterialEntry(id: UUID().uuidString, name: "Brass", density: 8.50),
                MaterialEntry(id: UUID().uuidString, name: "Copper", density: 8.96),
                MaterialEntry(id: UUID().uuidString, name: "ABS", density: 1.04)
            ]
        }
        if let data = UserDefaults.standard.data(forKey: "materialOverrides"),
           let decoded = try? JSONDecoder().decode([String: String].self, from: data) {
            materialOverrides = decoded
        }
        if let data = UserDefaults.standard.data(forKey: "bomQuantityOverrides"),
           let decoded = try? JSONDecoder().decode([String: Int].self, from: data) {
            bomQuantityOverrides = decoded
        }
        if let data = UserDefaults.standard.data(forKey: "reportTemplates"),
           let decoded = try? JSONDecoder().decode([ReportTemplate].self, from: data) {
            reportTemplates = decoded
        }
        if let data = UserDefaults.standard.data(forKey: "featureNominals"),
           let decoded = try? JSONDecoder().decode([String: FeatureNominal].self, from: data) {
            featureNominals = decoded
        }
        if let data = UserDefaults.standard.data(forKey: "gdtFrames"),
           let decoded = try? JSONDecoder().decode([String: FeatureGDT].self, from: data) {
            gdtFrames = decoded
        }
        if let data = UserDefaults.standard.data(forKey: "gdtDatums"),
           let decoded = try? JSONDecoder().decode([String: GDTDatum].self, from: data) {
            gdtDatums = decoded
        }
        if let legacyLogo = UserDefaults.standard.data(forKey: "reportLogoPNG") {
            if reportLogoFileName == nil {
                reportLogoFileName = saveLogoData(legacyLogo)
            }
            UserDefaults.standard.removeObject(forKey: "reportLogoPNG")
        }
        if let file = customHeaderFontFile {
            registerCustomFont(named: file)
        }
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
    var reportTitle: String = UserDefaults.standard.string(forKey: "reportTitle") ?? L10n.text("AssemView Inspection Report") {
        didSet { UserDefaults.standard.set(reportTitle, forKey: "reportTitle") }
    }
    var reportCompany: String = UserDefaults.standard.string(forKey: "reportCompany") ?? "" {
        didSet { UserDefaults.standard.set(reportCompany, forKey: "reportCompany") }
    }
    var modelDefaultDensity: Double = UserDefaults.standard.object(forKey: "modelDefaultDensity") as? Double ?? 0 {
        didSet { UserDefaults.standard.set(modelDefaultDensity, forKey: "modelDefaultDensity") }
    }
    var reportHeaderTemplate: ReportHeaderTemplate = ReportHeaderTemplate(
        rawValue: UserDefaults.standard.string(forKey: "reportHeaderTemplate") ?? ""
    ) ?? .classic {
        didSet { UserDefaults.standard.set(reportHeaderTemplate.rawValue, forKey: "reportHeaderTemplate") }
    }
    var reportLogoFileName: String? = UserDefaults.standard.string(forKey: "reportLogoFileName") {
        didSet { UserDefaults.standard.set(reportLogoFileName, forKey: "reportLogoFileName") }
    }
    var reportLogoPNG: Data? {
        guard let reportLogoFileName else { return nil }
        return try? Data(contentsOf: reportLogoURL(reportLogoFileName))
    }
    var reportLogoImage: UIImage? {
        guard let reportLogoPNG else { return nil }
        return UIImage(data: reportLogoPNG)
    }
    var reportHeaderColorHex: String = UserDefaults.standard.string(forKey: "reportHeaderColorHex") ?? "#FF8A3D" {
        didSet { UserDefaults.standard.set(reportHeaderColorHex, forKey: "reportHeaderColorHex") }
    }
    var reportHeaderTitleColorHex: String = UserDefaults.standard.string(forKey: "reportHeaderTitleColorHex") ?? "#191C21" {
        didSet { UserDefaults.standard.set(reportHeaderTitleColorHex, forKey: "reportHeaderTitleColorHex") }
    }
    var reportHeaderBackgroundHex: String = UserDefaults.standard.string(forKey: "reportHeaderBackgroundHex") ?? "#FFFFFF" {
        didSet { UserDefaults.standard.set(reportHeaderBackgroundHex, forKey: "reportHeaderBackgroundHex") }
    }
    var reportDualLogoEnabled: Bool = UserDefaults.standard.object(forKey: "reportDualLogoEnabled") as? Bool ?? false {
        didSet { UserDefaults.standard.set(reportDualLogoEnabled, forKey: "reportDualLogoEnabled") }
    }
    var reportSecondaryLogoPosition: ReportLogoPosition = ReportLogoPosition(
        rawValue: UserDefaults.standard.string(forKey: "reportSecondaryLogoPosition") ?? ""
    ) ?? .right {
        didSet { UserDefaults.standard.set(reportSecondaryLogoPosition.rawValue, forKey: "reportSecondaryLogoPosition") }
    }
    var reportLogoScale: Double = UserDefaults.standard.object(forKey: "reportLogoScale") as? Double ?? 1 {
        didSet { UserDefaults.standard.set(reportLogoScale, forKey: "reportLogoScale") }
    }
    var reportSecondaryLogoScale: Double = UserDefaults.standard.object(forKey: "reportSecondaryLogoScale") as? Double ?? 1 {
        didSet { UserDefaults.standard.set(reportSecondaryLogoScale, forKey: "reportSecondaryLogoScale") }
    }
    var reportHeaderPattern: HeaderBackgroundPattern = HeaderBackgroundPattern(
        rawValue: UserDefaults.standard.string(forKey: "reportHeaderPattern") ?? ""
    ) ?? .solid {
        didSet { UserDefaults.standard.set(reportHeaderPattern.rawValue, forKey: "reportHeaderPattern") }
    }
    var reportSecondaryLogoFileName: String? = UserDefaults.standard.string(forKey: "reportSecondaryLogoFileName") {
        didSet { UserDefaults.standard.set(reportSecondaryLogoFileName, forKey: "reportSecondaryLogoFileName") }
    }
    var reportSecondaryLogoPNG: Data? {
        guard let reportSecondaryLogoFileName else { return nil }
        return try? Data(contentsOf: reportLogoURL(reportSecondaryLogoFileName))
    }
    var reportSecondaryLogoImage: UIImage? {
        guard let reportSecondaryLogoPNG else { return nil }
        return UIImage(data: reportSecondaryLogoPNG)
    }
    var reportLogoPosition: ReportLogoPosition = ReportLogoPosition(
        rawValue: UserDefaults.standard.string(forKey: "reportLogoPosition") ?? ""
    ) ?? .automatic {
        didSet { UserDefaults.standard.set(reportLogoPosition.rawValue, forKey: "reportLogoPosition") }
    }
    var customHeaderFontName: String? = UserDefaults.standard.string(forKey: "customHeaderFontName") {
        didSet { UserDefaults.standard.set(customHeaderFontName, forKey: "customHeaderFontName") }
    }
    var customHeaderFontFile: String? = UserDefaults.standard.string(forKey: "customHeaderFontFile") {
        didSet { UserDefaults.standard.set(customHeaderFontFile, forKey: "customHeaderFontFile") }
    }
    var customHeaderFontDisplayName: String? = UserDefaults.standard.string(forKey: "customHeaderFontDisplayName") {
        didSet { UserDefaults.standard.set(customHeaderFontDisplayName, forKey: "customHeaderFontDisplayName") }
    }
    var materialEntries: [MaterialEntry] = []
    var materialOverrides: [String: String] = [:]
    var bomQuantityOverrides: [String: Int] = [:]
    var reportTemplates: [ReportTemplate] = []
    var sectionTolerance: Double = UserDefaults.standard.object(forKey: "sectionTolerance") as? Double ?? 0.5 {
        didSet { UserDefaults.standard.set(sectionTolerance, forKey: "sectionTolerance") }
    }
    var reportHeaderFont: ReportHeaderFont = ReportHeaderFont(
        rawValue: UserDefaults.standard.string(forKey: "reportHeaderFont") ?? ""
    ) ?? .system {
        didSet { UserDefaults.standard.set(reportHeaderFont.rawValue, forKey: "reportHeaderFont") }
    }
    var reportHeaderTitleSize: Double = UserDefaults.standard.object(forKey: "reportHeaderTitleSize") as? Double ?? 22 {
        didSet { UserDefaults.standard.set(reportHeaderTitleSize, forKey: "reportHeaderTitleSize") }
    }
    var featureNominals: [String: FeatureNominal] = [:]
    var gdtFrames: [String: FeatureGDT] = [:]
    var gdtDatums: [String: GDTDatum] = [:]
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
    var loadedMeshes: [String: KernelMesh] = [:]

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

    #if DEBUG
    func debugAngleReferencePick() {
        handleAngleReferencePick([
            "nodeId": "root/0/0",
            "kind": "face",
            "index": NSNumber(value: 0)
        ])
    }

    func debugSaveReferencePreset() {
        newReferencePresetName = "Face Normal"
        saveCurrentReferencePreset()
    }
    #endif

    func beginAngleReferencePick() {
        guard lastAngleRequest != nil else { return }
        isPickingAngleReference = true
        bridge.setAngleReferencePickMode(true)
        status = L10n.text("Pick a reference edge or face")
    }

    func beginSavingReferencePreset() {
        guard measurement?.referenceDirection != nil else { return }
        if lastAngleRequest != nil {
            newReferencePresetName = L10n.format("Angle %d", referencePresets.count + 1)
        } else {
            newReferencePresetName = L10n.format("Reference %d", referencePresets.count + 1)
        }
        isReferencePresetPromptPresented = true
    }

    func saveCurrentReferencePreset() {
        let name = newReferencePresetName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            status = L10n.text("Preset name required")
            return
        }
        guard let direction = measurement?.referenceDirection, direction.count == 3 else {
            status = L10n.text("Reference direction unavailable")
            return
        }

        let first = lastAngleRequest.map {
            PresetEntityRef(nodeID: $0.a.nodeID, kind: $0.a.kind, index: $0.a.index)
        }
        let second = lastAngleRequest.map {
            PresetEntityRef(nodeID: $0.b.nodeID, kind: $0.b.kind, index: $0.b.index)
        }
        let mode = lastAngleRequest?.mode.rawValue

        func makePreset(id: String, name: String, direction: [Double]) -> ReferencePreset {
            ReferencePreset(
                id: id,
                name: name,
                direction: direction,
                a: first,
                b: second,
                mode: mode,
                updatedAt: .now
            )
        }

        let updated: Bool
        if let index = referencePresets.firstIndex(where: {
            $0.name.caseInsensitiveCompare(name) == .orderedSame
        }) {
            referencePresets[index] = makePreset(
                id: referencePresets[index].id,
                name: name,
                direction: direction
            )
            updated = true
        } else if let index = referencePresets.firstIndex(where: {
            sameConfiguration($0, direction: direction, a: first, b: second, mode: mode)
        }) {
            referencePresets[index] = makePreset(
                id: referencePresets[index].id,
                name: name,
                direction: direction
            )
            updated = true
        } else {
            referencePresets.append(makePreset(id: UUID().uuidString, name: name, direction: direction))
            updated = false
        }

        sortReferencePresets()
        persistReferencePresets()
        newReferencePresetName = ""
        isReferencePresetPromptPresented = false
        status = L10n.text(updated ? "Preset updated" : "Preset saved")
    }

    private func sameDirection(_ a: [Double], _ b: [Double]) -> Bool {
        guard a.count == 3, b.count == 3 else { return false }
        return zip(a, b).allSatisfy { abs($0 - $1) < 1e-6 }
    }

    private func sameConfiguration(
        _ preset: ReferencePreset,
        direction: [Double],
        a: PresetEntityRef?,
        b: PresetEntityRef?,
        mode: String?
    ) -> Bool {
        preset.a == a &&
            preset.b == b &&
            preset.mode == mode &&
            sameDirection(preset.direction, direction)
    }

    private func sortReferencePresets() {
        referencePresets.sort {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }

    func applyReferencePreset(_ preset: ReferencePreset) {
        if let a = preset.a, let b = preset.b, preset.mode == MeasurementMode.angle.rawValue {
            applyFullAnglePreset(preset, a: a, b: b)
            return
        }
        guard let request = lastAngleRequest else {
            status = L10n.text("Open an angle measurement to apply this reference")
            return
        }
        let kernel = self.kernel
        Task { [weak self] in
            do {
                let json = try await Task.detached(priority: .userInitiated) {
                    try kernel.measureEntities(a: request.a, b: request.b, reference: preset.direction)
                }.value
                await MainActor.run {
                    self?.applyEntityMeasurement(
                        json: json,
                        annotationID: request.annotationID,
                        mode: request.mode,
                        directedSource: "reference",
                        referenceDirection: preset.direction
                    )
                    self?.status = L10n.text("Preset applied")
                }
            } catch {
                await MainActor.run {
                    self?.status = L10n.format("Measurement failed: %@", error.localizedDescription)
                }
            }
        }
    }

    private func applyFullAnglePreset(_ preset: ReferencePreset, a: PresetEntityRef, b: PresetEntityRef) {
        let kernel = self.kernel
        let first = MeasureEntity(nodeID: a.nodeID, kind: a.kind, index: a.index)
        let second = MeasureEntity(nodeID: b.nodeID, kind: b.kind, index: b.index)
        let existingAnnotation = lastAngleRequest?.annotationID
        let annotationID = existingAnnotation ?? "preset-\(UUID().uuidString)"

        Task { [weak self] in
            do {
                let json = try await Task.detached(priority: .userInitiated) {
                    try kernel.measureEntities(a: first, b: second, reference: preset.direction)
                }.value
                await MainActor.run {
                    guard let self else { return }
                    if existingAnnotation == nil {
                        self.bridge.createMeasurementAnnotation(
                            id: annotationID,
                            json: json,
                            mode: MeasurementMode.angle.rawValue
                        )
                    }
                    self.lastAngleRequest = AngleRequest(
                        a: first,
                        b: second,
                        annotationID: annotationID,
                        mode: .angle
                    )
                    self.applyEntityMeasurement(
                        json: json,
                        annotationID: annotationID,
                        mode: .angle,
                        directedSource: "reference",
                        referenceDirection: preset.direction
                    )
                    self.status = L10n.text("Preset applied")
                }
            } catch {
                await MainActor.run {
                    self?.status = L10n.format("Measurement failed: %@", error.localizedDescription)
                }
            }
        }
    }

    func deleteReferencePreset(_ preset: ReferencePreset) {
        referencePresets.removeAll { $0.id == preset.id }
        persistReferencePresets()
    }

    func beginRenamingReferencePreset(_ preset: ReferencePreset) {
        renamePresetID = preset.id
        renamePresetName = preset.name
        isRenamePresetPromptPresented = true
    }

    func renameReferencePreset() {
        guard let id = renamePresetID else { return }
        let name = renamePresetName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            status = L10n.text("Preset name required")
            return
        }
        guard let index = referencePresets.firstIndex(where: { $0.id == id }) else { return }
        if referencePresets.contains(where: {
            $0.id != id && $0.name.caseInsensitiveCompare(name) == .orderedSame
        }) {
            status = L10n.text("Preset name already exists")
            return
        }
        referencePresets[index].name = name
        referencePresets[index].updatedAt = .now
        sortReferencePresets()
        persistReferencePresets()
        renamePresetID = nil
        renamePresetName = ""
        isRenamePresetPromptPresented = false
        status = L10n.text("Preset renamed")
    }

    func exportReferencePresetsJSON() -> URL? {
        guard !referencePresets.isEmpty else { return nil }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(referencePresets) else { return nil }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("assemview-reference-presets.json")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    @discardableResult
    func importReferencePresets(from url: URL) -> Bool {
        let scoped = url.startAccessingSecurityScopedResource()
        defer {
            if scoped { url.stopAccessingSecurityScopedResource() }
        }
        guard let data = try? Data(contentsOf: url),
              let imported = try? JSONDecoder().decode([ReferencePreset].self, from: data) else {
            status = L10n.text("Import failed")
            return false
        }
        let valid = imported.filter {
            $0.direction.count == 3 && $0.direction.allSatisfy { $0.isFinite }
        }
        guard !valid.isEmpty else {
            status = L10n.text("Import failed")
            return false
        }
        var importedCount = 0
        for preset in valid {
            if let index = referencePresets.firstIndex(where: {
                $0.name.caseInsensitiveCompare(preset.name) == .orderedSame
            }) {
                referencePresets[index] = ReferencePreset(
                    id: referencePresets[index].id,
                    name: preset.name,
                    direction: preset.direction,
                    a: preset.a,
                    b: preset.b,
                    mode: preset.mode,
                    updatedAt: .now
                )
                importedCount += 1
            } else if referencePresets.contains(where: {
                sameConfiguration($0, direction: preset.direction, a: preset.a, b: preset.b, mode: preset.mode)
            }) {
                continue
            } else {
                referencePresets.append(
                    ReferencePreset(
                        id: UUID().uuidString,
                        name: preset.name,
                        direction: preset.direction,
                        a: preset.a,
                        b: preset.b,
                        mode: preset.mode,
                        updatedAt: .now
                    )
                )
                importedCount += 1
            }
        }
        sortReferencePresets()
        persistReferencePresets()
        status = L10n.format("Imported %d presets", importedCount)
        return true
    }

    private func persistReferencePresets() {
        guard let data = try? JSONEncoder().encode(referencePresets) else { return }
        UserDefaults.standard.set(data, forKey: "referencePresets")
        guard isICloudSyncEnabled else { return }
        let store = NSUbiquitousKeyValueStore.default
        store.set(data, forKey: "referencePresets")
        store.synchronize()
    }

    func setICloudSyncEnabled(_ enabled: Bool) {
        isICloudSyncEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "icloudSyncEnabled")
        if enabled {
            mergeCloudPresetsIntoLocal()
            persistReferencePresets()
        }
    }

    var isCloudSyncAvailable: Bool {
        FileManager.default.ubiquityIdentityToken != nil
    }

    private func mergeCloudPresetsIntoLocal() {
        guard isICloudSyncEnabled else { return }
        let store = NSUbiquitousKeyValueStore.default
        guard let data = store.data(forKey: "referencePresets"),
              let cloud = try? JSONDecoder().decode([ReferencePreset].self, from: data) else {
            // No cloud data yet: publish current local presets.
            if !referencePresets.isEmpty {
                persistReferencePresets()
            }
            return
        }
        let merged = mergePresets(local: referencePresets, cloud: cloud)
        if merged != referencePresets {
            referencePresets = merged
            sortReferencePresets()
            if let mergedData = try? JSONEncoder().encode(referencePresets) {
                UserDefaults.standard.set(mergedData, forKey: "referencePresets")
                store.set(mergedData, forKey: "referencePresets")
                store.synchronize()
            }
        }
    }

    private func mergePresets(local: [ReferencePreset], cloud: [ReferencePreset]) -> [ReferencePreset] {
        var result = local
        for remote in cloud {
            if let index = result.firstIndex(where: {
                $0.name.caseInsensitiveCompare(remote.name) == .orderedSame
            }) {
                let localDate = result[index].updatedAt ?? .distantPast
                let cloudDate = remote.updatedAt ?? .distantPast
                if cloudDate > localDate {
                    var updated = remote
                    updated.updatedAt = cloudDate
                    result[index] = updated
                }
                continue
            }
            if result.contains(where: {
                sameConfiguration($0, direction: remote.direction, a: remote.a, b: remote.b, mode: remote.mode)
            }) {
                continue
            }
            result.append(remote)
        }
        result.sort {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
        return result
    }

    #if DEBUG
    func debugMergePresetsJSON(_ json: String) {
        guard let data = json.data(using: .utf8),
              let remote = try? JSONDecoder().decode([ReferencePreset].self, from: data) else {
            return
        }
        referencePresets = mergePresets(local: referencePresets, cloud: remote)
        sortReferencePresets()
        persistReferencePresets()
    }
    #endif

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

    func exportHistoryCSV() -> URL? {
        guard !measurementHistory.isEmpty else { return nil }
        let formatter = ISO8601DateFormatter()
        var output = "Type,Value,Unit,Angle,Supplement,Directed,Exact,Timestamp\n"
        for record in measurementHistory {
            let fields = [
                record.title,
                String(format: "%.6f", record.value),
                record.unit,
                record.angle.map { String(format: "%.6f", $0) } ?? "",
                record.supplementAngle.map { String(format: "%.6f", $0) } ?? "",
                record.directedAngle.map { String(format: "%.6f", $0) } ?? "",
                record.exact ? "Exact" : "Approx",
                formatter.string(from: record.date)
            ]
            let line = fields.map { field in
                "\"\(field.replacingOccurrences(of: "\"", with: "\"\""))\""
            }.joined(separator: ",")
            output += line + "\n"
        }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("assemview-measurements.csv")
        do {
            try output.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    func exportHistoryPDF() async -> URL? {
        let snapshot: UIImage? = reportIncludesSnapshot
            ? await withCheckedContinuation { continuation in
                bridge.takeSnapshot { image in
                    continuation.resume(returning: image)
                }
            }
            : nil
        let analysis = sectionProfile.map { analyzeSection($0) }
        guard let data = MeasurementReport.makePDF(
            records: measurementHistory,
            documentName: lastFileName,
            modelInfo: reportIncludesModelInfo ? buildModelReportInfo() : nil,
            bom: reportIncludesBOM ? buildBOM() : [],
            snapshot: snapshot,
            title: reportTitle,
            company: reportCompany,
            logo: reportLogoImage,
            headerTemplate: reportHeaderTemplate,
            headerFont: reportHeaderFont,
            headerTitleSize: reportHeaderTitleSize,
            customFontName: reportHeaderFont == .custom ? customHeaderFontName : nil,
            headerColorHex: reportHeaderColorHex,
            headerTitleColorHex: reportHeaderTitleColorHex,
            headerBackgroundHex: reportHeaderBackgroundHex,
            logoPosition: reportLogoPosition,
            dualLogo: reportDualLogoEnabled,
            secondaryLogo: reportSecondaryLogoImage,
            secondaryLogoPosition: reportSecondaryLogoPosition,
            logoScale: reportLogoScale,
            secondaryLogoScale: reportSecondaryLogoScale,
            headerPattern: reportHeaderPattern,
            sectionFeatures: analysis?.features ?? [],
            sectionTolerance: sectionTolerance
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

        var modelBounds: String?
        var minX = Double.infinity, minY = Double.infinity, minZ = Double.infinity
        var maxX = -Double.infinity, maxY = -Double.infinity, maxZ = -Double.infinity
        func accumulate(_ node: AssemblyNode) {
            if let bounds = node.bounds, bounds.min.count == 3, bounds.max.count == 3 {
                minX = min(minX, bounds.min[0]); minY = min(minY, bounds.min[1]); minZ = min(minZ, bounds.min[2])
                maxX = max(maxX, bounds.max[0]); maxY = max(maxY, bounds.max[1]); maxZ = max(maxZ, bounds.max[2])
            }
            node.children?.forEach(accumulate)
        }
        roots.forEach(accumulate)
        if minX.isFinite, maxX.isFinite {
            modelBounds = String(
                format: "%.1f × %.1f × %.1f mm",
                maxX - minX,
                maxY - minY,
                maxZ - minZ
            )
        }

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
            appVersion: "\(version) (\(build))",
            modelBounds: modelBounds,
            fileHash: lastFileHash,
            defaultDensity: modelDefaultDensity > 0 ? modelDefaultDensity : nil
        )
    }

    private func effectiveMass(_ node: AssemblyNode) -> Double? {
        if let overrideID = materialOverrideID(for: node),
           let entry = materialEntries.first(where: { $0.id == overrideID }),
           entry.density > 0,
           let volume = node.volume {
            return volume / 1000.0 * entry.density
        }
        if let mass = node.mass { return mass }
        guard let volume = node.volume, modelDefaultDensity > 0 else { return nil }
        return volume / 1000.0 * modelDefaultDensity
    }

    func bomMass(for node: AssemblyNode) -> Double? {
        effectiveMass(node)
    }

    func bomMaterial(for node: AssemblyNode) -> String? {
        effectiveMaterial(node)
    }

    func bomVolumeCM3(for node: AssemblyNode) -> Double? {
        node.volume.map { $0 / 1000.0 }
    }

    private func overrideKey(nodeID: String) -> String {
        "\(lastFileHash ?? "demo"):\(nodeID)"
    }

    func bomQuantity(for node: AssemblyNode) -> Int {
        min(999, max(0, bomQuantityOverrides[overrideKey(nodeID: node.id)] ?? 1))
    }

    func setBOMQuantity(nodeID: String, quantity: Int) {
        let key = overrideKey(nodeID: nodeID)
        let clamped = min(999, max(0, quantity))
        if clamped == 1 {
            bomQuantityOverrides.removeValue(forKey: key)
        } else {
            bomQuantityOverrides[key] = clamped
        }
        if let data = try? JSONEncoder().encode(bomQuantityOverrides) {
            UserDefaults.standard.set(data, forKey: "bomQuantityOverrides")
        }
    }

    private func featureNominalKey(featureID: Int) -> String {
        "\(lastFileHash ?? "demo"):\(featureID)"
    }

    func featureNominal(featureID: Int) -> FeatureNominal? {
        featureNominals[featureNominalKey(featureID: featureID)]
    }

    func setFeatureNominal(featureID: Int, nominal: Double, upperTolerance: Double, lowerTolerance: Double) {
        featureNominals[featureNominalKey(featureID: featureID)] = FeatureNominal(
            nominal: max(0, nominal),
            upperTolerance: max(0, upperTolerance),
            lowerTolerance: max(0, lowerTolerance)
        )
        saveFeatureNominals()
    }

    func clearFeatureNominal(featureID: Int) {
        featureNominals.removeValue(forKey: featureNominalKey(featureID: featureID))
        saveFeatureNominals()
    }

    private func saveFeatureNominals() {
        if let data = try? JSONEncoder().encode(featureNominals) {
            UserDefaults.standard.set(data, forKey: "featureNominals")
        }
    }

    private func gdtKey(featureID: Int) -> String {
        "\(lastFileHash ?? "demo"):\(featureID)"
    }

    func gdtFrame(featureID: Int) -> FeatureGDT? {
        gdtFrames[gdtKey(featureID: featureID)]
    }

    func setGDTFrame(featureID: Int, frame: FeatureGDT) {
        gdtFrames[gdtKey(featureID: featureID)] = frame
        saveGDT()
    }

    func clearGDTFrame(featureID: Int) {
        gdtFrames.removeValue(forKey: gdtKey(featureID: featureID))
        saveGDT()
    }

    func gdtDatum(_ label: String) -> GDTDatum {
        gdtDatums[label] ?? GDTDatum(label: label, x: 0, y: 0, angle: 0)
    }

    func setGDTDatum(_ datum: GDTDatum) {
        gdtDatums[datum.label] = datum
        saveGDT()
    }

    func resetGDTDatums() {
        gdtDatums = [:]
        saveGDT()
    }

    private func saveGDT() {
        if let data = try? JSONEncoder().encode(gdtFrames) {
            UserDefaults.standard.set(data, forKey: "gdtFrames")
        }
        if let data = try? JSONEncoder().encode(gdtDatums) {
            UserDefaults.standard.set(data, forKey: "gdtDatums")
        }
    }

    func datumCoordinates(for center: [Double]) -> (x: Double, y: Double) {
        datumCoordinates(center)
    }

    private func datumCoordinates(_ center: [Double]) -> (x: Double, y: Double) {
        guard center.count >= 2 else { return (0, 0) }
        let a = gdtDatum("A")
        let b = gdtDatum("B")
        let radians = -(b.angle) * .pi / 180
        func transform(_ point: [Double]) -> (x: Double, y: Double) {
            let dx = point[0] - a.x
            let dy = point[1] - a.y
            return (
                dx * cos(radians) - dy * sin(radians),
                dx * sin(radians) + dy * cos(radians)
            )
        }
        var result = transform(center)
        let c = gdtDatum("C")
        if c.isActive {
            let secondary = transform([c.x, c.y])
            result.y -= secondary.y
        }
        return result
    }

    private func gdtFrameText(_ frame: FeatureGDT) -> String {
        var components: [String] = [frame.type.symbol]
        let tolerance: String
        if frame.type == .position {
            tolerance = String(format: "⌀%.3f%@", frame.tolerance, frame.modifier.symbol)
        } else {
            tolerance = String(format: "%.3f%@", frame.tolerance, frame.modifier.symbol)
        }
        components.append(tolerance)
        for datum in [frame.datumA, frame.datumB, frame.datumC] where !datum.isEmpty {
            components.append(datum)
        }
        return components.joined(separator: " | ")
    }


    func allPartNodes() -> [AssemblyNode] {
        var result: [AssemblyNode] = []
        func walk(_ node: AssemblyNode) {
            if node.isPart {
                result.append(node)
            } else {
                node.children?.forEach(walk)
            }
        }
        roots.forEach(walk)
        return result
    }

    func findNode(id: String) -> AssemblyNode? {
        func find(_ node: AssemblyNode) -> AssemblyNode? {
            if node.id == id { return node }
            for child in node.children ?? [] {
                if let found = find(child) { return found }
            }
            return nil
        }
        for root in roots {
            if let found = find(root) { return found }
        }
        return nil
    }

    func materialOverrideID(for node: AssemblyNode) -> String? {
        materialOverrides[overrideKey(nodeID: node.id)]
    }

    func setMaterialOverride(nodeID: String, materialID: String?) {
        let key = overrideKey(nodeID: nodeID)
        if let materialID {
            materialOverrides[key] = materialID
        } else {
            materialOverrides.removeValue(forKey: key)
        }
        if let data = try? JSONEncoder().encode(materialOverrides) {
            UserDefaults.standard.set(data, forKey: "materialOverrides")
        }
    }

    func saveMaterialEntries() {
        if let data = try? JSONEncoder().encode(materialEntries) {
            UserDefaults.standard.set(data, forKey: "materialEntries")
        }
    }

    func bomPath(for target: AssemblyNode) -> String {
        func find(_ node: AssemblyNode, path: [String]) -> [String]? {
            let nextPath = path + [node.name]
            if node.id == target.id { return nextPath }
            for child in node.children ?? [] {
                if let found = find(child, path: nextPath) { return found }
            }
            return nil
        }
        for root in roots {
            if let found = find(root, path: []) { return found.joined(separator: " / ") }
        }
        return target.name
    }

    func exportBOMOverrides() -> URL? {
        let rows = allPartNodes().map { node -> BOMOverrideRow in
            let overrideID = materialOverrideID(for: node)
            let density = overrideID.flatMap { id in
                materialEntries.first(where: { $0.id == id })?.density
            } ?? node.density
            let materialName: String?
            if overrideID != nil {
                materialName = effectiveMaterial(node)
            } else if let native = node.material, !native.isEmpty {
                materialName = native
            } else {
                materialName = nil
            }
            return BOMOverrideRow(
                nodeID: node.id,
                name: node.name,
                path: bomPath(for: node),
                quantity: bomQuantity(for: node),
                materialID: overrideID,
                materialName: materialName,
                density: density
            )
        }
        let document = BOMOverrideDocument(
            version: 1,
            modelHash: lastFileHash,
            document: lastFileName,
            exportedAt: .now,
            rows: rows
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(document) else { return nil }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("assemview-bom-overrides.json")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    @discardableResult
    func importBOMOverrides(from url: URL) throws -> (quantities: Int, materials: Int, created: Int) {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let data = try? Data(contentsOf: url),
              let document = try? decoder.decode(BOMOverrideDocument.self, from: data) else {
            throw BOMOverrideImportError.invalidDocument
        }
        if let fileHash = document.modelHash,
           let localHash = lastFileHash,
           !fileHash.isEmpty,
           fileHash != localHash {
            throw BOMOverrideImportError.hashMismatch(String(fileHash.prefix(12)) + "…")
        }

        var quantityUpdates = 0
        var materialUpdates = 0
        var createdMaterials = 0

        for row in document.rows {
            let result = applyBOMOverride(
                nodeID: row.nodeID,
                quantity: row.quantity,
                materialID: row.materialID,
                materialName: row.materialName,
                density: row.density
            )
            if result.quantityUpdated { quantityUpdates += 1 }
            if result.materialUpdated { materialUpdates += 1 }
            if result.created { createdMaterials += 1 }
        }

        saveBOMOverrides()
        return (quantityUpdates, materialUpdates, createdMaterials)
    }

    private func applyBOMOverride(
        nodeID: String,
        quantity: Int,
        materialID: String?,
        materialName: String?,
        density: Double?
    ) -> (quantityUpdated: Bool, materialUpdated: Bool, created: Bool) {
        guard let node = findNode(id: nodeID) else {
            return (false, false, false)
        }
        let key = overrideKey(nodeID: node.id)
        var quantityUpdated = false
        if quantity != 1 {
            bomQuantityOverrides[key] = min(999, max(0, quantity))
            quantityUpdated = true
        } else {
            bomQuantityOverrides.removeValue(forKey: key)
        }

        guard let name = materialName?.trimmingCharacters(in: .whitespacesAndNewlines),
              !name.isEmpty,
              name != "—",
              name != L10n.text("Manual"),
              name != L10n.text("Mixed") else {
            return (quantityUpdated, false, false)
        }

        if materialID == nil,
           let native = node.material,
           !native.isEmpty,
           native == name {
            return (quantityUpdated, false, false)
        }

        if let materialID,
           materialEntries.contains(where: { $0.id == materialID }) {
            materialOverrides[key] = materialID
            return (quantityUpdated, true, false)
        }
        if let entry = materialEntries.first(where: { $0.name == name }) {
            materialOverrides[key] = entry.id
            return (quantityUpdated, true, false)
        }
        let entry = MaterialEntry(
            id: UUID().uuidString,
            name: name,
            density: max(density ?? 1.0, 0.0)
        )
        materialEntries.append(entry)
        materialOverrides[key] = entry.id
        return (quantityUpdated, true, true)
    }

    private func bomMetadataSignature(version: Int, hash: String) -> String {
        let payload = "\(version)|\(hash)|AssemViewBOM"
        return SHA256.hash(data: Data(payload.utf8))
            .map { String(format: "%02x", $0) }
            .joined()
    }

    func exportBOMOverridesCSV() -> URL? {
        let signature = bomMetadataSignature(
            version: 2,
            hash: lastFileHash ?? ""
        )
        var csv = "FormatVersion,ModelHash,MetadataSignature,NodeID,Name,Path,Quantity,Material,MaterialID,Density,VolumeCM3,MassG\n"
        for node in allPartNodes() {
            let overrideID = materialOverrideID(for: node)
            let material: String
            let materialID: String
            let density: String
            if let overrideID,
               let entry = materialEntries.first(where: { $0.id == overrideID }) {
                material = entry.name
                materialID = overrideID
                density = String(format: "%.4f", entry.density)
            } else if let native = node.material, !native.isEmpty {
                material = native
                materialID = ""
                density = node.density.map { String(format: "%.4f", $0) } ?? ""
            } else {
                material = ""
                materialID = ""
                density = ""
            }
            let aggregate = bomAggregate(for: node)
            let volume = aggregate.volumeCM3.map { String(format: "%.4f", $0) } ?? ""
            let mass = aggregate.massGrams.map { String(format: "%.4f", $0) } ?? ""
            csv += [
                "2",
                lastFileHash ?? "",
                signature,
                node.id,
                node.name,
                bomPath(for: node),
                "\(bomQuantity(for: node))",
                material,
                materialID,
                density,
                volume,
                mass
            ].map(csvField).joined(separator: ",") + "\n"
        }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("assemview-bom-overrides.csv")
        do {
            try csv.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    func bomCSVDocument(from text: String) -> BOMCSVDocument? {
        let delimiter: Character
        if text.first(where: { $0 == "\n" || $0 == "\r" }) != nil, text.contains("\t") {
            delimiter = "\t"
        } else if text.contains(";") && !text.contains(",") {
            delimiter = ";"
        } else {
            delimiter = ","
        }
        let parsed = parseDelimited(text, delimiter: delimiter)
        guard !parsed.isEmpty else { return nil }
        let firstRow = parsed[0].map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        let headerText = firstRow.joined(separator: "|").lowercased()
        let hasHeader = headerText.contains("quantity") || headerText.contains("qty")
            || headerText.contains("nodeid") || headerText.contains("material")
            || headerText.contains("part") || headerText.contains("name")
            || headerText.contains("path") || headerText.contains("density")
        let headers = hasHeader ? firstRow : ["Name", "Quantity", "Material"]
        let rows = hasHeader ? Array(parsed.dropFirst()) : parsed
        guard !rows.isEmpty else { return nil }

        func column(_ names: [String]) -> Int? {
            let normalized = headers.map { $0.lowercased() }
            for name in names {
                if let index = normalized.firstIndex(of: name) { return index }
            }
            return nil
        }
        var mapping = BOMCSVColumnMapping(
            nodeID: column(["nodeid", "node id", "id"]),
            name: column(["name", "part"]),
            path: column(["path"]),
            quantity: column(["quantity", "qty", "count"]),
            material: column(["material"]),
            materialID: column(["materialid", "material id"]),
            density: column(["density"])
        )
        if !hasHeader {
            mapping = BOMCSVColumnMapping(
                nodeID: nil,
                name: 0,
                path: nil,
                quantity: 1,
                material: parsed[0].count > 2 ? 2 : nil,
                materialID: nil,
                density: nil
            )
        }
        let formatColumn = column(["formatversion", "format version", "version"])
        let hashColumn = column(["modelhash", "model hash"])
        let signatureColumn = column(["metadatasignature", "metadata signature", "signature"])
        let firstDataRow = rows.first ?? []
        func metadata(_ index: Int?) -> String? {
            guard let index, index < firstDataRow.count else { return nil }
            let value = firstDataRow[index].trimmingCharacters(in: .whitespacesAndNewlines)
            return value.isEmpty ? nil : value
        }
        return BOMCSVDocument(
            headers: headers,
            rows: rows,
            hasHeader: hasHeader,
            suggestedMapping: mapping,
            formatVersion: metadata(formatColumn).flatMap(Int.init),
            modelHash: metadata(hashColumn),
            metadataSignature: metadata(signatureColumn)
        )
    }

    func bomCSVDocument(from url: URL) throws -> BOMCSVDocument {
        guard let text = try? String(contentsOf: url, encoding: .utf8),
              let document = bomCSVDocument(from: text) else {
            throw BOMOverrideImportError.invalidDocument
        }
        return document
    }

    @discardableResult
    func importBOMOverridesCSV(
        document: BOMCSVDocument,
        mapping: BOMCSVColumnMapping
    ) throws -> (quantities: Int, materials: Int, created: Int) {
        if let version = document.formatVersion, version > 2 {
            throw BOMOverrideImportError.unsupportedVersion(version)
        }
        if let fileHash = document.modelHash,
           let localHash = lastFileHash,
           fileHash != localHash {
            throw BOMOverrideImportError.hashMismatch(String(fileHash.prefix(12)) + "…")
        }
        if let version = document.formatVersion, version >= 2 {
            guard let hash = document.modelHash,
                  let signature = document.metadataSignature else {
                throw BOMOverrideImportError.invalidDocument
            }
            let expected = bomMetadataSignature(version: version, hash: hash)
            guard expected.caseInsensitiveCompare(signature) == .orderedSame else {
                throw BOMOverrideImportError.signatureMismatch
            }
        }
        var quantityUpdates = 0
        var materialUpdates = 0
        var createdMaterials = 0
        let parts = allPartNodes()

        for row in document.rows where !row.isEmpty {
            func value(_ index: Int?) -> String {
                guard let index, index < row.count else { return "" }
                return row[index].trimmingCharacters(in: .whitespacesAndNewlines)
            }
            var nodeID = value(mapping.nodeID)
            if nodeID.isEmpty {
                let name = value(mapping.name)
                let path = value(mapping.path)
                let match = parts.first { $0.name == name && bomPath(for: $0) == path }
                    ?? parts.first { $0.name == name }
                nodeID = match?.id ?? ""
            }
            guard !nodeID.isEmpty else { continue }
            let quantityText = value(mapping.quantity)
            let quantity: Int
            if quantityText.isEmpty {
                quantity = 1
            } else if let integer = Int(quantityText) {
                quantity = integer
            } else if let number = Double(quantityText) {
                quantity = Int(number.rounded())
            } else {
                continue
            }
            let materialID = value(mapping.materialID)
            let density = Double(value(mapping.density))
            let result = applyBOMOverride(
                nodeID: nodeID,
                quantity: quantity,
                materialID: materialID.isEmpty ? nil : materialID,
                materialName: value(mapping.material).isEmpty ? nil : value(mapping.material),
                density: density
            )
            if result.quantityUpdated { quantityUpdates += 1 }
            if result.materialUpdated { materialUpdates += 1 }
            if result.created { createdMaterials += 1 }
        }
        saveBOMOverrides()
        return (quantityUpdates, materialUpdates, createdMaterials)
    }

    @discardableResult
    func importBOMOverridesCSV(from url: URL) throws -> (quantities: Int, materials: Int, created: Int) {
        let document = try bomCSVDocument(from: url)
        return try importBOMOverridesCSV(document: document, mapping: document.suggestedMapping)
    }

    @discardableResult
    func importBOMOverridesPasted(text: String) throws -> (quantities: Int, materials: Int, created: Int) {
        guard let document = bomCSVDocument(from: text) else {
            throw BOMOverrideImportError.invalidDocument
        }
        return try importBOMOverridesCSV(document: document, mapping: document.suggestedMapping)
    }

    private func parseDelimited(_ text: String, delimiter: Character) -> [[String]] {
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var inQuotes = false
        var index = text.startIndex
        while index < text.endIndex {
            let character = text[index]
            if inQuotes {
                if character == "\"" {
                    let next = text.index(after: index)
                    if next < text.endIndex, text[next] == "\"" {
                        field.append("\"")
                        index = next
                    } else {
                        inQuotes = false
                    }
                } else {
                    field.append(character)
                }
            } else {
                if character == "\"" {
                    inQuotes = true
                } else if character == delimiter {
                    row.append(field)
                    field = ""
                } else if character == "\n" {
                    row.append(field)
                    rows.append(row)
                    row = []
                    field = ""
                } else if character != "\r" {
                    field.append(character)
                }
            }
            index = text.index(after: index)
        }
        if !field.isEmpty || !row.isEmpty {
            row.append(field)
            rows.append(row)
        }
        return rows
    }

    private func saveBOMOverrides() {
        if let data = try? JSONEncoder().encode(bomQuantityOverrides) {
            UserDefaults.standard.set(data, forKey: "bomQuantityOverrides")
        }
        if let data = try? JSONEncoder().encode(materialOverrides) {
            UserDefaults.standard.set(data, forKey: "materialOverrides")
        }
        saveMaterialEntries()
    }

    func clearAllBOMQuantities() {
        let prefix = "\(lastFileHash ?? "demo"):"
        bomQuantityOverrides = bomQuantityOverrides.filter { !$0.key.hasPrefix(prefix) }
        saveBOMOverrides()
    }

    func clearAllMaterialOverrides() {
        let prefix = "\(lastFileHash ?? "demo"):"
        materialOverrides = materialOverrides.filter { !$0.key.hasPrefix(prefix) }
        saveBOMOverrides()
    }

    private func customFontTemplateData() -> Data? {
        guard let file = customHeaderFontFile,
              let full = try? Data(contentsOf: fontDirectoryURL.appendingPathComponent(file)) else {
            return nil
        }
        var characters = Set((reportTitle + reportCompany + (lastFileName ?? "")).unicodeScalars)
        for value in 32...126 {
            if let scalar = Unicode.Scalar(value) {
                characters.insert(scalar)
            }
        }
        if let subset = FontSubsetter.subset(data: full, characters: characters),
           let provider = CGDataProvider(data: subset as CFData),
           CGFont(provider) != nil {
            return subset
        }
        return full
    }

    private var customFontTemplateFileName: String? {
        guard let file = customHeaderFontFile else { return nil }
        let ext = (file as NSString).pathExtension
        let base = customHeaderFontDisplayName ?? "CustomFont"
        return ext.isEmpty ? base : base + "." + ext
    }

    func saveReportTemplates() {
        if let data = try? JSONEncoder().encode(reportTemplates) {
            UserDefaults.standard.set(data, forKey: "reportTemplates")
        }
    }

    func saveCurrentReportTemplate(named name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmed.isEmpty ? L10n.format("Template %d", reportTemplates.count + 1) : trimmed
        let template = ReportTemplate(
            id: UUID().uuidString,
            name: finalName,
            title: reportTitle,
            company: reportCompany,
            logoPNG: reportLogoPNG,
            headerTemplate: reportHeaderTemplate,
            includesModelInfo: reportIncludesModelInfo,
            includesBOM: reportIncludesBOM,
            includesSnapshot: reportIncludesSnapshot,
            hierarchicalBOM: bomHierarchical,
            defaultDensity: modelDefaultDensity,
            sectionTolerance: sectionTolerance,
            headerFont: reportHeaderFont,
            headerTitleSize: reportHeaderTitleSize,
            headerColor: reportHeaderColorHex,
            logoPosition: reportLogoPosition,
            customFontName: reportHeaderFont == .custom ? customHeaderFontName : nil,
            customFontData: reportHeaderFont == .custom ? customFontTemplateData() : nil,
            customFontFileName: reportHeaderFont == .custom ? customFontTemplateFileName : nil,
            headerTitleColor: reportHeaderTitleColorHex,
            headerBackground: reportHeaderBackgroundHex,
            dualLogo: reportDualLogoEnabled,
            secondaryLogoPNG: reportSecondaryLogoPNG,
            secondaryLogoPosition: reportSecondaryLogoPosition,
            logoScale: reportLogoScale,
            secondaryLogoScale: reportSecondaryLogoScale,
            headerPattern: reportHeaderPattern,
            updatedAt: .now
        )
        reportTemplates.removeAll { $0.name.caseInsensitiveCompare(finalName) == .orderedSame }
        reportTemplates.append(template)
        reportTemplates.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        saveReportTemplates()
    }

    func renameReportTemplate(id: String, name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              reportTemplates.contains(where: { $0.id == id }) else { return }
        reportTemplates.removeAll {
            $0.id != id && $0.name.caseInsensitiveCompare(trimmed) == .orderedSame
        }
        guard let targetIndex = reportTemplates.firstIndex(where: { $0.id == id }) else { return }
        reportTemplates[targetIndex].name = trimmed
        reportTemplates[targetIndex].updatedAt = .now
        reportTemplates.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        saveReportTemplates()
    }

    func applyReportTemplate(_ template: ReportTemplate) {
        reportTitle = template.title
        reportCompany = template.company
        setReportLogoPNG(template.logoPNG)
        reportHeaderTemplate = template.headerTemplate
        reportIncludesModelInfo = template.includesModelInfo
        reportIncludesBOM = template.includesBOM
        reportIncludesSnapshot = template.includesSnapshot
        bomHierarchical = template.hierarchicalBOM
        modelDefaultDensity = template.defaultDensity
        sectionTolerance = template.sectionTolerance
        let font = template.effectiveHeaderFont
        if font == .custom {
            var installedName: String?
            if let name = template.customFontName, UIFont(name: name, size: 12) != nil {
                installedName = name
                customHeaderFontName = name
            } else if let data = template.customFontData {
                installedName = installCustomFont(
                    data: data,
                    originalName: template.customFontFileName ?? "template-font.ttf",
                    displayName: template.customFontFileName
                )
            }
            if installedName != nil {
                reportHeaderFont = .custom
            } else {
                reportHeaderFont = .system
            }
        } else {
            reportHeaderFont = font
        }
        reportHeaderTitleSize = template.effectiveHeaderTitleSize
        reportHeaderColorHex = template.headerColor ?? "#FF8A3D"
        reportHeaderTitleColorHex = template.headerTitleColor ?? "#191C21"
        reportHeaderBackgroundHex = template.headerBackground ?? "#FFFFFF"
        reportLogoPosition = template.logoPosition ?? .automatic
        reportDualLogoEnabled = template.dualLogo ?? false
        reportSecondaryLogoPosition = template.secondaryLogoPosition ?? .right
        reportLogoScale = template.logoScale ?? 1
        reportSecondaryLogoScale = template.secondaryLogoScale ?? 1
        reportHeaderPattern = template.headerPattern ?? .solid
        setSecondaryLogoPNG(template.secondaryLogoPNG)
    }

    func deleteReportTemplate(id: String) {
        reportTemplates.removeAll { $0.id == id }
        saveReportTemplates()
    }

    func exportReportTemplates() -> URL? {
        let document = ReportTemplateDocument(
            version: 1,
            exportedAt: .now,
            templates: reportTemplates
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(document) else { return nil }
        var payload = Data("AVT2".utf8)
        if let compressed = try? (data as NSData).compressed(using: .zlib) as Data {
            payload.append(compressed)
        } else {
            payload = Data("AVJ2".utf8) + data
        }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("assemview-report-templates.avtemplates")
        do {
            try payload.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    @discardableResult
    func importReportTemplates(
        from url: URL,
        strategy: TemplateImportStrategy = .keepNewest
    ) throws -> TemplateImportResult {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let raw = try? Data(contentsOf: url) else {
            throw ReportTemplateImportError.invalidDocument
        }
        let data: Data
        if raw.count > 4, raw.prefix(4) == Data("AVT2".utf8) {
            guard let decompressed = try? (raw.dropFirst(4) as NSData).decompressed(using: .zlib) as Data else {
                throw ReportTemplateImportError.invalidDocument
            }
            data = decompressed
        } else if raw.count > 4, raw.prefix(4) == Data("AVJ2".utf8) {
            data = Data(raw.dropFirst(4))
        } else {
            data = raw
        }
        guard let document = try? decoder.decode(ReportTemplateDocument.self, from: data) else {
            throw ReportTemplateImportError.invalidDocument
        }
        var added = 0
        var updated = 0
        var kept = 0
        for template in document.templates {
            let localIndex = reportTemplates.firstIndex {
                $0.id == template.id || $0.name.caseInsensitiveCompare(template.name) == .orderedSame
            }
            if let localIndex {
                let local = reportTemplates[localIndex]
                let shouldReplace: Bool
                switch strategy {
                case .replaceAll:
                    shouldReplace = true
                case .keepLocal:
                    shouldReplace = false
                case .keepNewest:
                    shouldReplace = (template.updatedAt ?? .distantPast) >= (local.updatedAt ?? .distantPast)
                }
                if shouldReplace {
                    reportTemplates.remove(at: localIndex)
                    reportTemplates.append(template)
                    updated += 1
                } else {
                    kept += 1
                }
            } else {
                reportTemplates.append(template)
                added += 1
            }
        }
        reportTemplates.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        saveReportTemplates()
        return TemplateImportResult(added: added, updated: updated, kept: kept)
    }

    func resetReportSettings() {
        reportIncludesModelInfo = true
        reportIncludesBOM = true
        reportIncludesSnapshot = true
        bomHierarchical = false
        reportTitle = L10n.text("AssemView Inspection Report")
        reportCompany = ""
        reportHeaderTemplate = .classic
        setReportLogo(nil)
        modelDefaultDensity = 0
        sectionTolerance = 0.5
        reportHeaderFont = .system
        reportHeaderTitleSize = 22
        reportHeaderColorHex = "#FF8A3D"
        reportHeaderTitleColorHex = "#191C21"
        reportHeaderBackgroundHex = "#FFFFFF"
        reportLogoPosition = .automatic
        reportDualLogoEnabled = false
        reportSecondaryLogoPosition = .right
        reportLogoScale = 1
        reportSecondaryLogoScale = 1
        reportHeaderPattern = .solid
        setSecondaryLogo(nil)
    }

    func makeReportPreviewPDF() -> Data? {
        makeReportPreviewPDF(snapshot: nil)
    }

    func makeReportPreviewPDFAsync() async -> Data? {
        let snapshot: UIImage? = reportIncludesSnapshot
            ? await withCheckedContinuation { continuation in
                bridge.takeSnapshot { image in
                    continuation.resume(returning: image)
                }
            }
            : nil
        return makeReportPreviewPDF(snapshot: snapshot)
    }

    private func makeReportPreviewPDF(snapshot: UIImage?) -> Data? {
        let analysis = sectionProfile.map { analyzeSection($0) }
        return MeasurementReport.makePDF(
            records: measurementHistory,
            documentName: lastFileName,
            modelInfo: reportIncludesModelInfo ? buildModelReportInfo() : nil,
            bom: reportIncludesBOM ? buildBOM() : [],
            snapshot: snapshot,
            title: reportTitle,
            company: reportCompany,
            logo: reportLogoImage,
            headerTemplate: reportHeaderTemplate,
            headerFont: reportHeaderFont,
            headerTitleSize: reportHeaderTitleSize,
            customFontName: reportHeaderFont == .custom ? customHeaderFontName : nil,
            headerColorHex: reportHeaderColorHex,
            headerTitleColorHex: reportHeaderTitleColorHex,
            headerBackgroundHex: reportHeaderBackgroundHex,
            logoPosition: reportLogoPosition,
            dualLogo: reportDualLogoEnabled,
            secondaryLogo: reportSecondaryLogoImage,
            secondaryLogoPosition: reportSecondaryLogoPosition,
            logoScale: reportLogoScale,
            secondaryLogoScale: reportSecondaryLogoScale,
            headerPattern: reportHeaderPattern,
            sectionFeatures: analysis?.features ?? [],
            sectionTolerance: sectionTolerance
        )
    }

    func analyzeSection(_ profile: SectionProfile) -> SectionAnalysis {
        var features: [SectionFeature] = []
        for (loopIndex, loop) in profile.primitives.enumerated() {
            let samples = loopIndex < profile.profiles.count ? profile.profiles[loopIndex] : []
            for (primitiveIndex, primitive) in loop.enumerated() {
                let info = sectionFeatureInfo(primitive)
                let featureID = loopIndex * 10_000 + primitiveIndex
                let nominal = featureNominal(featureID: featureID)
                let deviation = info.points.isEmpty ? nil : maxDeviation(info.points, to: samples)
                let nominalDeviation: Double?
                if let nominal, let measured = info.measured {
                    nominalDeviation = measured - nominal.nominal
                } else {
                    nominalDeviation = nil
                }
                let nominalFailed: Bool?
                if let nominal, let nominalDeviation {
                    nominalFailed = nominalDeviation > nominal.upperTolerance + 1e-9
                        || nominalDeviation < -nominal.lowerTolerance - 1e-9
                } else {
                    nominalFailed = nil
                }
                let geometricFailed = deviation.map { $0 > sectionTolerance } ?? false
                let gdt = gdtFrame(featureID: featureID)
                let gdtPosition: GDTPositionResult?
                if let gdt, gdt.type == .position, let center = info.center, center.count >= 2 {
                    let actual = datumCoordinates(center)
                    let dx = actual.x - gdt.nominalX
                    let dy = actual.y - gdt.nominalY
                    let radial = hypot(dx, dy)
                    let truePosition = radial * 2
                    gdtPosition = GDTPositionResult(
                        actualX: actual.x,
                        actualY: actual.y,
                        deviation: radial,
                        truePosition: truePosition,
                        passed: truePosition <= gdt.tolerance + 1e-9
                    )
                } else {
                    gdtPosition = nil
                }
                let evaluation = gdt.flatMap {
                    gdtEvaluation(
                        primitive: primitive,
                        samples: samples,
                        deviation: deviation,
                        position: gdtPosition,
                        frame: $0
                    )
                }
                let status: FeatureToleranceStatus
                if let evaluation {
                    status = evaluation.passed ? .pass : .gdtFail
                } else if let nominalFailed {
                    status = nominalFailed ? .nominalFail : .pass
                } else if deviation != nil {
                    status = geometricFailed ? .geometricFail : .pass
                } else {
                    status = .unchecked
                }
                features.append(
                    SectionFeature(
                        id: featureID,
                        loopIndex: loopIndex,
                        kind: info.kind,
                        sizeText: info.size,
                        measuredValue: info.measured,
                        center: info.center,
                        deviation: deviation,
                        nominal: nominal,
                        nominalDeviation: nominalDeviation,
                        gdt: gdt,
                        gdtPosition: gdtPosition,
                        gdtEvaluation: evaluation,
                        gdtFrameText: gdt.map { gdtFrameText($0) },
                        status: status
                    )
                )
            }
        }
        let nominalChecked = features.filter { $0.nominalDeviation != nil }
        let nominalFailed = nominalChecked.filter { $0.status == .nominalFail }.count
        let geometricFailed = features.filter { $0.status == .geometricFail }.count
        let gdtChecked = features.filter { $0.gdtEvaluation != nil }
        let gdtFailed = features.filter { $0.status == .gdtFail }.count
        let checked = features.filter { $0.status != .unchecked }
        return SectionAnalysis(
            tolerance: sectionTolerance,
            features: features,
            maxDeviation: features.compactMap(\.deviation).max(),
            maxNominalDeviation: nominalChecked.compactMap(\.nominalDeviation).map(abs).max(),
            checkedCount: checked.count,
            failedCount: nominalFailed + geometricFailed + gdtFailed,
            geometricFailedCount: geometricFailed,
            nominalCheckedCount: nominalChecked.count,
            nominalFailedCount: nominalFailed,
            gdtCheckedCount: gdtChecked.count,
            gdtFailedCount: gdtFailed
        )
    }

    private func sectionFeatureInfo(
        _ primitive: SectionPrimitive
    ) -> (kind: String, size: String, center: [Double]?, points: [[Double]], measured: Double?) {
        switch primitive {
        case let .line(a, b):
            guard a.count == 2, b.count == 2 else {
                return (L10n.text("Line"), "—", nil, [], nil)
            }
            let length = hypot(b[0] - a[0], b[1] - a[1])
            let midpoint = [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2]
            return (
                L10n.text("Line"),
                String(format: "L %.2f mm", length),
                midpoint,
                [a, midpoint, b],
                length
            )
        case let .arc(center, radius, start, end):
            guard center.count == 2 else { return (L10n.text("Arc"), "—", nil, [], nil) }
            var sweep = end - start
            while sweep < 0 { sweep += 360 }
            if sweep <= 0.0001 { sweep = 360 }
            let points = (0...8).map { step -> [Double] in
                let angle = (start + sweep * Double(step) / 8) * .pi / 180
                return [center[0] + radius * cos(angle), center[1] + radius * sin(angle)]
            }
            return (
                L10n.text("Arc"),
                String(format: "R %.2f mm · %.1f°", radius, sweep),
                center,
                points,
                radius
            )
        case let .circle(center, radius):
            guard center.count == 2 else { return (L10n.text("Circle"), "—", nil, [], nil) }
            let points = (0..<12).map { step -> [Double] in
                let angle = Double(step) / 12 * 2 * .pi
                return [center[0] + radius * cos(angle), center[1] + radius * sin(angle)]
            }
            return (
                L10n.text("Circle"),
                String(format: "Ø %.2f mm", radius * 2),
                center,
                points,
                radius * 2
            )
        case let .ellipse(center, major, majorRadius, ratio, start, end):
            guard center.count == 2, major.count == 2, majorRadius > 0 else {
                return (L10n.text("Ellipse"), "—", nil, [], nil)
            }
            let majorUnit: [Double]
            let magnitude = hypot(major[0], major[1])
            if magnitude > 1e-9 {
                majorUnit = [major[0] / magnitude, major[1] / magnitude]
            } else {
                majorUnit = [1, 0]
            }
            let minorRadius = majorRadius * ratio
            var sweep = end - start
            while sweep < 0 { sweep += 2 * .pi }
            if sweep <= 1e-9 { sweep = 2 * .pi }
            let points = (0...12).map { step -> [Double] in
                let angle = start + sweep * Double(step) / 12
                let cosValue = cos(angle)
                let sinValue = sin(angle)
                return [
                    center[0] + majorUnit[0] * cosValue * majorRadius - majorUnit[1] * sinValue * minorRadius,
                    center[1] + majorUnit[1] * cosValue * majorRadius + majorUnit[0] * sinValue * minorRadius
                ]
            }
            return (
                L10n.text("Ellipse"),
                String(format: "%.2f × %.2f mm", majorRadius * 2, minorRadius * 2),
                center,
                points,
                majorRadius * 2
            )
        case let .spline(degree, _, _, _, _, _, poles):
            let center: [Double]?
            if let first = poles.first, first.count >= 2 {
                let sumX = poles.compactMap { $0.count >= 2 ? $0[0] : nil }.reduce(0, +)
                let sumY = poles.compactMap { $0.count >= 2 ? $0[1] : nil }.reduce(0, +)
                center = [sumX / Double(max(poles.count, 1)), sumY / Double(max(poles.count, 1))]
            } else {
                center = nil
            }
            return (
                L10n.text("Spline"),
                String(format: "degree %d · %d poles", degree, poles.count),
                center,
                [],
                nil
            )
        case let .polyline(points):
            guard !points.isEmpty else { return (L10n.text("Polyline"), "—", nil, [], nil) }
            let sumX = points.reduce(0) { $0 + $1[0] }
            let sumY = points.reduce(0) { $0 + $1[1] }
            return (
                L10n.text("Polyline"),
                L10n.format("%d points", points.count),
                [sumX / Double(points.count), sumY / Double(points.count)],
                points,
                nil
            )
        }
    }

    private func gdtEvaluation(
        primitive: SectionPrimitive,
        samples: [[Double]],
        deviation: Double?,
        position: GDTPositionResult?,
        frame: FeatureGDT
    ) -> GDTEvaluation? {
        switch frame.type {
        case .position:
            guard let position else { return nil }
            return GDTEvaluation(
                value: position.truePosition,
                passed: position.passed,
                label: "⌀"
            )
        case .profile:
            guard let deviation else { return nil }
            return GDTEvaluation(
                value: deviation,
                passed: deviation <= frame.tolerance + 1e-9,
                label: ""
            )
        case .straightness:
            guard let value = formResidual(primitive: primitive, samples: samples) else { return nil }
            return GDTEvaluation(
                value: value,
                passed: value <= frame.tolerance + 1e-9,
                label: "↔"
            )
        case .flatness:
            guard case .line = primitive,
                  let value = formResidual(primitive: primitive, samples: samples) else { return nil }
            return GDTEvaluation(
                value: value,
                passed: value <= frame.tolerance + 1e-9,
                label: "⏥"
            )
        case .circularity:
            guard let center = circularCenter(primitive), let value = radialRange(samples, center: center) else {
                return nil
            }
            return GDTEvaluation(
                value: value,
                passed: value <= frame.tolerance + 1e-9,
                label: "○"
            )
        }
    }

    private func circularCenter(_ primitive: SectionPrimitive) -> [Double]? {
        switch primitive {
        case let .arc(center, _, _, _): center
        case let .circle(center, _): center
        default: nil
        }
    }

    private func formResidual(primitive: SectionPrimitive, samples: [[Double]]) -> Double? {
        let points = associatedSamples(primitive, samples: samples)
        guard points.count >= 2 else { return nil }
        let meanX = points.reduce(0) { $0 + $1[0] } / Double(points.count)
        let meanY = points.reduce(0) { $0 + $1[1] } / Double(points.count)
        var sxx = 0.0
        var syy = 0.0
        var sxy = 0.0
        for point in points {
            let dx = point[0] - meanX
            let dy = point[1] - meanY
            sxx += dx * dx
            syy += dy * dy
            sxy += dx * dy
        }
        let angle = 0.5 * atan2(2 * sxy, sxx - syy)
        let nx = -sin(angle)
        let ny = cos(angle)
        var minDistance = Double.infinity
        var maxDistance = -Double.infinity
        for point in points {
            let distance = (point[0] - meanX) * nx + (point[1] - meanY) * ny
            minDistance = min(minDistance, distance)
            maxDistance = max(maxDistance, distance)
        }
        return maxDistance - minDistance
    }

    private func radialRange(_ points: [[Double]], center: [Double]) -> Double? {
        guard center.count >= 2, points.count >= 2 else { return nil }
        let radii = points.compactMap { point -> Double? in
            guard point.count >= 2 else { return nil }
            return hypot(point[0] - center[0], point[1] - center[1])
        }
        guard let minimum = radii.min(), let maximum = radii.max() else { return nil }
        return maximum - minimum
    }

    private func associatedSamples(_ primitive: SectionPrimitive, samples: [[Double]]) -> [[Double]] {
        guard !samples.isEmpty else { return samples }
        switch primitive {
        case let .line(a, b):
            guard a.count >= 2, b.count >= 2 else { return samples }
            let dx = b[0] - a[0]
            let dy = b[1] - a[1]
            let lengthSquared = dx * dx + dy * dy
            guard lengthSquared > 1e-12 else { return samples }
            let length = sqrt(lengthSquared)
            let filtered = samples.filter { point in
                guard point.count >= 2 else { return false }
                let t = ((point[0] - a[0]) * dx + (point[1] - a[1]) * dy) / lengthSquared
                guard t >= -0.05, t <= 1.05 else { return false }
                let px = a[0] + t * dx
                let py = a[1] + t * dy
                return hypot(point[0] - px, point[1] - py) <= max(1, length * 0.05)
            }
            return filtered.count >= 3 ? filtered : samples
        case let .arc(center, radius, start, end):
            guard center.count >= 2 else { return samples }
            var sweep = end - start
            while sweep < 0 { sweep += 360 }
            if sweep <= 0.0001 { sweep = 360 }
            let filtered = samples.filter { point in
                guard point.count >= 2 else { return false }
                let radial = abs(hypot(point[0] - center[0], point[1] - center[1]) - radius)
                guard radial <= max(1, radius * 0.25) else { return false }
                var angle = atan2(point[1] - center[1], point[0] - center[0]) * 180 / .pi
                while angle < start { angle += 360 }
                return angle >= start - 2 && angle <= start + sweep + 2
            }
            return filtered.count >= 3 ? filtered : samples
        case let .circle(center, radius):
            guard center.count >= 2 else { return samples }
            let filtered = samples.filter { point in
                guard point.count >= 2 else { return false }
                return abs(hypot(point[0] - center[0], point[1] - center[1]) - radius) <= max(1, radius * 0.25)
            }
            return filtered.count >= 3 ? filtered : samples
        case .ellipse, .spline, .polyline:
            return samples
        }
    }

    private func maxDeviation(_ points: [[Double]], to polyline: [[Double]]) -> Double? {
        guard polyline.count >= 2 else { return nil }
        let sampledPoints: [[Double]]
        if points.count > 64 {
            let step = max(1, points.count / 64)
            sampledPoints = stride(from: 0, to: points.count, by: step).map { points[$0] }
        } else {
            sampledPoints = points
        }
        var maximum = 0.0
        for point in sampledPoints where point.count >= 2 {
            var nearest = Double.infinity
            for index in 0..<(polyline.count - 1) {
                nearest = min(nearest, pointSegmentDistance(point, polyline[index], polyline[index + 1]))
            }
            if polyline.count > 2,
               let first = polyline.first,
               let last = polyline.last {
                nearest = min(nearest, pointSegmentDistance(point, last, first))
            }
            if nearest.isFinite {
                maximum = max(maximum, nearest)
            }
        }
        return maximum
    }

    private func pointSegmentDistance(_ point: [Double], _ a: [Double], _ b: [Double]) -> Double {
        guard point.count >= 2, a.count >= 2, b.count >= 2 else { return .infinity }
        let dx = b[0] - a[0]
        let dy = b[1] - a[1]
        let lengthSquared = dx * dx + dy * dy
        if lengthSquared <= 1e-18 {
            return hypot(point[0] - a[0], point[1] - a[1])
        }
        let projection = ((point[0] - a[0]) * dx + (point[1] - a[1]) * dy) / lengthSquared
        let t = min(max(projection, 0), 1)
        let x = a[0] + t * dx
        let y = a[1] + t * dy
        return hypot(point[0] - x, point[1] - y)
    }

    func exportSectionFeaturesCSV() -> URL? {
        guard let profile = sectionProfile else { return nil }
        let analysis = analyzeSection(profile)
        var csv = "No.,Loop,Type,Size,Measured mm,Nominal mm,Upper Tol mm,Lower Tol mm,Nominal Deviation mm,Geometric Deviation mm,Tolerance mm,Center X,Center Y,GDT Frame,GDT Measured,True Position mm,GDT Result,Status\n"
        for (index, feature) in analysis.features.enumerated() {
            let centerX = feature.center?.first.map { String(format: "%.4f", $0) } ?? ""
            let centerY = feature.center?.dropFirst().first.map { String(format: "%.4f", $0) } ?? ""
            let measured = feature.measuredValue.map { String(format: "%.4f", $0) } ?? ""
            let nominal = feature.nominal.map { String(format: "%.4f", $0.nominal) } ?? ""
            let upper = feature.nominal.map { String(format: "%.4f", $0.upperTolerance) } ?? ""
            let lower = feature.nominal.map { String(format: "%.4f", $0.lowerTolerance) } ?? ""
            let nominalDeviation = feature.nominalDeviation.map { String(format: "%+.4f", $0) } ?? ""
            let deviation = feature.deviation.map { String(format: "%.4f", $0) } ?? ""
            csv += [
                "\(index + 1)",
                "\(feature.loopIndex + 1)",
                feature.kind,
                feature.sizeText,
                measured,
                nominal,
                upper,
                lower,
                nominalDeviation,
                deviation,
                String(format: "%.4f", analysis.tolerance),
                centerX,
                centerY,
                feature.gdtFrameText ?? "",
                feature.gdtEvaluation.map { String(format: "%.4f", $0.value) } ?? "",
                feature.gdtPosition.map { String(format: "%.4f", $0.truePosition) } ?? "",
                feature.gdtEvaluation.map { $0.passed ? "PASS" : "GDT_FAIL" } ?? "",
                csvToleranceStatus(feature.status)
            ].map(csvField).joined(separator: ",") + "\n"
        }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("assemview-section-features.csv")
        do {
            try csv.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    private func csvToleranceStatus(_ status: FeatureToleranceStatus) -> String {
        switch status {
        case .pass: "PASS"
        case .geometricFail: "GEOM_FAIL"
        case .nominalFail: "NOM_FAIL"
        case .gdtFail: "GDT_FAIL"
        case .unchecked: ""
        }
    }

    private func csvField(_ value: String) -> String {
        if value.contains(",") || value.contains("\"") || value.contains("\n") {
            return "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return value
    }

    private var logoDirectoryURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("AssemView/ReportLogos", isDirectory: true)
    }

    private var fontDirectoryURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("AssemView/Fonts", isDirectory: true)
    }

    private func reportLogoURL(_ fileName: String) -> URL {
        logoDirectoryURL.appendingPathComponent(fileName)
    }

    private func saveLogoData(_ data: Data) -> String? {
        do {
            try FileManager.default.createDirectory(at: logoDirectoryURL, withIntermediateDirectories: true)
            let name = UUID().uuidString + ".png"
            try data.write(to: reportLogoURL(name), options: .atomic)
            return name
        } catch {
            return nil
        }
    }

    func setReportLogo(_ image: UIImage?) {
        guard let image else {
            if let old = reportLogoFileName {
                try? FileManager.default.removeItem(at: reportLogoURL(old))
            }
            reportLogoFileName = nil
            return
        }
        let maxDimension: CGFloat = 512
        let longest = max(image.size.width, image.size.height)
        let scale = longest > maxDimension ? maxDimension / longest : 1
        let target = CGSize(
            width: max(1, image.size.width * scale),
            height: max(1, image.size.height * scale)
        )
        let resized = UIGraphicsImageRenderer(size: target).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        guard let data = resized.pngData(), let name = saveLogoData(data) else { return }
        if let old = reportLogoFileName {
            try? FileManager.default.removeItem(at: reportLogoURL(old))
        }
        reportLogoFileName = name
    }

    func setReportLogoPNG(_ data: Data?) {
        guard let data, let image = UIImage(data: data) else {
            setReportLogo(nil)
            return
        }
        setReportLogo(image)
    }

    func setSecondaryLogo(_ image: UIImage?) {
        guard let image else {
            if let old = reportSecondaryLogoFileName {
                try? FileManager.default.removeItem(at: reportLogoURL(old))
            }
            reportSecondaryLogoFileName = nil
            return
        }
        let maxDimension: CGFloat = 512
        let longest = max(image.size.width, image.size.height)
        let scale = longest > maxDimension ? maxDimension / longest : 1
        let target = CGSize(
            width: max(1, image.size.width * scale),
            height: max(1, image.size.height * scale)
        )
        let resized = UIGraphicsImageRenderer(size: target).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        guard let data = resized.pngData(), let name = saveLogoData(data) else { return }
        if let old = reportSecondaryLogoFileName {
            try? FileManager.default.removeItem(at: reportLogoURL(old))
        }
        reportSecondaryLogoFileName = name
    }

    func setSecondaryLogoPNG(_ data: Data?) {
        guard let data, let image = UIImage(data: data) else {
            setSecondaryLogo(nil)
            return
        }
        setSecondaryLogo(image)
    }

    func importCustomHeaderFont(from url: URL) throws {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed { url.stopAccessingSecurityScopedResource() }
        }
        guard let data = try? Data(contentsOf: url) else {
            throw CustomFontImportError.copyFailed
        }
        guard installCustomFont(
            data: data,
            originalName: url.lastPathComponent,
            displayName: url.deletingPathExtension().lastPathComponent
        ) != nil else {
            throw CustomFontImportError.invalidFont
        }
    }

    @discardableResult
    private func installCustomFont(
        data: Data,
        originalName: String,
        displayName: String?
    ) -> String? {
        do {
            try FileManager.default.createDirectory(at: fontDirectoryURL, withIntermediateDirectories: true)
        } catch {
            return nil
        }
        let ext = (originalName as NSString).pathExtension.isEmpty
            ? "ttf"
            : (originalName as NSString).pathExtension
        let file = UUID().uuidString + "." + ext
        let destination = fontDirectoryURL.appendingPathComponent(file)
        do {
            try data.write(to: destination, options: .atomic)
        } catch {
            return nil
        }
        guard registerCustomFont(at: destination) else {
            try? FileManager.default.removeItem(at: destination)
            return nil
        }
        if let old = customHeaderFontFile {
            try? FileManager.default.removeItem(at: fontDirectoryURL.appendingPathComponent(old))
        }
        customHeaderFontFile = file
        customHeaderFontName = postScriptName(for: destination)
        customHeaderFontDisplayName = displayName.map { ($0 as NSString).deletingPathExtension }
        return customHeaderFontName
    }

    func removeCustomHeaderFont() {
        if let file = customHeaderFontFile {
            let url = fontDirectoryURL.appendingPathComponent(file)
            CTFontManagerUnregisterFontsForURL(url as CFURL, .process, nil)
            try? FileManager.default.removeItem(at: url)
        }
        customHeaderFontFile = nil
        customHeaderFontName = nil
        customHeaderFontDisplayName = nil
        if reportHeaderFont == .custom {
            reportHeaderFont = .system
        }
    }

    @discardableResult
    private func registerCustomFont(named fileName: String) -> Bool {
        registerCustomFont(at: fontDirectoryURL.appendingPathComponent(fileName))
    }

    @discardableResult
    private func registerCustomFont(at url: URL) -> Bool {
        guard FileManager.default.fileExists(atPath: url.path) else { return false }
        var error: Unmanaged<CFError>?
        let registered = CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error)
        if !registered, let error {
            _ = error.takeRetainedValue() as NSError
            if let name = postScriptName(for: url), UIFont(name: name, size: 12) != nil {
                return true
            }
            return false
        }
        return true
    }

    private func postScriptName(for url: URL) -> String? {
        guard let provider = CGDataProvider(url: url as CFURL),
              let font = CGFont(provider),
              let name = font.postScriptName else { return nil }
        return name as String
    }

    private func effectiveMaterial(_ node: AssemblyNode) -> String? {
        if let overrideID = materialOverrideID(for: node),
           let entry = materialEntries.first(where: { $0.id == overrideID }) {
            return entry.name
        }
        if let material = node.material, !material.isEmpty { return material }
        return modelDefaultDensity > 0 ? L10n.text("Manual") : nil
    }

    func bomAggregate(for node: AssemblyNode) -> (quantity: Int, volumeCM3: Double?, massGrams: Double?) {
        if node.isPart {
            let quantity = bomQuantity(for: node)
            let volume = node.volume.map { $0 / 1000.0 * Double(quantity) }
            let mass = effectiveMass(node).map { $0 * Double(quantity) }
            return (quantity, volume, mass)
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
                    let quantity = bomQuantity(for: node)
                    guard quantity > 0 else { return }
                    let name = node.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    rows.append(
                        BOMRow(
                            name: name.isEmpty ? node.id : name,
                            quantity: quantity,
                            nodeIDs: [node.id],
                            path: (path + [node.name]).joined(separator: " / "),
                            material: effectiveMaterial(node),
                            volumeCM3: node.volume.map { $0 / 1000.0 * Double(quantity) },
                            massGrams: effectiveMass(node).map { $0 * Double(quantity) },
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
                let quantity = bomQuantity(for: node)
                guard quantity > 0 else { return }
                group.quantity += quantity
                group.nodes.append(contentsOf: Array(repeating: node.id, count: quantity))
                if let material = effectiveMaterial(node) {
                    if group.material == nil {
                        group.material = material
                    } else if group.material != material {
                        group.mixedMaterial = true
                    }
                }
                if group.volumeKnown {
                    if let volume = node.volume {
                        group.volume = (group.volume ?? 0) + volume / 1000.0 * Double(quantity)
                    } else {
                        group.volumeKnown = false
                        group.volume = nil
                    }
                }
                if group.massKnown {
                    if let mass = effectiveMass(node) {
                        group.mass = (group.mass ?? 0) + mass * Double(quantity)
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
        sectionSVGURL = writeSectionSVG(profile, fileName: "assemview-section.svg")
        sectionDXFURL = writeSectionDXF(profile, fileName: "assemview-section.dxf")
    }

    private func clearSectionProfile() {
        sectionProfile = nil
        sectionSVGURL = nil
        sectionDXFURL = nil
    }

    private func writeSectionSVG(_ profile: SectionProfile, fileName: String) -> URL? {
        let points = profile.profiles.flatMap { $0 }
        guard let first = points.first, first.count == 2 else { return nil }
        var minX = first[0], maxX = first[0], minY = first[1], maxY = first[1]
        for point in points where point.count == 2 {
            minX = min(minX, point[0]); maxX = max(maxX, point[0])
            minY = min(minY, point[1]); maxY = max(maxY, point[1])
        }

        let extent = max(maxX - minX, maxY - minY, 1)
        let margin = max(extent * 0.12, 4)
        let canvasMinX = minX - margin
        let canvasMaxY = maxY + margin
        let width = maxX - minX + margin * 2
        let height = maxY - minY + margin * 2
        let sx: (Double) -> Double = { $0 - canvasMinX }
        let sy: (Double) -> Double = { canvasMaxY - $0 }
        let number: (Double) -> String = { value in
            String(format: "%.4f", value)
        }
        let strokeWidth = max(extent * 0.0001, 0.2)
        let textHeight = max(extent * 0.022, 2.5)

        var pathParts: [String] = []
        var circles: [String] = []
        var featureAnnotations: [(center: [Double], radius: Double, label: String, isDiameter: Bool)] = []
        var seenFeatures: Set<String> = []
        func featureKey(_ center: [Double], _ radius: Double) -> String {
            String(format: "%.2f_%.2f_%.2f", center[0], center[1], radius)
        }

        if !profile.primitives.isEmpty {
            for (loopIndex, loop) in profile.primitives.enumerated() {
                let needsPolylineFallback = loop.contains { primitive in
                    switch primitive {
                    case .ellipse, .spline: return true
                    default: return false
                    }
                }
                if needsPolylineFallback, loopIndex < profile.profiles.count {
                    let points = profile.profiles[loopIndex]
                    let commands = points.enumerated().map { index, point -> String in
                        let x = sx(point[0])
                        let y = sy(point[1])
                        return "\(index == 0 ? "M" : "L") \(number(x)) \(number(y))"
                    }.joined(separator: " ")
                    if !commands.isEmpty { pathParts.append(commands) }
                    continue
                }
                for primitive in loop {
                    switch primitive {
                    case let .line(a, b):
                        guard a.count == 2, b.count == 2 else { continue }
                        pathParts.append("M \(number(sx(a[0]))) \(number(sy(a[1]))) L \(number(sx(b[0]))) \(number(sy(b[1])))")
                    case let .arc(center, radius, start, end):
                        guard center.count == 2, radius > 0 else { continue }
                        let key = featureKey(center, radius)
                        if seenFeatures.insert(key).inserted {
                            featureAnnotations.append((center, radius, String(format: "R %.2f", radius), false))
                        }
                        var sweep = end - start
                        if sweep < 0 { sweep += 360 }
                        let startRadians = start * .pi / 180
                        let endRadians = end * .pi / 180
                        let startX = center[0] + radius * cos(startRadians)
                        let startY = center[1] + radius * sin(startRadians)
                        let endX = center[0] + radius * cos(endRadians)
                        let endY = center[1] + radius * sin(endRadians)
                        let largeArc = sweep > 180 ? 1 : 0
                        // SVG y grows downward, so a CCW section arc becomes a clockwise SVG arc.
                        pathParts.append(
                            "M \(number(sx(startX))) \(number(sy(startY))) "
                            + "A \(number(radius)) \(number(radius)) 0 \(largeArc) 0 "
                            + "\(number(sx(endX))) \(number(sy(endY)))"
                        )
                    case let .circle(center, radius):
                        guard center.count == 2, radius > 0 else { continue }
                        circles.append(
                            "<circle cx=\"\(number(sx(center[0])))\" cy=\"\(number(sy(center[1])))\" r=\"\(number(radius))\"/>"
                        )
                        let key = featureKey(center, radius)
                        if seenFeatures.insert(key).inserted {
                            featureAnnotations.append((center, radius, String(format: "Ø %.2f", radius * 2), true))
                        }
                    case let .polyline(points):
                        guard points.count >= 2 else { continue }
                        let commands = points.enumerated().map { index, point -> String in
                            let x = sx(point[0])
                            let y = sy(point[1])
                            return "\(index == 0 ? "M" : "L") \(number(x)) \(number(y))"
                        }.joined(separator: " ")
                        pathParts.append(commands)
                    case .ellipse, .spline:
                        // SVG falls back to the sampled profile for these loops.
                        continue
                    }
                }
            }
        } else {
            pathParts = profile.profiles.map { loop -> String in
                let commands = loop.enumerated().map { index, point -> String in
                    let x = sx(point[0])
                    let y = sy(point[1])
                    return "\(index == 0 ? "M" : "L") \(number(x)) \(number(y))"
                }.joined(separator: " ")
                return commands + " Z"
            }
        }

        let dimensionY = minY - margin * 0.45
        let dimensionX = minX - margin * 0.45
        let dimensionYCanvas = sy(dimensionY)
        let dimensionXCanvas = sx(dimensionX)
        let midpointX = (sx(minX) + sx(maxX)) / 2
        let midpointY = (sy(minY) + sy(maxY)) / 2
        var dimensions = ""
        dimensions += "<line x1=\"\(number(sx(minX)))\" y1=\"\(number(sy(minY)))\" x2=\"\(number(sx(minX)))\" y2=\"\(number(dimensionYCanvas))\"/>"
        dimensions += "<line x1=\"\(number(sx(maxX)))\" y1=\"\(number(sy(minY)))\" x2=\"\(number(sx(maxX)))\" y2=\"\(number(dimensionYCanvas))\"/>"
        dimensions += "<line x1=\"\(number(sx(minX)))\" y1=\"\(number(dimensionYCanvas))\" x2=\"\(number(sx(maxX)))\" y2=\"\(number(dimensionYCanvas))\" marker-start=\"url(#arrow)\" marker-end=\"url(#arrow)\"/>"
        dimensions += "<line x1=\"\(number(sx(minX)))\" y1=\"\(number(sy(minY)))\" x2=\"\(number(dimensionXCanvas))\" y2=\"\(number(sy(minY)))\"/>"
        dimensions += "<line x1=\"\(number(sx(minX)))\" y1=\"\(number(sy(maxY)))\" x2=\"\(number(dimensionXCanvas))\" y2=\"\(number(sy(maxY)))\"/>"
        dimensions += "<line x1=\"\(number(dimensionXCanvas))\" y1=\"\(number(sy(minY)))\" x2=\"\(number(dimensionXCanvas))\" y2=\"\(number(sy(maxY)))\" marker-start=\"url(#arrow)\" marker-end=\"url(#arrow)\"/>"
        let widthLabel = String(format: "W %.2f mm", maxX - minX)
        let heightLabel = String(format: "H %.2f mm", maxY - minY)
        dimensions += "<text x=\"\(number(midpointX))\" y=\"\(number(dimensionYCanvas + textHeight * 1.5))\" text-anchor=\"middle\" stroke=\"none\" fill=\"#000000\" font-size=\"\(number(textHeight))\">\(widthLabel)</text>"
        dimensions += "<text x=\"\(number(dimensionXCanvas - textHeight * 1.1))\" y=\"\(number(midpointY))\" text-anchor=\"middle\" stroke=\"none\" fill=\"#000000\" font-size=\"\(number(textHeight))\" transform=\"rotate(-90 \(number(dimensionXCanvas - textHeight * 1.1)) \(number(midpointY)))\">\(heightLabel)</text>"

        var annotations = ""
        let annotationX = sx(minX)
        var annotationY = sy(maxY) - margin * 0.55
        annotations += "<text x=\"\(number(annotationX))\" y=\"\(number(annotationY))\">AREA \(String(format: "%.2f", profile.area)) mm2</text>"
        annotationY += textHeight * 1.5
        annotations += "<text x=\"\(number(annotationX))\" y=\"\(number(annotationY))\">PERIMETER \(String(format: "%.2f", profile.perimeter)) mm</text>"
        annotationY += textHeight * 1.5
        annotations += "<text x=\"\(number(annotationX))\" y=\"\(number(annotationY))\">LOOPS \(profile.loops)</text>"

        var featureMarkup = ""
        let featureTextHeight = max(textHeight * 0.75, 2)
        for feature in featureAnnotations where feature.radius > extent * 0.01 {
            let centerX = sx(feature.center[0])
            let centerY = sy(feature.center[1])
            let radius = feature.radius
            let diagonal = radius * 0.70710678118
            let tail = max(radius * 0.5, extent * 0.03)
            let mark = max(radius * 0.08, extent * 0.004)
            let startX = centerX
            let startY = centerY
            let vertexX = centerX + diagonal
            let vertexY = centerY - diagonal
            let endX = vertexX + tail
            featureMarkup += "<line x1=\"\(number(startX))\" y1=\"\(number(startY))\" x2=\"\(number(vertexX))\" y2=\"\(number(vertexY))\"/>"
            featureMarkup += "<line x1=\"\(number(vertexX))\" y1=\"\(number(vertexY))\" x2=\"\(number(endX))\" y2=\"\(number(vertexY))\"/>"
            featureMarkup += "<line x1=\"\(number(centerX - mark))\" y1=\"\(number(centerY))\" x2=\"\(number(centerX + mark))\" y2=\"\(number(centerY))\"/>"
            featureMarkup += "<line x1=\"\(number(centerX))\" y1=\"\(number(centerY - mark))\" x2=\"\(number(centerX))\" y2=\"\(number(centerY + mark))\"/>"
            featureMarkup += "<text x=\"\(number(endX + featureTextHeight * 0.4))\" y=\"\(number(vertexY - featureTextHeight * 0.3))\" stroke=\"none\" fill=\"#000000\" font-size=\"\(number(featureTextHeight))\">\(feature.label)</text>"
        }

        let path = pathParts.joined(separator: " ")
        let circlesMarkup = circles.joined(separator: "\n    ")
        let svg = """
        <?xml version="1.0" encoding="UTF-8"?>
        <svg xmlns="http://www.w3.org/2000/svg" width="\(number(width))mm" height="\(number(height))mm" viewBox="0 0 \(number(width)) \(number(height))">
          <metadata>area=\(profile.area) mm2; perimeter=\(profile.perimeter) mm; loops=\(profile.loops)</metadata>
          <defs>
            <marker id="arrow" viewBox="0 0 10 10" refX="5" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
              <path d="M 0 0 L 10 5 L 0 10 z" fill="#000000"/>
            </marker>
          </defs>
          <g id="section-profile" fill="none" stroke="#000000" stroke-width="\(number(strokeWidth))">
            <path d="\(path)"/>
            \(circlesMarkup)
          </g>
          <g id="dimensions" fill="none" stroke="#000000" stroke-width="\(number(strokeWidth))">
            \(dimensions)
          </g>
          <g id="feature-dimensions" fill="none" stroke="#000000" stroke-width="\(number(strokeWidth))" font-family="Helvetica, Arial, sans-serif">
            \(featureMarkup)
          </g>
          <g id="annotations" fill="#000000" font-size="\(number(textHeight))" font-family="Helvetica, Arial, sans-serif">
            \(annotations)
          </g>
        </svg>
        """
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        do {
            try svg.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    private func writeSectionDXF(_ profile: SectionProfile, fileName: String) -> URL? {
        let layers: [(name: String, color: Int)] = [
            ("0", 7),
            ("SECTION_LINE", 7),
            ("SECTION_ARC", 1),
            ("SECTION_CIRCLE", 1),
            ("SECTION_ELLIPSE", 3),
            ("SECTION_SPLINE", 5),
            ("SECTION_POLYLINE", 8),
            ("DIMENSIONS", 2),
            ("FEATURE_DIMENSIONS", 6),
            ("ANNOTATION", 4)
        ]
        var layerTable = ""
        for layer in layers {
            layerTable += "0\nLAYER\n2\n\(layer.name)\n70\n0\n62\n\(layer.color)\n6\nCONTINUOUS\n"
        }

        let dimStyleTable = """
        0
        TABLE
        2
        DIMSTYLE
        70
        1
        0
        DIMSTYLE
        2
        STANDARD
        70
        0
        3

        4

        5

        6

        7

        40
        1.0
        41
        2.5
        42
        1.25
        43
        3.75
        44
        1.25
        45
        0.0
        46
        0.0
        47
        0.0
        48
        0.0
        140
        2.5
        141
        2.5
        142
        0.0
        143
        0.03937007874
        144
        1.0
        145
        0.0
        146
        1.0
        147
        0.625
        71
        0
        72
        0
        73
        0
        74
        0
        75
        0
        76
        0
        77
        0
        78
        0
        170
        0
        171
        0
        172
        0
        173
        0
        174
        0
        175
        0
        176
        0
        177
        0
        178
        0
        0
        ENDTAB

        """

        let number: (Double) -> String = { String(format: "%.4f", $0) }
        func line(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, layer: String) -> String {
            "0\nLINE\n8\n\(layer)\n10\n\(number(x1))\n20\n\(number(y1))\n30\n0\n"
                + "11\n\(number(x2))\n21\n\(number(y2))\n31\n0\n"
        }
        func text(
            _ value: String,
            x: Double,
            y: Double,
            height: Double,
            rotation: Double = 0,
            layer: String
        ) -> String {
            "0\nTEXT\n8\n\(layer)\n10\n\(number(x))\n20\n\(number(y))\n30\n0\n"
                + "40\n\(number(height))\n1\n\(value)\n50\n\(number(rotation))\n"
        }
        func dimensionBlock(
            name: String,
            horizontal: Bool,
            minX: Double,
            maxX: Double,
            minY: Double,
            maxY: Double,
            dimensionX: Double,
            dimensionY: Double,
            arrow: Double,
            textHeight: Double,
            label: String
        ) -> String {
            var block = "0\nBLOCK\n8\n0\n2\n\(name)\n70\n1\n10\n0\n20\n0\n30\n0\n3\n\(name)\n1\n\n"
            if horizontal {
                block += line(minX, minY, minX, dimensionY, layer: "DIMENSIONS")
                block += line(maxX, minY, maxX, dimensionY, layer: "DIMENSIONS")
                block += line(minX, dimensionY, maxX, dimensionY, layer: "DIMENSIONS")
                block += line(minX, dimensionY, minX + arrow, dimensionY + arrow / 2, layer: "DIMENSIONS")
                block += line(minX, dimensionY, minX + arrow, dimensionY - arrow / 2, layer: "DIMENSIONS")
                block += line(maxX, dimensionY, maxX - arrow, dimensionY + arrow / 2, layer: "DIMENSIONS")
                block += line(maxX, dimensionY, maxX - arrow, dimensionY - arrow / 2, layer: "DIMENSIONS")
                let labelX = (minX + maxX) / 2 - Double(label.count) * textHeight * 0.28
                block += text(label, x: labelX, y: dimensionY - textHeight * 1.2, height: textHeight, layer: "DIMENSIONS")
            } else {
                block += line(minX, minY, dimensionX, minY, layer: "DIMENSIONS")
                block += line(minX, maxY, dimensionX, maxY, layer: "DIMENSIONS")
                block += line(dimensionX, minY, dimensionX, maxY, layer: "DIMENSIONS")
                block += line(dimensionX, minY, dimensionX + arrow / 2, minY + arrow, layer: "DIMENSIONS")
                block += line(dimensionX, minY, dimensionX - arrow / 2, minY + arrow, layer: "DIMENSIONS")
                block += line(dimensionX, maxY, dimensionX + arrow / 2, maxY - arrow, layer: "DIMENSIONS")
                block += line(dimensionX, maxY, dimensionX - arrow / 2, maxY - arrow, layer: "DIMENSIONS")
                let labelY = (minY + maxY) / 2 - Double(label.count) * textHeight * 0.28
                block += text(
                    label,
                    x: dimensionX - textHeight * 1.2,
                    y: labelY,
                    height: textHeight,
                    rotation: 90,
                    layer: "DIMENSIONS"
                )
            }
            block += "0\nENDBLK\n8\n0\n"
            return block
        }
        func dimensionEntity(
            block: String,
            angle: Double,
            definitionX: Double,
            definitionY: Double,
            textX: Double,
            textY: Double,
            origin1X: Double,
            origin1Y: Double,
            origin2X: Double,
            origin2Y: Double,
            label: String,
            measurement: Double
        ) -> String {
            var entity = "0\nDIMENSION\n8\nDIMENSIONS\n2\n\(block)\n3\nSTANDARD\n"
            entity += "10\n\(number(definitionX))\n20\n\(number(definitionY))\n30\n0\n"
            entity += "11\n\(number(textX))\n21\n\(number(textY))\n31\n0\n"
            entity += "70\n32\n1\n\(label)\n"
            entity += "13\n\(number(origin1X))\n23\n\(number(origin1Y))\n33\n0\n"
            entity += "14\n\(number(origin2X))\n24\n\(number(origin2Y))\n34\n0\n"
            entity += "15\n0\n25\n0\n35\n0\n16\n0\n26\n0\n36\n0\n"
            entity += "50\n\(number(angle))\n42\n\(number(measurement))\n"
            return entity
        }

        func featureDimensionBlock(
            name: String,
            centerX: Double,
            centerY: Double,
            radius: Double,
            isDiameter: Bool,
            textX: Double,
            textY: Double,
            textHeight: Double,
            label: String
        ) -> String {
            let diagonal = radius * 0.70710678118
            let pointX = centerX + diagonal
            let pointY = centerY + diagonal
            let oppositeX = centerX - diagonal
            let oppositeY = centerY - diagonal
            let mark = max(radius * 0.08, 1.0)
            let arrow = max(radius * 0.12, 1.5)
            var block = "0\nBLOCK\n8\n0\n2\n\(name)\n70\n1\n10\n0\n20\n0\n30\n0\n3\n\(name)\n1\n\n"
            if isDiameter {
                block += line(oppositeX, oppositeY, pointX, pointY, layer: "FEATURE_DIMENSIONS")
            } else {
                block += line(centerX, centerY, pointX, pointY, layer: "FEATURE_DIMENSIONS")
            }
            block += line(pointX, pointY, textX, pointY, layer: "FEATURE_DIMENSIONS")
            block += line(pointX, pointY, pointX + arrow, pointY + arrow / 2, layer: "FEATURE_DIMENSIONS")
            block += line(pointX, pointY, pointX + arrow, pointY - arrow / 2, layer: "FEATURE_DIMENSIONS")
            block += line(centerX - mark, centerY, centerX + mark, centerY, layer: "FEATURE_DIMENSIONS")
            block += line(centerX, centerY - mark, centerX, centerY + mark, layer: "FEATURE_DIMENSIONS")
            block += text(
                label,
                x: textX + textHeight * 0.4,
                y: textY - textHeight * 0.3,
                height: textHeight,
                layer: "FEATURE_DIMENSIONS"
            )
            block += "0\nENDBLK\n8\n0\n"
            return block
        }

        func featureDimensionEntity(
            block: String,
            centerX: Double,
            centerY: Double,
            radius: Double,
            isDiameter: Bool,
            textX: Double,
            textY: Double,
            label: String
        ) -> String {
            let diagonal = radius * 0.70710678118
            let pointX = centerX + diagonal
            let pointY = centerY + diagonal
            let oppositeX = centerX - diagonal
            let oppositeY = centerY - diagonal
            let definitionX = isDiameter ? pointX : centerX
            let definitionY = isDiameter ? pointY : centerY
            let secondX = isDiameter ? oppositeX : pointX
            let secondY = isDiameter ? oppositeY : pointY
            let dimensionType = isDiameter ? 35 : 36
            var entity = "0\nDIMENSION\n8\nDIMENSIONS\n2\n\(block)\n3\nSTANDARD\n"
            entity += "10\n\(number(definitionX))\n20\n\(number(definitionY))\n30\n0\n"
            entity += "11\n\(number(textX))\n21\n\(number(textY))\n31\n0\n"
            entity += "70\n\(dimensionType)\n1\n\(label)\n"
            entity += "15\n\(number(secondX))\n25\n\(number(secondY))\n35\n0\n"
            entity += "42\n\(number(isDiameter ? radius * 2 : radius))\n"
            return entity
        }

        var entities = ""
        var featureAnnotations: [(center: [Double], radius: Double, label: String, isDiameter: Bool)] = []
        var seenFeatures: Set<String> = []
        func featureKey(_ center: [Double], _ radius: Double) -> String {
            String(format: "%.2f_%.2f_%.2f", center[0], center[1], radius)
        }

        if !profile.primitives.isEmpty {
            for loop in profile.primitives {
                for primitive in loop {
                    switch primitive {
                    case let .line(a, b):
                        guard a.count == 2, b.count == 2 else { continue }
                        entities += line(a[0], a[1], b[0], b[1], layer: "SECTION_LINE")
                    case let .circle(center, radius):
                        guard center.count == 2 else { continue }
                        entities += "0\nCIRCLE\n8\nSECTION_CIRCLE\n10\n\(number(center[0]))\n20\n\(number(center[1]))\n30\n0\n40\n\(number(radius))\n"
                        let key = featureKey(center, radius)
                        if seenFeatures.insert(key).inserted {
                            featureAnnotations.append((center, radius, String(format: "%%c%.2f", radius * 2), true))
                        }
                    case let .arc(center, radius, start, end):
                        guard center.count == 2 else { continue }
                        let key = featureKey(center, radius)
                        if seenFeatures.insert(key).inserted {
                            featureAnnotations.append((center, radius, String(format: "R %.2f", radius), false))
                        }
                        let sweep = max(0, end - start)
                        var normalizedStart = start.truncatingRemainder(dividingBy: 360)
                        if normalizedStart < 0 { normalizedStart += 360 }
                        let normalizedEnd = normalizedStart + sweep
                        entities += "0\nARC\n8\nSECTION_ARC\n10\n\(number(center[0]))\n20\n\(number(center[1]))\n30\n0\n40\n\(number(radius))\n50\n\(number(normalizedStart))\n51\n\(number(normalizedEnd))\n"
                    case let .ellipse(center, major, majorRadius, ratio, start, end):
                        guard center.count == 2, major.count == 2, majorRadius > 0 else { continue }
                        let majorX = major[0] * majorRadius
                        let majorY = major[1] * majorRadius
                        entities += "0\nELLIPSE\n8\nSECTION_ELLIPSE\n10\n\(number(center[0]))\n20\n\(number(center[1]))\n30\n0\n"
                        entities += "11\n\(number(majorX))\n21\n\(number(majorY))\n31\n0\n40\n\(number(ratio))\n41\n\(number(start))\n42\n\(number(end))\n"
                    case let .spline(degree, rational, periodic, closed, knots, weights, poles):
                        guard degree >= 1, !knots.isEmpty, !poles.isEmpty else { continue }
                        var flags = 8
                        if closed { flags |= 1 }
                        if periodic { flags |= 2 }
                        if rational { flags |= 4 }
                        entities += "0\nSPLINE\n8\nSECTION_SPLINE\n70\n\(flags)\n71\n\(degree)\n72\n\(knots.count)\n73\n\(poles.count)\n74\n0\n"
                        for knot in knots {
                            entities += "40\n\(number(knot))\n"
                        }
                        if rational {
                            for weight in weights {
                                entities += "41\n\(number(weight))\n"
                            }
                        }
                        for pole in poles where pole.count == 2 {
                            entities += "10\n\(number(pole[0]))\n20\n\(number(pole[1]))\n30\n0\n"
                        }
                    case let .polyline(points):
                        guard points.count >= 2 else { continue }
                        entities += "0\nPOLYLINE\n8\nSECTION_POLYLINE\n66\n1\n70\n1\n10\n0\n20\n0\n30\n0\n"
                        for point in points where point.count == 2 {
                            entities += "0\nVERTEX\n8\nSECTION_POLYLINE\n10\n\(number(point[0]))\n20\n\(number(point[1]))\n30\n0\n"
                        }
                        entities += "0\nSEQEND\n8\nSECTION_POLYLINE\n"
                    }
                }
            }
        } else {
            for loop in profile.profiles {
                guard loop.count >= 2 else { continue }
                entities += "0\nPOLYLINE\n8\nSECTION_POLYLINE\n66\n1\n70\n1\n10\n0\n20\n0\n30\n0\n"
                let vertices = loop.last == loop.first ? Array(loop.dropLast()) : loop
                for point in vertices where point.count == 2 {
                    entities += "0\nVERTEX\n8\nSECTION_POLYLINE\n10\n\(number(point[0]))\n20\n\(number(point[1]))\n30\n0\n"
                }
                entities += "0\nSEQEND\n8\nSECTION_POLYLINE\n"
            }
        }

        var blocks = ""
        let points = profile.profiles.flatMap { $0 }
        if let first = points.first, first.count == 2 {
            var minX = first[0], maxX = first[0], minY = first[1], maxY = first[1]
            for point in points where point.count == 2 {
                minX = min(minX, point[0]); maxX = max(maxX, point[0])
                minY = min(minY, point[1]); maxY = max(maxY, point[1])
            }
            let width = maxX - minX
            let height = maxY - minY
            let extent = max(width, height, 1)
            let offset = max(extent * 0.08, 8)
            let arrow = max(extent * 0.018, 2)
            let textHeight = max(extent * 0.022, 2.5)
            let dimensionY = minY - offset
            let dimensionX = minX - offset
            let widthLabel = String(format: "W %.2f mm", width)
            let heightLabel = String(format: "H %.2f mm", height)

            blocks += dimensionBlock(
                name: "*D1",
                horizontal: true,
                minX: minX,
                maxX: maxX,
                minY: minY,
                maxY: maxY,
                dimensionX: dimensionX,
                dimensionY: dimensionY,
                arrow: arrow,
                textHeight: textHeight,
                label: widthLabel
            )
            blocks += dimensionBlock(
                name: "*D2",
                horizontal: false,
                minX: minX,
                maxX: maxX,
                minY: minY,
                maxY: maxY,
                dimensionX: dimensionX,
                dimensionY: dimensionY,
                arrow: arrow,
                textHeight: textHeight,
                label: heightLabel
            )

            entities += dimensionEntity(
                block: "*D1",
                angle: 0,
                definitionX: (minX + maxX) / 2,
                definitionY: dimensionY,
                textX: (minX + maxX) / 2,
                textY: dimensionY - textHeight * 1.2,
                origin1X: minX,
                origin1Y: minY,
                origin2X: maxX,
                origin2Y: minY,
                label: widthLabel,
                measurement: width
            )
            entities += dimensionEntity(
                block: "*D2",
                angle: 90,
                definitionX: dimensionX,
                definitionY: (minY + maxY) / 2,
                textX: dimensionX - textHeight * 1.2,
                textY: (minY + maxY) / 2,
                origin1X: minX,
                origin1Y: minY,
                origin2X: minX,
                origin2Y: maxY,
                label: heightLabel,
                measurement: height
            )

            var annotationY = maxY + offset * 0.6
            entities += text(String(format: "AREA %.2f mm2", profile.area), x: minX, y: annotationY, height: textHeight, layer: "ANNOTATION")
            annotationY += textHeight * 1.4
            entities += text(String(format: "PERIMETER %.2f mm", profile.perimeter), x: minX, y: annotationY, height: textHeight, layer: "ANNOTATION")
            annotationY += textHeight * 1.4
            entities += text("LOOPS \(profile.loops)", x: minX, y: annotationY, height: textHeight, layer: "ANNOTATION")

            let featureTextHeight = max(textHeight * 0.75, 2)
            var featureBlockCounter = 3
            for feature in featureAnnotations where feature.radius > extent * 0.01 {
                let centerX = feature.center[0]
                let centerY = feature.center[1]
                let radius = feature.radius
                let diagonal = radius * 0.70710678118
                let tail = max(radius * 0.5, extent * 0.03)
                let textX = centerX + diagonal + tail * 1.1
                let textY = centerY + diagonal
                let blockName = "*D\(featureBlockCounter)"
                featureBlockCounter += 1
                blocks += featureDimensionBlock(
                    name: blockName,
                    centerX: centerX,
                    centerY: centerY,
                    radius: radius,
                    isDiameter: feature.isDiameter,
                    textX: centerX + diagonal + tail,
                    textY: textY,
                    textHeight: featureTextHeight,
                    label: feature.label
                )
                entities += featureDimensionEntity(
                    block: blockName,
                    centerX: centerX,
                    centerY: centerY,
                    radius: radius,
                    isDiameter: feature.isDiameter,
                    textX: textX,
                    textY: textY,
                    label: feature.label
                )
            }
        }

        let header = """
        0
        SECTION
        2
        HEADER
        9
        $ACADVER
        1
        AC1009
        9
        $INSUNITS
        70
        4
        9
        $MEASUREMENT
        70
        1
        9
        $DIMSTYLE
        2
        STANDARD
        0
        ENDSEC
        0
        SECTION
        2
        TABLES
        0
        TABLE
        2
        LAYER
        70
        \(layers.count)
        \(layerTable)0
        ENDTAB
        \(dimStyleTable)0
        ENDSEC

        """

        let output = header
            + "0\nSECTION\n2\nBLOCKS\n"
            + blocks
            + "0\nENDSEC\n0\nSECTION\n2\nENTITIES\n"
            + entities
            + "0\nENDSEC\n0\nEOF\n"

        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        do {
            try output.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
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
                            self.loadedMeshes[part.id] = part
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
                        self.loadedMeshes[mesh.id] = mesh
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

    func meshFileURL(named fileName: String) -> URL {
        kernel.meshDirectory.appendingPathComponent(fileName)
    }

    func runSurfaceGDT() {
        guard let nodeID = selectedFaceNodeID,
              let faceIndex = selectedFaceIndex,
              let mesh = loadedMeshes[nodeID] else {
            status = L10n.text("Select a face first")
            return
        }
        let url = meshFileURL(named: mesh.fileName)
        let tolerance = surfaceGDTTolerance
        let faceType = faceInfo?.type ?? "plane"
        Task { [weak self] in
            let result = await Task.detached(priority: .userInitiated) {
                Self.computeSurfaceGDT(
                    meshURL: url,
                    faceIndex: faceIndex,
                    tolerance: tolerance,
                    faceType: faceType
                )
            }.value
            await MainActor.run {
                guard let self else { return }
                if let result {
                    self.surfaceGDTResult = result
                    self.isSurfaceGDTOpen = true
                } else {
                    self.status = L10n.text("No mesh data for this face")
                }
            }
        }
    }

    nonisolated private static func computeSurfaceGDT(
        meshURL: URL,
        faceIndex: Int32,
        tolerance: Double,
        faceType: String
    ) -> SurfaceGDTResult? {
        guard let data = try? Data(contentsOf: meshURL), data.count >= 24 else { return nil }
        func u32(_ offset: Int) -> UInt32 {
            data.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: offset, as: UInt32.self) }
        }
        func f32(_ offset: Int) -> Float {
            data.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: offset, as: Float.self) }
        }
        let magic = String(data: data.prefix(4), encoding: .ascii)
        guard magic == "AVM1" else { return nil }
        let vertexCount = Int(u32(8))
        let indexCount = Int(u32(12))
        let faceCount = Int(u32(16))
        guard vertexCount > 0, indexCount > 0, faceCount > 0 else { return nil }
        let positionsStart = 24
        let indicesStart = positionsStart + vertexCount * 12
        let facesStart = indicesStart + indexCount * 4
        guard facesStart + faceCount * 16 <= data.count else { return nil }

        var selectedFirst = -1
        var selectedCount = 0
        for i in 0..<faceCount {
            let offset = facesStart + i * 16
            let first = Int(u32(offset))
            let count = Int(u32(offset + 4))
            let index = Int32(bitPattern: u32(offset + 8))
            if index == faceIndex {
                selectedFirst = first
                selectedCount = count
                break
            }
        }

        var offsetSet = Set<UInt32>()
        let startIndex = selectedFirst * 3
        let endIndex = min(indexCount, startIndex + selectedCount * 3)
        for i in startIndex..<endIndex {
            offsetSet.insert(u32(indicesStart + i * 4))
        }
        guard !offsetSet.isEmpty else { return nil }

        var points: [[Double]] = []
        points.reserveCapacity(offsetSet.count)
        for index in offsetSet {
            let vertex = Int(index)
            guard vertex < vertexCount else { continue }
            let offset = positionsStart + vertex * 12
            points.append([
                Double(f32(offset)),
                Double(f32(offset + 4)),
                Double(f32(offset + 8))
            ])
        }

        let count = Double(points.count)
        let centroid = [
            points.reduce(0) { $0 + $1[0] } / count,
            points.reduce(0) { $0 + $1[1] } / count,
            points.reduce(0) { $0 + $1[2] } / count
        ]

        var normal = [0.0, 0.0, 0.0]
        for i in stride(from: startIndex, to: endIndex - 2, by: 3) {
            let ia = Int(u32(indicesStart + i * 4))
            let ib = Int(u32(indicesStart + (i + 1) * 4))
            let ic = Int(u32(indicesStart + (i + 2) * 4))
            guard ia < vertexCount, ib < vertexCount, ic < vertexCount else { continue }
            let a = [Double(f32(positionsStart + ia * 12)), Double(f32(positionsStart + ia * 12 + 4)), Double(f32(positionsStart + ia * 12 + 8))]
            let b = [Double(f32(positionsStart + ib * 12)), Double(f32(positionsStart + ib * 12 + 4)), Double(f32(positionsStart + ib * 12 + 8))]
            let c = [Double(f32(positionsStart + ic * 12)), Double(f32(positionsStart + ic * 12 + 4)), Double(f32(positionsStart + ic * 12 + 8))]
            let u = [b[0] - a[0], b[1] - a[1], b[2] - a[2]]
            let v = [c[0] - a[0], c[1] - a[1], c[2] - a[2]]
            normal[0] += u[1] * v[2] - u[2] * v[1]
            normal[1] += u[2] * v[0] - u[0] * v[2]
            normal[2] += u[0] * v[1] - u[1] * v[0]
        }
        let normalLength = sqrt(normal[0] * normal[0] + normal[1] * normal[1] + normal[2] * normal[2])
        guard normalLength > 1e-12 else { return nil }
        normal = normal.map { $0 / normalLength }

        var distances: [Double] = []
        distances.reserveCapacity(points.count)
        for point in points {
            let dx = point[0] - centroid[0]
            let dy = point[1] - centroid[1]
            let dz = point[2] - centroid[2]
            distances.append(dx * normal[0] + dy * normal[1] + dz * normal[2])
        }
        guard let minimum = distances.min(), let maximum = distances.max() else { return nil }
        let flatness = maximum - minimum
        let profile = distances.map(abs).max() ?? 0
        let rms = sqrt(distances.reduce(0) { $0 + $1 * $1 } / Double(distances.count))

        var axisB = [1.0, 0.0, 0.0]
        if let first = points.first {
            for point in points.dropFirst() {
                let edge = [point[0] - first[0], point[1] - first[1], point[2] - first[2]]
                let projection = edge[0] * normal[0] + edge[1] * normal[1] + edge[2] * normal[2]
                var candidate = [
                    edge[0] - normal[0] * projection,
                    edge[1] - normal[1] * projection,
                    edge[2] - normal[2] * projection
                ]
                let length = sqrt(candidate.reduce(0) { $0 + $1 * $1 })
                if length > 1e-9 {
                    candidate = candidate.map { $0 / length }
                    axisB = candidate
                    break
                }
            }
        }
        let axisC = [
            normal[1] * axisB[2] - normal[2] * axisB[1],
            normal[2] * axisB[0] - normal[0] * axisB[2],
            normal[0] * axisB[1] - normal[1] * axisB[0]
        ]

        return SurfaceGDTResult(
            flatness: flatness,
            profile: profile,
            rms: rms,
            vertexCount: points.count,
            centroid: centroid,
            normal: normal,
            axisB: axisB,
            axisC: axisC,
            tolerance: tolerance,
            faceType: faceType
        )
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
                    self.selectedFaceNodeID = nodeID
                    self.selectedFaceIndex = faceIndex
                    self.surfaceGDTResult = nil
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
