import Foundation
import Observation
import CryptoKit

/// Owns measurement presentation state and history.
///
/// The store is deliberately free of OCCT and WebView dependencies so its
/// behaviour can be unit tested in isolation.
@MainActor
@Observable
final class MeasurementStore {
    var measurement: Measurement?
    var faceInfo: FaceInfo?
    var edgeInfo: EdgeInfo?
    var history: [MeasurementRecord] = []
    var isMeasuring = false
    var mode: MeasurementMode = .distance

    private let historyLimit = 100

    func toggleMeasuring() {
        isMeasuring.toggle()
        if !isMeasuring {
            dismiss()
        }
    }

    func stopMeasuring() {
        isMeasuring = false
        dismiss()
    }

    func setMode(_ mode: MeasurementMode) {
        if self.mode != mode {
            dismiss()
        }
        self.mode = mode
    }

    func dismiss() {
        measurement = nil
        faceInfo = nil
        edgeInfo = nil
    }

    func clear() {
        dismiss()
        history.removeAll()
    }

    func resetPresentation() {
        dismiss()
    }

    func replaceHistory(_ records: [MeasurementRecord]) {
        // The log is rewritten in display order (newest first), so preserve it
        // verbatim rather than relying on same-second timestamps for ordering.
        history = records
        if history.count > historyLimit {
            history.removeLast(history.count - historyLimit)
        }
    }

    func remove(_ record: MeasurementRecord) {
        history.removeAll { $0.id == record.id }
    }

    func apply(_ measurement: Measurement) {
        self.measurement = measurement
        faceInfo = nil
        edgeInfo = nil
    }

    @discardableResult
    func saveCurrentMeasurement(named name: String) -> MeasurementRecord? {
        guard let measurement else { return nil }
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return nil }

        let record = MeasurementRecord(
            id: UUID().uuidString,
            name: trimmedName,
            mode: measurement.mode,
            value: measurement.value,
            unit: measurement.unit,
            angle: measurement.angle,
            exact: measurement.displayExact
        )
        history.insert(record, at: 0)
        if history.count > historyLimit {
            history.removeLast(history.count - historyLimit)
        }
        return record
    }

    func apply(face: FaceInfo) {
        faceInfo = face
        measurement = Measurement(
            value: face.area,
            unit: "mm²",
            exact: true,
            mode: .face
        )
        edgeInfo = nil
    }

    func apply(edgeLength: Double) {
        let value = Measurement(value: edgeLength, unit: "mm", exact: true, mode: .edge)
        edgeInfo = EdgeInfo(length: edgeLength)
        measurement = value
        faceInfo = nil
    }

    func selectHistoryRecord(_ record: MeasurementRecord) {
        faceInfo = nil
        switch record.mode {
        case .edge:
            edgeInfo = EdgeInfo(length: record.value)
            measurement = Measurement(
                value: record.value,
                unit: record.unit,
                exact: record.exact,
                mode: .edge,
                sourceID: record.id
            )
        default:
            measurement = Measurement(
                value: record.value,
                unit: record.unit,
                exact: record.exact,
                angle: record.angle,
                mode: record.mode,
                sourceID: record.id
            )
            edgeInfo = nil
        }
    }

}

/// Stores one line-delimited JSON record per saved measurement. The log is
/// keyed to the source model URL so cancelling the on-screen measurement never
/// loses records that were already named and saved.
enum MeasurementLogStore {
    static func logURL(fileName: String?, fingerprint: String) -> URL? {
        guard !fingerprint.isEmpty else { return nil }
        guard let support = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else { return nil }
        let directory = support
            .appendingPathComponent("AssemView", isDirectory: true)
            .appendingPathComponent("MeasurementLogs", isDirectory: true)
        let baseName = ((fileName ?? "model") as NSString).deletingPathExtension
            .replacingOccurrences(of: "/", with: "-")
        return directory.appendingPathComponent("\(baseName)-\(fingerprint.prefix(12)).log")
    }

    /// Legacy path-based location, used only to migrate logs created before
    /// document identity switched to a content fingerprint.
    static func legacyLogURL(for documentURL: URL) -> URL? {
        guard let support = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else { return nil }
        let directory = support
            .appendingPathComponent("AssemView", isDirectory: true)
            .appendingPathComponent("MeasurementLogs", isDirectory: true)
        let path = documentURL.standardizedFileURL.path
        let digest = SHA256.hash(data: Data(path.utf8))
            .map { String(format: "%02x", $0) }
            .joined()
            .prefix(12)
        let baseName = documentURL.deletingPathExtension().lastPathComponent
            .replacingOccurrences(of: "/", with: "-")
        return directory.appendingPathComponent("\(baseName)-\(digest).log")
    }

    static func load(from url: URL?) -> [MeasurementRecord] {
        guard let url,
              let contents = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return contents
            .split(whereSeparator: \.isNewline)
            .compactMap { line in
                try? decoder.decode(MeasurementRecord.self, from: Data(line.utf8))
            }
    }

    @discardableResult
    static func save(_ records: [MeasurementRecord], to url: URL?) -> Bool {
        guard let url else { return false }
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = [.sortedKeys]
            let lines = try records.map { record -> String in
                let data = try encoder.encode(record)
                return String(decoding: data, as: UTF8.self)
            }
            let contents = lines.isEmpty ? "" : lines.joined(separator: "\n") + "\n"
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try Data(contents.utf8).write(to: url, options: .atomic)
            return true
        } catch {
            NSLog("[AssemView] measurement log write failed: %@", error.localizedDescription)
            return false
        }
    }
}
