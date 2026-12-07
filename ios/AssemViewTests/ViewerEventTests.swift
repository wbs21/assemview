import XCTest
@testable import AssemView

final class ViewerEventTests: XCTestCase {
    func testReadyDecodesTree() {
        let message: [String: Any] = [
            "type": "ready",
            "demo": true,
            "tree": [
                "id": "root",
                "name": "Demo",
                "kind": "assembly",
                "children": [
                    ["id": "root/0", "name": "Part", "kind": "part"]
                ]
            ]
        ]

        guard case let .ready(demo, tree) = ViewerEvent(message) else {
            return XCTFail("Expected ready event")
        }
        XCTAssertTrue(demo)
        XCTAssertEqual(tree?.id, "root")
        XCTAssertEqual(tree?.children?.first?.name, "Part")
    }

    func testSelectionWithNullID() {
        guard case let .selection(id) = ViewerEvent(["type": "selection", "id": NSNull()]) else {
            return XCTFail("Expected selection event")
        }
        XCTAssertNil(id)
    }

    func testMeasurementModeAndPending() {
        let message: [String: Any] = [
            "type": "measurement",
            "value": 12.5,
            "unit": "mm",
            "exact": true,
            "mode": "angle",
            "angle": 45,
            "pending": true,
            "id": "distance-7"
        ]

        guard case let .measurement(id, value, unit, exact, angle, mode, pending) = ViewerEvent(message) else {
            return XCTFail("Expected measurement event")
        }
        XCTAssertEqual(id, "distance-7")
        XCTAssertEqual(value, 12.5)
        XCTAssertEqual(unit, "mm")
        XCTAssertTrue(exact)
        XCTAssertEqual(angle, 45)
        XCTAssertEqual(mode, .angle)
        XCTAssertTrue(pending)
    }

    func testInspectRequest() {
        let message: [String: Any] = [
            "type": "inspectRequest",
            "a": ["nodeId": "root/0", "faceIndex": 3]
        ]

        guard case let .inspect(target) = ViewerEvent(message) else {
            return XCTFail("Expected inspect event")
        }
        XCTAssertEqual(target, FaceTarget(nodeID: "root/0", faceIndex: 3))
    }

    func testEdgeMeasureRequest() {
        let message: [String: Any] = [
            "type": "edgeMeasureRequest",
            "a": ["nodeId": "root/0", "edgeIndex": 7]
        ]

        guard case let .edgeMeasure(target, edgeIndex) = ViewerEvent(message) else {
            return XCTFail("Expected edge measure event")
        }
        XCTAssertEqual(target.nodeID, "root/0")
        XCTAssertEqual(edgeIndex, 7)
    }

    func testEntityMeasureRequest() {
        let message: [String: Any] = [
            "type": "entityMeasureRequest",
            "id": "angle-3",
            "mode": "angle",
            "a": ["nodeId": "root/0", "kind": "face", "index": 1],
            "b": ["nodeId": "root/0", "kind": "edge", "index": 2]
        ]

        guard case let .entityMeasure(a, b, mode, id) = ViewerEvent(message) else {
            return XCTFail("Expected entity measure event")
        }
        XCTAssertEqual(id, "angle-3")
        XCTAssertEqual(a, EntityTarget(nodeID: "root/0", kind: 1, index: 1))
        XCTAssertEqual(b, EntityTarget(nodeID: "root/0", kind: 2, index: 2))
        XCTAssertEqual(mode, .angle)
    }

    func testMeasureRequestDefaultsMissingFaceToNegativeOne() {
        let message: [String: Any] = [
            "type": "measureRequest",
            "id": "distance-8",
            "a": ["nodeId": "root/0"],
            "b": ["nodeId": "root/1", "faceIndex": 4]
        ]

        guard case let .measure(a, b, mode, id) = ViewerEvent(message) else {
            return XCTFail("Expected measure event")
        }
        XCTAssertEqual(id, "distance-8")
        XCTAssertEqual(a.faceIndex, -1)
        XCTAssertEqual(b.faceIndex, 4)
        XCTAssertNil(mode)
    }

    func testMalformedMessagesAreIgnored() {
        XCTAssertNil(ViewerEvent(["type": "measurement"]))
        XCTAssertNil(ViewerEvent(["type": "unknown"]))
        XCTAssertNil(ViewerEvent([:]))
    }
}
