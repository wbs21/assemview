import Foundation
import Observation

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

    func setMode(_ mode: MeasurementMode) {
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

    func remove(_ record: MeasurementRecord) {
        history.removeAll { $0.id == record.id }
    }

    func apply(_ measurement: Measurement, remember: Bool) {
        self.measurement = measurement
        faceInfo = nil
        edgeInfo = nil
        if remember {
            record(measurement)
        }
    }

    func apply(face: FaceInfo) {
        faceInfo = face
        measurement = nil
        edgeInfo = nil
    }

    func apply(edgeLength: Double) {
        let value = Measurement(value: edgeLength, unit: "mm", exact: true, mode: .edge)
        edgeInfo = EdgeInfo(length: edgeLength)
        measurement = nil
        faceInfo = nil
        record(value)
    }

    func selectHistoryRecord(_ record: MeasurementRecord) {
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

    private func record(_ measurement: Measurement) {
        let record = MeasurementRecord(
            id: UUID().uuidString,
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
    }
}
