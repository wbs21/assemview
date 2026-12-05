import Foundation

@MainActor
enum ReportService {
    static func makePDF(
        records: [MeasurementRecord],
        documentName: String?,
        roots: [AssemblyNode]
    ) -> Data? {
        let counts = BOMBuilder.counts(from: roots)
        return MeasurementReport.makePDF(
            records: records,
            documentName: documentName,
            modelInfo: ModelReportInfo(
                partCount: counts.parts,
                assemblyCount: counts.assemblies
            ),
            bom: BOMBuilder.rows(from: roots)
        )
    }

    static func exportPDF(
        records: [MeasurementRecord],
        documentName: String?,
        roots: [AssemblyNode]
    ) -> Result<URL, Error> {
        guard !records.isEmpty else {
            return .failure(ReportError.noMeasurements)
        }
        guard let data = makePDF(records: records, documentName: documentName, roots: roots) else {
            return .failure(ReportError.renderFailed)
        }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("assemview-measurements.pdf")
        do {
            try data.write(to: url, options: .atomic)
            return .success(url)
        } catch {
            return .failure(error)
        }
    }
}

enum ReportError: LocalizedError {
    case noMeasurements
    case renderFailed

    var errorDescription: String? {
        switch self {
        case .noMeasurements: L10n.text("No measurements recorded")
        case .renderFailed: L10n.text("The PDF report could not be generated")
        }
    }
}
