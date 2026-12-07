import XCTest
@testable import AssemView

final class PrivacyManifestTests: XCTestCase {
    func testManifestDeclaresUserDefaultsAccessReason() throws {
        let url = try XCTUnwrap(
            Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"),
            "PrivacyInfo.xcprivacy must be copied into the app bundle"
        )
        let data = try Data(contentsOf: url)
        let plist = try XCTUnwrap(
            try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        )
        let accessTypes = try XCTUnwrap(plist["NSPrivacyAccessedAPITypes"] as? [[String: Any]])

        let userDefaults = try XCTUnwrap(
            accessTypes.first {
                $0["NSPrivacyAccessedAPIType"] as? String == "NSPrivacyAccessedAPICategoryUserDefaults"
            },
            "UserDefaults is used by LegacyDataCleanup and must be declared"
        )
        let reasons = try XCTUnwrap(userDefaults["NSPrivacyAccessedAPITypeReasons"] as? [String])
        XCTAssertTrue(reasons.contains("CA92.1"))
    }

    func testAboutLicenseDocumentsAreBundled() throws {
        let resources = [
            "PRIVACY",
            "OPEN-SOURCE-NOTICES",
            "ASSEMVIEW-LICENSE",
            "OCCT-LGPL-2.1",
            "OCCT-LGPL-EXCEPTION",
            "THREE-LICENSE",
        ]
        for resource in resources {
            let url = try XCTUnwrap(
                Bundle.main.url(forResource: resource, withExtension: "txt"),
                "\(resource).txt must be copied into the app bundle"
            )
            XCTAssertFalse(try Data(contentsOf: url).isEmpty)
        }
    }

    func testAllSupportedLocalizationsAreDeclared() throws {
        let localizations = try XCTUnwrap(
            Bundle.main.object(forInfoDictionaryKey: "CFBundleLocalizations") as? [String]
        )
        XCTAssertEqual(
            Set(localizations),
            Set(["en", "zh-Hans", "zh-Hant", "fr", "de", "es", "ja"])
        )
    }
}
