import XCTest
@testable import AssemView

@MainActor
final class AppModelStateTests: XCTestCase {
    private func part(_ id: String, _ name: String) -> AssemblyNode {
        AssemblyNode(
            id: id,
            name: name,
            kind: "part",
            children: nil,
            color: nil,
            bounds: nil,
            material: nil,
            density: nil,
            volume: nil,
            mass: nil
        )
    }

    private func assembly(_ id: String, _ name: String, children: [AssemblyNode]) -> AssemblyNode {
        AssemblyNode(
            id: id,
            name: name,
            kind: "assembly",
            children: children,
            color: nil,
            bounds: nil,
            material: nil,
            density: nil,
            volume: nil,
            mass: nil
        )
    }

    private func makeModel() -> (AppModel, AssemblyNode) {
        let model = AppModel()
        let root = assembly("root", "Model", children: [
            part("p1", "Bolt"),
            part("p2", "Nut")
        ])
        model.roots = [root]
        model.index(root)
        return (model, root)
    }

    func testVisibilityCascadesToAssemblyChildren() {
        let (model, root) = makeModel()

        model.toggleVisibility(root)
        XCTAssertTrue(model.isHidden(root))
        XCTAssertTrue(model.isHidden(model.node(id: "p1")!))

        model.toggleVisibility(root)
        XCTAssertFalse(model.isHidden(root))
        XCTAssertFalse(model.isHidden(model.node(id: "p2")!))
    }

    func testGhostCascadesAndRestores() {
        let (model, root) = makeModel()

        model.toggleGhost(root)
        XCTAssertTrue(model.isGhosted(root))
        XCTAssertEqual(model.ghosted, ["p1", "p2"])

        model.toggleGhost(root)
        XCTAssertFalse(model.isGhosted(root))
        XCTAssertTrue(model.ghosted.isEmpty)
    }

    func testIsolateSelectionHidesEverythingElse() {
        let (model, _) = makeModel()
        let selected = model.node(id: "p1")!
        model.select(selected)

        model.isolateSelection()

        XCTAssertFalse(model.isHidden(selected))
        XCTAssertTrue(model.isHidden(model.node(id: "p2")!))
        XCTAssertTrue(model.isHidden(model.node(id: "root")!))
    }

    func testIsolateSelectionTogglesOffAndRestoresPreviousVisibility() {
        let (model, _) = makeModel()
        let selected = model.node(id: "p1")!
        let previouslyHidden = model.node(id: "p2")!
        model.toggleVisibility(previouslyHidden)
        model.select(selected)

        model.isolateSelection()
        XCTAssertTrue(model.isIsolated(selected))
        XCTAssertTrue(model.isHidden(model.node(id: "root")!))

        model.isolateSelection()
        XCTAssertFalse(model.isIsolated(selected))
        XCTAssertFalse(model.isHidden(selected))
        XCTAssertFalse(model.isHidden(model.node(id: "root")!))
        XCTAssertTrue(model.isHidden(previouslyHidden))
    }

    func testSectionAxisChangeRecentersOffset() {
        let model = AppModel()
        model.setSectionEnabled(true)
        model.setSectionOffset(0.32)
        model.setSectionAxis(.x)

        model.setSectionAxis(.y)
        XCTAssertEqual(model.sectionAxis, .y)
        XCTAssertEqual(model.sectionOffset, 0.5, accuracy: 0.0001)

        model.setSectionOffset(0.25)
        model.setSectionAxis(.y)
        XCTAssertEqual(model.sectionOffset, 0.25, accuracy: 0.0001)
    }

    func testEnablingSectionDisablesExplode() {
        let model = AppModel()
        model.setExplode(1)

        model.setSectionEnabled(true)

        XCTAssertTrue(model.isSectionEnabled)
        XCTAssertEqual(model.explode, 0, accuracy: 0.0001)
    }

    func testEnablingExplodeDisablesSection() {
        let model = AppModel()
        model.setSectionEnabled(true)

        model.toggleExplode()

        XCTAssertFalse(model.isSectionEnabled)
        XCTAssertEqual(model.explode, 1, accuracy: 0.0001)
    }

    func testChangingExplodeScaleDisablesSection() {
        let model = AppModel()
        model.setSectionEnabled(true)

        model.setExplode(0.35)

        XCTAssertFalse(model.isSectionEnabled)
        XCTAssertEqual(model.explode, 0.35, accuracy: 0.0001)
    }

    func testMeasurementEventUpdatesStore() {
        let (model, _) = makeModel()

        model.handle([
            "type": "measurement",
            "value": 8.25,
            "unit": "mm",
            "exact": true,
            "mode": "distance"
        ])

        XCTAssertEqual(model.measurement?.value, 8.25)
        XCTAssertTrue(model.measurementHistory.isEmpty)

        XCTAssertTrue(model.saveCurrentMeasurement(named: "Housing width"))
        XCTAssertEqual(model.measurementHistory.count, 1)
        XCTAssertEqual(model.measurementHistory.first?.title, "Housing width")
    }

    func testMeasurementModeProxyFollowsStore() {
        let (model, _) = makeModel()

        model.setMeasurementMode(.angle)
        XCTAssertEqual(model.measurementMode, .angle)

        model.toggleMeasure()
        XCTAssertTrue(model.isMeasuring)
        model.toggleMeasure()
        XCTAssertFalse(model.isMeasuring)
    }

    func testReadyEventBuildsTreeOnce() {
        let model = AppModel()
        model.handle([
            "type": "ready",
            "demo": true,
            "tree": [
                "id": "root",
                "name": "Demo",
                "kind": "assembly",
                "children": [["id": "p", "name": "Part", "kind": "part"]]
            ]
        ])

        XCTAssertEqual(model.roots.first?.id, "root")
        XCTAssertEqual(model.node(id: "p")?.name, "Part")
        XCTAssertTrue(model.isDemo)
    }
}
