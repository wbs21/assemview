import UIKit

struct ModelReportInfo {
    let partCount: Int
    let assemblyCount: Int
}

struct BOMRow {
    let name: String
    let quantity: Int
    let path: String
}

@MainActor
enum MeasurementReport {
    private static let pageRect = CGRect(x: 0, y: 0, width: 595.28, height: 841.89)
    private static let margin: CGFloat = 40
    private static let measurementRowHeight: CGFloat = 24
    private static let bomRowHeight: CGFloat = 22

    private static let titleColor = UIColor(red: 0.10, green: 0.11, blue: 0.13, alpha: 1)
    private static let secondaryColor = UIColor(red: 0.42, green: 0.44, blue: 0.48, alpha: 1)
    private static let accentColor = UIColor(red: 1.00, green: 0.54, blue: 0.24, alpha: 1)
    private static let exactColor = UIColor(red: 0.10, green: 0.52, blue: 0.28, alpha: 1)
    private static let approximateColor = UIColor(red: 0.78, green: 0.42, blue: 0.06, alpha: 1)

    static func makePDF(
        records: [MeasurementRecord],
        documentName: String?,
        modelInfo: ModelReportInfo? = nil,
        bom: [BOMRow] = []
    ) -> Data? {
        guard !records.isEmpty else { return nil }

        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: L10n.text("AssemView Inspection Report"),
            kCGPDFContextCreator as String: "AssemView"
        ]
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)
        let bottomLimit = pageRect.maxY - 62

        return renderer.pdfData { context in
            var pageNumber = 1
            context.beginPage()
            fillPage(context.cgContext)

            var y = margin
            y = drawHeader(documentName: documentName, y: y)
            if let modelInfo {
                y = drawModelSummary(modelInfo, y: y)
            }
            y = drawSummary(records: records, y: y)
            y = drawMeasurementHeader(y: y)

            for (index, record) in records.enumerated() {
                if y + measurementRowHeight > bottomLimit {
                    drawFooter(pageNumber: pageNumber)
                    context.beginPage()
                    pageNumber += 1
                    fillPage(context.cgContext)
                    y = margin
                    y = drawMeasurementHeader(y: y)
                }
                y = drawMeasurementRow(record, index: index, y: y)
            }

            if !bom.isEmpty {
                drawFooter(pageNumber: pageNumber)
                context.beginPage()
                pageNumber += 1
                fillPage(context.cgContext)

                var index = 0
                repeat {
                    var bomY = margin
                    bomY = drawBOMHeader(bom: bom, documentName: documentName, y: bomY)
                    let bomBottom = pageRect.maxY - 62
                    while index < bom.count && bomY + bomRowHeight <= bomBottom {
                        bomY = drawBOMRow(bom[index], index: index, y: bomY)
                        index += 1
                    }
                    if index < bom.count {
                        drawFooter(pageNumber: pageNumber)
                        context.beginPage()
                        pageNumber += 1
                        fillPage(context.cgContext)
                    }
                } while index < bom.count
            }

            drawFooter(pageNumber: pageNumber)
        }
    }

    private static func fillPage(_ context: CGContext) {
        context.setFillColor(UIColor.white.cgColor)
        context.fill(pageRect)
    }

    private static func drawHeader(documentName: String?, y: CGFloat) -> CGFloat {
        drawText(
            L10n.text("AssemView Inspection Report"),
            in: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 30),
            font: .systemFont(ofSize: 22, weight: .bold),
            color: titleColor
        )
        var cursor = y + 36
        drawText(
            "\(L10n.text("Document")): \(documentName ?? "AssemView")",
            in: CGRect(x: margin, y: cursor, width: pageRect.width - margin * 2, height: 18),
            font: .systemFont(ofSize: 11, weight: .medium),
            color: secondaryColor
        )
        cursor += 17
        drawText(
            "\(L10n.text("Generated")): \(Date.now.formatted(date: .abbreviated, time: .shortened))",
            in: CGRect(x: margin, y: cursor, width: pageRect.width - margin * 2, height: 18),
            font: .systemFont(ofSize: 10, weight: .regular),
            color: secondaryColor
        )
        cursor += 26
        accentColor.setFill()
        UIBezierPath(rect: CGRect(x: margin, y: cursor, width: pageRect.width - margin * 2, height: 2)).fill()
        return cursor + 14
    }

    private static func drawModelSummary(_ info: ModelReportInfo, y: CGFloat) -> CGFloat {
        drawText(
            "\(L10n.text("Parts")): \(info.partCount)  ·  \(L10n.text("Assemblies")): \(info.assemblyCount)",
            in: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 16),
            font: .systemFont(ofSize: 9, weight: .regular),
            color: secondaryColor
        )
        return y + 20
    }

    private static func drawSummary(records: [MeasurementRecord], y: CGFloat) -> CGFloat {
        let exactCount = records.filter(\.exact).count
        let approximateCount = records.count - exactCount
        let angleCount = records.filter { $0.mode == .angle }.count
        let edgeCount = records.filter { $0.mode == .edge }.count
        let summaryRect = CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 50)
        UIColor(white: 0.96, alpha: 1).setFill()
        UIBezierPath(roundedRect: summaryRect, cornerRadius: 8).fill()

        let columns: [(String, String)] = [
            (L10n.text("Total"), "\(records.count)"),
            (L10n.text("Exact"), "\(exactCount)"),
            (L10n.text("Approx"), "\(approximateCount)"),
            (L10n.text("Angle"), "\(angleCount)"),
            (L10n.text("Edge"), "\(edgeCount)")
        ]
        let columnWidth = summaryRect.width / CGFloat(columns.count)
        for (index, column) in columns.enumerated() {
            let x = summaryRect.minX + columnWidth * CGFloat(index) + 10
            drawText(
                column.0,
                in: CGRect(x: x, y: y + 7, width: columnWidth - 20, height: 12),
                font: .systemFont(ofSize: 8, weight: .semibold),
                color: secondaryColor
            )
            drawText(
                column.1,
                in: CGRect(x: x, y: y + 20, width: columnWidth - 20, height: 22),
                font: .systemFont(ofSize: 16, weight: .bold),
                color: titleColor
            )
        }
        return summaryRect.maxY + 16
    }

    private static func measurementColumns() -> [(title: String, x: CGFloat, width: CGFloat)] {
        [
            ("No.", margin, 24),
            ("Type", margin + 28, 80),
            ("Value", margin + 112, 120),
            ("Angle", margin + 236, 70),
            ("Acc.", margin + 310, 60),
            ("Time", margin + 374, pageRect.width - margin * 2 - 374)
        ]
    }

    private static func drawMeasurementHeader(y: CGFloat) -> CGFloat {
        let columns = measurementColumns()
        UIColor(white: 0.90, alpha: 1).setFill()
        UIBezierPath(rect: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 22)).fill()
        for column in columns {
            drawText(
                L10n.text(column.title),
                in: CGRect(x: column.x, y: y + 5, width: column.width, height: 13),
                font: .systemFont(ofSize: 8, weight: .bold),
                color: secondaryColor
            )
        }
        return y + 22
    }

    private static func drawMeasurementRow(_ record: MeasurementRecord, index: Int, y: CGFloat) -> CGFloat {
        let columns = measurementColumns()
        if index.isMultiple(of: 2) {
            UIColor(white: 0.975, alpha: 1).setFill()
            UIBezierPath(rect: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: measurementRowHeight)).fill()
        }
        let values: [String] = [
            "\(index + 1)",
            record.title,
            record.valueText,
            record.angleText ?? "—",
            record.exact ? L10n.text("Exact") : L10n.text("Approx"),
            record.date.formatted(date: .omitted, time: .shortened)
        ]

        for (columnIndex, column) in columns.enumerated() {
            let color: UIColor
            if columnIndex == 4 {
                color = record.exact ? exactColor : approximateColor
            } else if columnIndex <= 1 {
                color = secondaryColor
            } else {
                color = titleColor
            }
            drawText(
                values[columnIndex],
                in: CGRect(x: column.x, y: y + 5, width: column.width, height: 14),
                font: .systemFont(ofSize: columnIndex == 2 ? 9 : 8.5, weight: columnIndex == 2 ? .medium : .regular),
                color: color
            )
        }
        return y + measurementRowHeight
    }

    private static func bomColumns() -> [(title: String, x: CGFloat, width: CGFloat)] {
        [
            ("No.", margin, 24),
            ("Part", margin + 28, 180),
            ("Qty", margin + 212, 40),
            ("Path", margin + 256, pageRect.width - margin * 2 - 256)
        ]
    }

    private static func drawBOMHeader(bom: [BOMRow], documentName: String?, y: CGFloat) -> CGFloat {
        var cursor = y
        drawText(
            L10n.text("Bill of Materials"),
            in: CGRect(x: margin, y: cursor, width: pageRect.width - margin * 2, height: 26),
            font: .systemFont(ofSize: 20, weight: .bold),
            color: titleColor
        )
        cursor += 24
        drawText(
            "\(L10n.text("Document")): \(documentName ?? "AssemView")  ·  \(L10n.text("Total Parts")): \(bom.reduce(0) { $0 + $1.quantity })  ·  \(L10n.text("Unique Parts")): \(bom.count)",
            in: CGRect(x: margin, y: cursor, width: pageRect.width - margin * 2, height: 14),
            font: .systemFont(ofSize: 8.5, weight: .regular),
            color: secondaryColor
        )
        cursor += 20

        let columns = bomColumns()
        UIColor(white: 0.90, alpha: 1).setFill()
        UIBezierPath(rect: CGRect(x: margin, y: cursor, width: pageRect.width - margin * 2, height: 22)).fill()
        for column in columns {
            drawText(
                L10n.text(column.title),
                in: CGRect(x: column.x, y: cursor + 5, width: column.width, height: 13),
                font: .systemFont(ofSize: 8, weight: .bold),
                color: secondaryColor
            )
        }
        return cursor + 22
    }

    private static func drawBOMRow(_ row: BOMRow, index: Int, y: CGFloat) -> CGFloat {
        let columns = bomColumns()
        if index.isMultiple(of: 2) {
            UIColor(white: 0.975, alpha: 1).setFill()
            UIBezierPath(rect: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: bomRowHeight)).fill()
        }
        let values: [String] = [
            "\(index + 1)",
            row.name,
            "\(row.quantity)",
            row.path
        ]
        for (columnIndex, column) in columns.enumerated() {
            drawText(
                values[columnIndex],
                in: CGRect(x: column.x, y: y + 4, width: column.width, height: 14),
                font: .systemFont(ofSize: columnIndex == 1 ? 8.5 : 7.5, weight: columnIndex == 1 ? .medium : .regular),
                color: columnIndex == 3 ? secondaryColor : titleColor
            )
        }
        return y + bomRowHeight
    }

    private static func drawFooter(pageNumber: Int) {
        let lineY = pageRect.maxY - 42
        UIColor(white: 0.86, alpha: 1).setFill()
        UIBezierPath(rect: CGRect(x: margin, y: lineY, width: pageRect.width - margin * 2, height: 1)).fill()
        drawText(
            L10n.text("Generated by AssemView"),
            in: CGRect(x: margin, y: lineY + 8, width: 240, height: 14),
            font: .systemFont(ofSize: 9, weight: .regular),
            color: secondaryColor
        )
        drawText(
            L10n.format("Page %d", pageNumber),
            in: CGRect(x: pageRect.maxX - margin - 80, y: lineY + 8, width: 80, height: 14),
            font: .systemFont(ofSize: 9, weight: .regular),
            color: secondaryColor,
            alignment: .right
        )
    }

    private static func drawText(
        _ text: String,
        in rect: CGRect,
        font: UIFont,
        color: UIColor,
        alignment: NSTextAlignment = .left
    ) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = alignment
        paragraph.lineBreakMode = .byTruncatingTail
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: paragraph
        ]
        (text as NSString).draw(in: rect, withAttributes: attributes)
    }
}
