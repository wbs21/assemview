import XCTest
@testable import AssemView

@MainActor
final class MeasurementStoreTests: XCTestCase {
    func testHistoryIsNewestFirstAndCapped() {
        let store = MeasurementStore()
        for index in 0..<105 {
            store.apply(
                Measurement(value: Double(index), unit: "mm", exact: true),
                remember: true
            )
        }

        XCTAssertEqual(store.history.count, 100)
        XCTAssertEqual(store.history.first?.value, 104)
        XCTAssertEqual(store.history.last?.value, 5)
    }

    func testPendingMeasurementIsNotRecorded() {
        let store = MeasurementStore()
        store.apply(Measurement(value: 5, unit: "mm", exact: false), remember: false)

        XCTAssertNotNil(store.measurement)
        XCTAssertTrue(store.history.isEmpty)
    }

    func testEdgeMeasurementUsesEdgeStateAndHistory() {
        let store = MeasurementStore()
        store.apply(edgeLength: 42)

        XCTAssertEqual(store.edgeInfo, EdgeInfo(length: 42))
        XCTAssertNil(store.measurement)
        XCTAssertEqual(store.history.first?.mode, .edge)
        XCTAssertEqual(store.history.first?.value, 42)
    }

    func testClearResetsStateAndHistory() {
        let store = MeasurementStore()
        store.apply(face: FaceInfo(type: "plane", area: 10, radius: nil, diameter: nil, secondaryRadius: nil))
        store.apply(Measurement(value: 1, unit: "mm", exact: true), remember: true)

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
        XCTAssertNil(store.measurement)
    }
}
