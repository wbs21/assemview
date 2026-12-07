import XCTest
@testable import AssemView

final class KernelXBFTests: XCTestCase {
    func testXBFRoundTripPreservesTree() throws {
        let sample = try XCTUnwrap(
            Bundle.main.url(forResource: "as1_pe_203", withExtension: "stp"),
            "The sample STEP file must be bundled"
        )
        let xbf = FileManager.default.temporaryDirectory
            .appendingPathComponent("assemview-test-\(UUID().uuidString).xbf")
        defer {
            if FileManager.default.fileExists(atPath: xbf.path) {
                try? FileManager.default.removeItem(at: xbf)
            }
        }

        var firstClient: KernelClient? = KernelClient()
        let stepTree = try XCTUnwrap(firstClient?.open(path: sample.path, sequence: 1))
        try firstClient?.meshAll()
        try firstClient?.saveXBF(to: xbf)
        firstClient = nil

        XCTAssertTrue(FileManager.default.fileExists(atPath: xbf.path))
        XCTAssertGreaterThan(
            (try? FileManager.default.attributesOfItem(atPath: xbf.path)[.size] as? NSNumber)?.intValue ?? 0,
            1024
        )

        let secondClient = KernelClient()
        let xbfTree = try XCTUnwrap(secondClient.openXBF(path: xbf.path, sequence: 1))
        XCTAssertTrue(stepTree.contains("\"root\""))
        XCTAssertTrue(xbfTree.contains("\"root\""))
        XCTAssertTrue(xbfTree.contains("\"part\""))
    }
}
