import XCTest
@testable import AssemView

final class EdgeDataTests: XCTestCase {
    func testBundledSampleEdgesHavePickablePolylines() throws {
        let sample = try XCTUnwrap(
            Bundle.main.url(forResource: "as1_pe_203", withExtension: "stp"),
            "The sample STEP file must be bundled"
        )
        let client = KernelClient()
        let treeJSON = try XCTUnwrap(client.open(path: sample.path, sequence: 1))
        let tree = try XCTUnwrap(
            JSONSerialization.jsonObject(with: Data(treeJSON.utf8)) as? [String: Any]
        )
        let nodeID = try XCTUnwrap(firstPartID(in: tree))

        let edgeJSON = try client.edgesJSON(nodeID: nodeID)
        let root = try XCTUnwrap(
            JSONSerialization.jsonObject(with: Data(edgeJSON.utf8)) as? [String: Any]
        )
        let edges = try XCTUnwrap(root["edges"] as? [[String: Any]])
        XCTAssertFalse(edges.isEmpty)

        var denseCurvedEdges = 0
        for edge in edges {
            let points = try XCTUnwrap(edge["points"] as? [[Double]])
            XCTAssertGreaterThanOrEqual(points.count, 2)

            let uniquePoints = Set(points.map { point in
                point.map { String(format: "%.9f", $0) }.joined(separator: ",")
            })
            XCTAssertGreaterThan(uniquePoints.count, 1, "An edge polyline must contain two distinct points")

            if points.count > 2 {
                denseCurvedEdges += 1
            }
        }
        XCTAssertGreaterThan(denseCurvedEdges, 0, "The sample should exercise curved-edge sampling")
    }

    private func firstPartID(in node: [String: Any]) -> String? {
        if node["kind"] as? String == "part", let id = node["id"] as? String {
            return id
        }
        for child in node["children"] as? [[String: Any]] ?? [] {
            if let id = firstPartID(in: child) {
                return id
            }
        }
        return nil
    }
}
