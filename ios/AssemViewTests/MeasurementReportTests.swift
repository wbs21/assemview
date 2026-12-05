import XCTest
import CoreGraphics
@testable import AssemView

@MainActor
final class MeasurementReportTests: XCTestCase {
    func testBOMOverflowCreatesAdditionalPages() {
        let records = [
            MeasurementRecord(
                id: "m1",
                mode: .distance,
                value: 10,
                unit: "mm",
                angle: nil,
                exact: true
            )
        ]
        let bom = (0..<80).map { index in
            BOMRow(name: "PART-\(index)", quantity: 1, parent: "Assembly")
        }

        guard let data = MeasurementReport.makePDF(
            records: records,
            documentName: "assembly.stp",
            modelInfo: ModelReportInfo(partCount: 80, assemblyCount: 1),
            bom: bom
        ) else {
            return XCTFail("Expected PDF data")
        }

        guard let provider = CGDataProvider(data: data as CFData),
              let document = CGPDFDocument(provider) else {
            return XCTFail("Expected readable PDF")
        }
        XCTAssertGreaterThanOrEqual(document.numberOfPages, 2)
    }

    func testEmptyRecordsProduceNoPDF() {
        XCTAssertNil(MeasurementReport.makePDF(records: [], documentName: "empty.stp"))
    }
}
