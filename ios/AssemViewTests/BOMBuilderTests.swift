import XCTest
@testable import AssemView

final class BOMBuilderTests: XCTestCase {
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

    func testGroupsSameNameUnderSameParent() {
        let roots = [
            assembly("root", "Model", children: [
                assembly("a", "A", children: [
                    part("a1", "BOLT"),
                    part("a2", "BOLT")
                ])
            ])
        ]
        let rows = BOMBuilder.rows(from: roots)
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows[0].name, "BOLT")
        XCTAssertEqual(rows[0].quantity, 2)
        XCTAssertEqual(rows[0].parent, "A")
    }

    func testSeparatesSameNameUnderDifferentParents() {
        let roots = [
            assembly("root", "Model", children: [
                assembly("a", "A", children: [part("a1", "NUT")]),
                assembly("b", "B", children: [part("b1", "NUT")])
            ])
        ]
        let rows = BOMBuilder.rows(from: roots)
        XCTAssertEqual(rows.count, 2)
        XCTAssertEqual(Set(rows.map(\.parent)), ["A", "B"])
    }

    func testRootLevelPartUsesPlaceholderParent() {
        let roots = [assembly("root", "Model", children: [part("p", "PLATE")])]
        let rows = BOMBuilder.rows(from: roots)
        XCTAssertEqual(rows.first?.parent, "Model")
    }

    func testCountsPartsAndAssemblies() {
        let roots = [
            assembly("root", "Model", children: [
                assembly("a", "A", children: [part("a1", "BOLT")]),
                part("p", "PLATE")
            ])
        ]
        let counts = BOMBuilder.counts(from: roots)
        XCTAssertEqual(counts.parts, 2)
        XCTAssertEqual(counts.assemblies, 2)
    }
}
