import XCTest
@testable import AssemView

final class ViewerCommandTests: XCTestCase {
    func testGhostCommandPayload() {
        let payload = ViewerCommand.setPartGhost(id: "part/1", enabled: true).payload
        XCTAssertEqual(payload["command"] as? String, "setPartGhost")
        XCTAssertEqual(payload["args"] as? [AnyHashable], ["part/1", true])
    }

    func testPartEdgesCommandPayload() {
        let payload = ViewerCommand.setPartEdges(id: "part/1", json: "{\"edges\":[]}").payload
        XCTAssertEqual(payload["command"] as? String, "setPartEdges")
        XCTAssertEqual(payload["args"] as? [AnyHashable], ["part/1", "{\"edges\":[]}"])
    }

    func testSnapModeCommandPayload() {
        let payload = ViewerCommand.setSnapMode("midpoint").payload
        XCTAssertEqual(payload["command"] as? String, "setSnapMode")
        XCTAssertEqual(payload["args"] as? [AnyHashable], ["midpoint"])
    }

    func testBeginDistanceMeasurementCommandPayload() {
        let payload = ViewerCommand.beginDistanceMeasurement.payload
        XCTAssertEqual(payload["command"] as? String, "beginDistanceMeasurement")
        XCTAssertEqual(payload["args"] as? [AnyHashable], [])
    }

    func testSelectionMeasurementResultCommandPayload() {
        let payload = ViewerCommand.setSelectionMeasurementResult("Length: 42.00 mm").payload
        XCTAssertEqual(payload["command"] as? String, "setSelectionMeasurementResult")
        XCTAssertEqual(payload["args"] as? [AnyHashable], ["Length: 42.00 mm"])
    }

    func testSectionCommandPayload() {
        let payload = ViewerCommand.setSection(
            enabled: true,
            axis: "z",
            offset: 0.25,
            flipped: false,
            rebuildCaps: false
        ).payload
        XCTAssertEqual(payload["command"] as? String, "setSection")
        XCTAssertEqual(payload["args"] as? [AnyHashable], [true, "z", 0.25, false, false])
    }
}

@MainActor
final class ReportServiceTests: XCTestCase {
    func testEmptyReportFails() {
        let result = ReportService.exportPDF(records: [], documentName: "empty.stp", roots: [])
        guard case .failure = result else {
            return XCTFail("Expected empty report to fail")
        }
    }
}
