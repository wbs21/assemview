import UIKit

@MainActor
enum MeasurementReport {
    private static let pageRect = CGRect(x: 0, y: 0, width: 595.28, height: 841.89)
    private static let margin: CGFloat = 40
    private static let rowHeight: CGFloat = 26

    private static let titleColor = UIColor(red: 0.10, green: 0.11, blue: 0.13, alpha: 1)
    private static let secondaryColor = UIColor(red: 0.42, green: 0.44, blue: 0.48, alpha: 1)
    private static let accentColor = UIColor(red: 1.00, green: 0.54, blue: 0.24, alpha: 1)
    private static let exactColor = UIColor(red: 0.10, green: 0.52, blue: 0.28, alpha: 1)
    private static let approximateColor = UIColor(red: 0.78, green: 0.42, blue: 0.06, alpha: 1)

    static func makePDF(
        records: [MeasurementRecord],
        documentName: String?,
        snapshot: UIImage? = nil
    ) -> Data? {
        guard !records.isEmpty else { return nil }

        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: L10n.text("AssemView Measurement Report"),
            kCGPDFContextCreator as String: "AssemView"
        ]
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)

        return renderer.pdfData { context in
            var pageNumber = 1
            context.beginPage()
            fillPage(context.cgContext)

            var y = margin
            y = drawHeader(documentName: documentName, recordCount: records.count, y: y)
            y = drawSummary(records: records, y: y)
            y = drawTableHeader(y: y)

            let bottomLimit = pageRect.maxY - 62
            for (index, record) in records.enumerated() {
                if y + rowHeight > bottomLimit {
                    drawFooter(pageNumber: pageNumber)
                    context.beginPage()
                    pageNumber += 1
                    fillPage(context.cgContext)
                    y = margin
                    y = drawTableHeader(y: y)
                }
                y = drawRow(record, index: index, y: y)
            }

            if let snapshot {
                drawFooter(pageNumber: pageNumber)
                context.beginPage()
                pageNumber += 1
                fillPage(context.cgContext)
                drawSnapshotPage(snapshot, documentName: documentName)
            }
            drawFooter(pageNumber: pageNumber)
        }
    }

    private static func drawSnapshotPage(_ image: UIImage, documentName: String?) {
        var y = margin
        drawText(
            L10n.text("Viewport"),
            in: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 26),
            font: .systemFont(ofSize: 18, weight: .bold),
            color: titleColor
        )
        y += 26
        drawText(
            documentName ?? "AssemView",
            in: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 16),
            font: .systemFont(ofSize: 10, weight: .medium),
            color: secondaryColor
        )
        y += 28

        let imageArea = CGRect(
            x: margin,
            y: y,
            width: pageRect.width - margin * 2,
            height: pageRect.maxY - y - 62
        )
        UIColor(white: 0.965, alpha: 1).setFill()
        UIBezierPath(roundedRect: imageArea, cornerRadius: 8).fill()

        let source = resizedImage(image, maxWidth: 1600)
        let scale = min(imageArea.width / source.size.width, imageArea.height / source.size.height)
        let drawSize = CGSize(width: source.size.width * scale, height: source.size.height * scale)
        let drawRect = CGRect(
            x: imageArea.midX - drawSize.width / 2,
            y: imageArea.midY - drawSize.height / 2,
            width: drawSize.width,
            height: drawSize.height
        )
        source.draw(in: drawRect)

        UIColor(white: 0.84, alpha: 1).setStroke()
        let border = UIBezierPath(roundedRect: drawRect, cornerRadius: 6)
        border.lineWidth = 1
        border.stroke()
    }

    private static func resizedImage(_ image: UIImage, maxWidth: CGFloat) -> UIImage {
        guard image.size.width > maxWidth else { return image }
        let scale = maxWidth / image.size.width
        let size = CGSize(width: maxWidth, height: image.size.height * scale)
        return UIGraphicsImageRenderer(size: size).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    private static func fillPage(_ context: CGContext) {
        context.setFillColor(UIColor.white.cgColor)
        context.fill(pageRect)
    }

    private static func drawHeader(documentName: String?, recordCount: Int, y: CGFloat) -> CGFloat {
        drawText(
            L10n.text("AssemView Measurement Report"),
            in: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 30),
            font: .systemFont(ofSize: 22, weight: .bold),
            color: titleColor
        )
        var cursor = y + 36

        let name = documentName ?? "AssemView"
        drawText(
            "\(L10n.text("Document")): \(name)",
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
        return cursor + 16
    }

    private static func drawSummary(records: [MeasurementRecord], y: CGFloat) -> CGFloat {
        let exactCount = records.filter(\.exact).count
        let approximateCount = records.count - exactCount
        let summaryRect = CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 54)

        UIColor(white: 0.96, alpha: 1).setFill()
        UIBezierPath(roundedRect: summaryRect, cornerRadius: 8).fill()

        let columns: [(String, String)] = [
            (L10n.text("Total"), "\(records.count)"),
            (L10n.text("Exact"), "\(exactCount)"),
            (L10n.text("Approx"), "\(approximateCount)")
        ]
        let columnWidth = summaryRect.width / CGFloat(columns.count)
        for (index, column) in columns.enumerated() {
            let x = summaryRect.minX + columnWidth * CGFloat(index) + 14
            drawText(
                column.0,
                in: CGRect(x: x, y: y + 8, width: columnWidth - 28, height: 14),
                font: .systemFont(ofSize: 9, weight: .semibold),
                color: secondaryColor
            )
            drawText(
                column.1,
                in: CGRect(x: x, y: y + 22, width: columnWidth - 28, height: 24),
                font: .systemFont(ofSize: 18, weight: .bold),
                color: titleColor
            )
        }

        return summaryRect.maxY + 18
    }

    private static func drawTableHeader(y: CGFloat) -> CGFloat {
        let columns = tableColumns()
        UIColor(white: 0.90, alpha: 1).setFill()
        UIBezierPath(rect: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 22)).fill()

        for column in columns {
            drawText(
                L10n.text(column.title),
                in: CGRect(x: column.x, y: y + 5, width: column.width, height: 14),
                font: .systemFont(ofSize: 9, weight: .bold),
                color: secondaryColor
            )
        }
        return y + 22
    }

    private static func drawRow(_ record: MeasurementRecord, index: Int, y: CGFloat) -> CGFloat {
        let columns = tableColumns()
        if index.isMultiple(of: 2) {
            UIColor(white: 0.975, alpha: 1).setFill()
            UIBezierPath(rect: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: rowHeight)).fill()
        }

        let values: [String] = [
            record.title,
            record.primaryText,
            record.angleColumnText ?? "—",
            record.exact ? L10n.text("Exact") : L10n.text("Approx"),
            record.date.formatted(date: .omitted, time: .shortened)
        ]

        for (index, column) in columns.enumerated() {
            let color: UIColor
            if index == 3 {
                color = record.exact ? exactColor : approximateColor
            } else {
                color = index == 0 ? secondaryColor : titleColor
            }
            drawText(
                values[index],
                in: CGRect(x: column.x, y: y + 6, width: column.width, height: 16),
                font: .systemFont(ofSize: index == 1 ? 11 : 10, weight: index == 1 ? .semibold : .regular),
                color: color
            )
        }
        return y + rowHeight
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

    private static func tableColumns() -> [(title: String, x: CGFloat, width: CGFloat)] {
        [
            ("Type", margin, 100),
            ("Value", margin + 108, 122),
            ("Angle", margin + 236, 70),
            ("Accuracy", margin + 310, 80),
            ("Time", margin + 396, pageRect.width - margin * 2 - 396)
        ]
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
