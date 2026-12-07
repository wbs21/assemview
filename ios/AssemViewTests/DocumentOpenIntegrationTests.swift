import XCTest
@testable import AssemView

@MainActor
final class DocumentOpenIntegrationTests: XCTestCase {
    func testBundledSTEPLoadsThroughDocumentSession() async throws {
        let model = AppModel()
        let url = try XCTUnwrap(
            Bundle.main.url(forResource: "as1_pe_203", withExtension: "stp"),
            "The sample STEP file must be bundled for integration testing"
        )

        model.open(url: url)

        let deadline = Date().addingTimeInterval(45)
        while Date() < deadline {
            if !model.isLoading && !model.roots.isEmpty {
                break
            }
            try await Task.sleep(for: .milliseconds(100))
        }

        XCTAssertFalse(model.isLoading)
        XCTAssertFalse(model.isDemo)
        XCTAssertEqual(model.roots.first?.id, "root")
        XCTAssertNotNil(model.firstPart())
        XCTAssertEqual(model.status, L10n.text("Model loaded"))
    }
}
