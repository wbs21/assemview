import Foundation

enum LegacyDataCleanup {
    private static let markerKey = "assemview.legacyCleanup.version"
    private static let currentVersion = 1

    private static let legacyKeys = [
        "referencePresets",
        "materialEntries",
        "materialOverrides",
        "bomQuantityOverrides",
        "reportTemplates",
        "reportLogoFileName",
        "reportLogoPNG",
        "reportHeaderTemplate",
        "reportHeaderFont",
        "reportHeaderTitleSize",
        "reportHeaderColorHex",
        "reportHeaderTitleColorHex",
        "reportHeaderBackgroundHex",
        "reportDualLogoEnabled",
        "reportSecondaryLogoPosition",
        "reportLogoScale",
        "reportSecondaryLogoScale",
        "reportHeaderPattern",
        "reportSecondaryLogoFileName",
        "reportLogoPosition",
        "customHeaderFontName",
        "customHeaderFontFile",
        "customHeaderFontDisplayName",
        "modelDefaultDensity",
        "sectionTolerance",
        "featureNominals",
        "gdtFrames",
        "gdtDatums",
        "reportIncludesModelInfo",
        "reportIncludesBOM",
        "reportIncludesSnapshot",
        "bomHierarchical",
        "icloudSyncEnabled",
        "reportTitle",
        "reportCompany"
    ]

    static func runIfNeeded() {
        let defaults = UserDefaults.standard
        guard defaults.integer(forKey: markerKey) < currentVersion else { return }
        for key in legacyKeys {
            defaults.removeObject(forKey: key)
        }
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        for directory in ["ReportLogos", "Fonts"] {
            let url = support.appendingPathComponent("AssemView/\(directory)", isDirectory: true)
            try? FileManager.default.removeItem(at: url)
        }
        defaults.set(currentVersion, forKey: markerKey)
    }
}
