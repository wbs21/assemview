import XCTest
@testable import AssemView

@MainActor
final class MeasurementStoreTests: XCTestCase {
    func testHistoryIsNewestFirstAndCapped() {
        let store = MeasurementStore()
        for index in 0..<105 {
            store.apply(Measurement(value: Double(index), unit: "mm", exact: true))
            XCTAssertNotNil(store.saveCurrentMeasurement(named: "M\(index)"))
        }

        XCTAssertEqual(store.history.count, 100)
        XCTAssertEqual(store.history.first?.value, 104)
        XCTAssertEqual(store.history.last?.value, 5)
    }

    func testPendingMeasurementIsNotRecorded() {
        let store = MeasurementStore()
        store.apply(Measurement(value: 5, unit: "mm", exact: false))

        XCTAssertNotNil(store.measurement)
        XCTAssertTrue(store.history.isEmpty)
    }

    func testStopMeasuringDismissesDraft() {
        let store = MeasurementStore()
        store.toggleMeasuring()
        store.apply(Measurement(value: 5, unit: "mm", exact: false))

        store.stopMeasuring()

        XCTAssertFalse(store.isMeasuring)
        XCTAssertNil(store.measurement)
    }

    func testSavingSameDraftTwiceCreatesTwoNamedRecords() {
        let store = MeasurementStore()
        store.apply(Measurement(
            value: 5,
            unit: "mm",
            exact: false,
            sourceID: "distance-draft"
        ))

        XCTAssertNotNil(store.saveCurrentMeasurement(named: "First"))
        store.apply(Measurement(
            value: 9,
            unit: "mm",
            exact: false,
            sourceID: "distance-draft"
        ))
        XCTAssertNotNil(store.saveCurrentMeasurement(named: "Second"))

        XCTAssertEqual(store.history.count, 2)
        XCTAssertEqual(store.history.map(\.title), ["Second", "First"])
    }

    func testMeasurementLogRoundTrip() throws {
        let store = MeasurementStore()
        store.apply(Measurement(
            value: 12.5,
            unit: "mm",
            exact: true,
            sourceID: "distance-draft"
        ))
        XCTAssertNotNil(store.saveCurrentMeasurement(named: "Shaft length"))
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("log")
        defer { try? FileManager.default.removeItem(at: url) }

        XCTAssertTrue(MeasurementLogStore.save(store.history, to: url))
        let loaded = MeasurementLogStore.load(from: url)

        XCTAssertEqual(loaded.count, 1)
        XCTAssertEqual(loaded.first?.title, "Shaft length")
        XCTAssertEqual(loaded.first?.value, 12.5)
    }

    func testLegacyMeasurementLogRecordDecodesWithoutNameOrDate() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("log")
        defer { try? FileManager.default.removeItem(at: url) }
        let legacy = #"{"exact":true,"id":"legacy","mode":"distance","unit":"mm","value":7.5}"#
        try Data((legacy + "\n").utf8).write(to: url)

        let loaded = MeasurementLogStore.load(from: url)

        XCTAssertEqual(loaded.count, 1)
        XCTAssertEqual(loaded.first?.title, L10n.text("Distance"))
        XCTAssertEqual(loaded.first?.createdAt, .distantPast)
    }

    func testMeasurementLogSaveWithoutDocumentFails() {
        XCTAssertFalse(MeasurementLogStore.save([], to: nil))
    }

    func testDraftUpdatesDoNotWriteHistoryAutomatically() {
        let store = MeasurementStore()
        store.apply(Measurement(value: 5, unit: "mm", exact: false, sourceID: "distance-1"))
        store.apply(Measurement(value: 9.5, unit: "mm", exact: true, sourceID: "distance-1"))

        XCTAssertTrue(store.history.isEmpty)
        XCTAssertEqual(store.measurement?.value, 9.5)
    }

    func testEdgeMeasurementIsADraftUntilSaved() {
        let store = MeasurementStore()
        store.apply(edgeLength: 42)

        XCTAssertEqual(store.edgeInfo, EdgeInfo(length: 42))
        XCTAssertEqual(store.measurement?.mode, .edge)
        XCTAssertTrue(store.history.isEmpty)

        XCTAssertNotNil(store.saveCurrentMeasurement(named: "Edge 42"))
        XCTAssertEqual(store.history.first?.mode, .edge)
        XCTAssertEqual(store.history.first?.value, 42)
    }

    func testFaceMeasurementIsADraftUntilSaved() {
        let store = MeasurementStore()
        store.apply(face: FaceInfo(
            type: "plane",
            area: 123.5,
            radius: nil,
            diameter: nil,
            secondaryRadius: nil
        ))

        XCTAssertEqual(store.measurement?.mode, .face)
        XCTAssertEqual(store.measurement?.value, 123.5)
        XCTAssertTrue(store.history.isEmpty)

        XCTAssertNotNil(store.saveCurrentMeasurement(named: "Top face"))
        XCTAssertEqual(store.history.first?.mode, .face)
    }

    func testClearResetsStateAndHistory() {
        let store = MeasurementStore()
        store.apply(face: FaceInfo(type: "plane", area: 10, radius: nil, diameter: nil, secondaryRadius: nil))
        store.apply(Measurement(value: 1, unit: "mm", exact: true))

        store.clear()

        XCTAssertNil(store.measurement)
        XCTAssertNil(store.faceInfo)
        XCTAssertNil(store.edgeInfo)
        XCTAssertTrue(store.history.isEmpty)
    }

    func testSelectingHistoryRecordRestoresPresentation() {
        let store = MeasurementStore()
        let angle = MeasurementRecord(
            id: "angle",
            mode: .angle,
            value: 1,
            unit: "mm",
            angle: 45,
            exact: true
        )
        let edge = MeasurementRecord(
            id: "edge",
            mode: .edge,
            value: 12,
            unit: "mm",
            angle: nil,
            exact: true
        )

        store.selectHistoryRecord(angle)
        XCTAssertEqual(store.measurement?.angle, 45)
        XCTAssertNil(store.edgeInfo)

        store.selectHistoryRecord(edge)
        XCTAssertEqual(store.edgeInfo?.length, 12)
        XCTAssertEqual(store.measurement?.mode, .edge)
        XCTAssertEqual(store.measurement?.value, 12)
    }
}
