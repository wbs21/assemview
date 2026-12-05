import XCTest
@testable import AssemView

final class ViewerCommandTests: XCTestCase {
    func testGhostCommandPayload() {
        let payload = ViewerCommand.setPartGhost(id: "part/1", enabled: true).payload
        XCTAssertEqual(payload["command"] as? String, "setPartGhost")
        XCTAssertEqual(payload["args"] as? [AnyHashable], ["part/1", true])
    }

    func testSectionCommandPayload() {
        let payload = ViewerCommand.setSection(
            enabled: true,
            axis: "z",
            offset: 0.25,
            flipped: false
        ).payload
        XCTAssertEqual(payload["command"] as? String, "setSection")
        XCTAssertEqual(payload["args"] as? [AnyHashable], [true, "z", 0.25, false])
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
