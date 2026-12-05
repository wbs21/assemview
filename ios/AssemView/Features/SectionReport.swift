import UIKit

@MainActor
enum SectionReport {
    private static let pageRect = CGRect(x: 0, y: 0, width: 595.28, height: 841.89)
    private static let margin: CGFloat = 40

    private static let titleColor = UIColor(red: 0.10, green: 0.11, blue: 0.13, alpha: 1)
    private static let secondaryColor = UIColor(red: 0.42, green: 0.44, blue: 0.48, alpha: 1)
    private static let accentColor = UIColor(red: 1.00, green: 0.54, blue: 0.24, alpha: 1)

    static func makePDF(records: [SectionRecord], documentName: String?, title: String) -> Data? {
        guard !records.isEmpty else { return nil }

        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: title,
            kCGPDFContextCreator as String: "AssemView"
        ]
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)

        let rowsPerContentsPage = 16
        let contentsPageCount = max(1, Int(ceil(Double(records.count) / Double(rowsPerContentsPage))))
        let firstSectionPage = 2 + contentsPageCount
        let indexPageCount = contentsPageCount

        return renderer.pdfData { context in
            var pageNumber = 1
            context.beginPage()
            fillPage(context.cgContext)
            drawCover(records: records, documentName: documentName, title: title)
            drawFooter(pageNumber: pageNumber, title: title)

            for contentsPage in 0..<contentsPageCount {
                context.beginPage()
                pageNumber += 1
                fillPage(context.cgContext)
                drawContents(
                    records: records,
                    pageIndex: contentsPage,
                    pageCount: contentsPageCount,
                    rowsPerPage: rowsPerContentsPage,
                    firstSectionPage: firstSectionPage,
                    documentName: documentName,
                    title: L10n.text("Contents")
                )
                drawFooter(pageNumber: pageNumber, title: title)
            }

            for (index, record) in records.enumerated() {
                context.beginPage()
                pageNumber += 1
                fillPage(context.cgContext)
                drawSection(record, index: index, documentName: documentName)
                AVPDFAddNamedDestination(
                    context.cgContext,
                    "section-\(index + 1)" as CFString,
                    CGPoint(x: 0, y: pageRect.height)
                )
                drawFooter(pageNumber: pageNumber, title: title)
            }

            for indexPage in 0..<indexPageCount {
                context.beginPage()
                pageNumber += 1
                fillPage(context.cgContext)
                drawContents(
                    records: records,
                    pageIndex: indexPage,
                    pageCount: indexPageCount,
                    rowsPerPage: rowsPerContentsPage,
                    firstSectionPage: firstSectionPage,
                    documentName: documentName,
                    title: L10n.text("Index"),
                    linkHandler: { rect, sectionIndex in
                        let pdfRect = CGRect(
                            x: rect.minX,
                            y: pageRect.height - rect.maxY,
                            width: rect.width,
                            height: rect.height
                        )
                        AVPDFSetDestinationRect(
                            context.cgContext,
                            "section-\(sectionIndex + 1)" as CFString,
                            pdfRect
                        )
                    }
                )
                drawFooter(pageNumber: pageNumber, title: title)
            }
        }
    }

    private static func fillPage(_ context: CGContext) {
        context.setFillColor(UIColor.white.cgColor)
        context.fill(pageRect)
    }

    private static func drawCover(records: [SectionRecord], documentName: String?, title: String) {
        var y = margin
        drawText(
            title.isEmpty ? L10n.text("AssemView Section Report") : title,
            in: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 34),
            font: .systemFont(ofSize: 26, weight: .bold),
            color: titleColor
        )
        y += 42
        drawText(
            "\(L10n.text("Document")): \(documentName ?? "AssemView")",
            in: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 18),
            font: .systemFont(ofSize: 11, weight: .medium),
            color: secondaryColor
        )
        y += 17
        drawText(
            "\(L10n.text("Generated")): \(Date.now.formatted(date: .abbreviated, time: .shortened))",
            in: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 18),
            font: .systemFont(ofSize: 10, weight: .regular),
            color: secondaryColor
        )
        y += 28
        accentColor.setFill()
        UIBezierPath(rect: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 2)).fill()
        y += 34

        let totalArea = records.reduce(0) { $0 + $1.profile.area }
        let totalPerimeter = records.reduce(0) { $0 + $1.profile.perimeter }
        let largest = records.max { $0.profile.area < $1.profile.area }
        let stats: [(String, String)] = [
            (L10n.text("Sections"), "\(records.count)"),
            (L10n.text("Total Area"), String(format: "%.1f mm²", totalArea)),
            (L10n.text("Total Perimeter"), String(format: "%.1f mm", totalPerimeter)),
            (L10n.text("Largest Section"), largest?.label ?? "—")
        ]

        let cardHeight: CGFloat = 70
        for (index, stat) in stats.enumerated() {
            let frame = CGRect(x: margin, y: y + CGFloat(index) * (cardHeight + 10), width: pageRect.width - margin * 2, height: cardHeight)
            UIColor(white: 0.96, alpha: 1).setFill()
            UIBezierPath(roundedRect: frame, cornerRadius: 8).fill()
            drawText(
                stat.0,
                in: CGRect(x: frame.minX + 14, y: frame.minY + 10, width: frame.width - 28, height: 16),
                font: .systemFont(ofSize: 10, weight: .semibold),
                color: secondaryColor
            )
            drawText(
                stat.1,
                in: CGRect(x: frame.minX + 14, y: frame.minY + 28, width: frame.width - 28, height: 28),
                font: .systemFont(ofSize: 21, weight: .bold),
                color: titleColor
            )
        }
    }

    private static func drawContents(
        records: [SectionRecord],
        pageIndex: Int,
        pageCount: Int,
        rowsPerPage: Int,
        firstSectionPage: Int,
        documentName: String?,
        title: String,
        linkHandler: ((CGRect, Int) -> Void)? = nil
    ) {
        var y = margin
        let heading = pageCount > 1
            ? "\(title) (\(pageIndex + 1)/\(pageCount))"
            : title
        drawText(
            heading,
            in: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 28),
            font: .systemFont(ofSize: 20, weight: .bold),
            color: titleColor
        )
        y += 24
        drawText(
            "\(L10n.text("Document")): \(documentName ?? "AssemView")  ·  \(Date.now.formatted(date: .abbreviated, time: .shortened))",
            in: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 16),
            font: .systemFont(ofSize: 9, weight: .regular),
            color: secondaryColor
        )
        y += 26

        UIColor(white: 0.90, alpha: 1).setFill()
        UIBezierPath(rect: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 22)).fill()
        let headers: [(String, CGFloat)] = [
            ("#", margin + 6),
            (L10n.text("Section"), margin + 34),
            (L10n.text("Area"), margin + 300),
            (L10n.text("Page"), pageRect.maxX - margin - 54)
        ]
        for header in headers {
            drawText(
                header.0,
                in: CGRect(x: header.1, y: y + 5, width: 120, height: 14),
                font: .systemFont(ofSize: 9, weight: .bold),
                color: secondaryColor
            )
        }
        y += 22

        let start = pageIndex * rowsPerPage
        let end = min(records.count, start + rowsPerPage)
        for index in start..<end {
            let record = records[index]
            let rowY = y + CGFloat(index - start) * 40
            drawThumbnail(record.profile, in: CGRect(x: margin + 30, y: rowY + 3, width: 34, height: 34))
            drawText(
                "\(index + 1)",
                in: CGRect(x: margin + 6, y: rowY + 12, width: 24, height: 15),
                font: .systemFont(ofSize: 10, weight: .semibold),
                color: secondaryColor
            )
            drawText(
                record.label,
                in: CGRect(x: margin + 72, y: rowY + 6, width: 220, height: 15),
                font: .systemFont(ofSize: 10, weight: .medium),
                color: titleColor
            )
            drawText(
                record.profile.areaText,
                in: CGRect(x: margin + 300, y: rowY + 12, width: 170, height: 15),
                font: .systemFont(ofSize: 10, weight: .regular),
                color: titleColor
            )
            drawText(
                "\(firstSectionPage + index)",
                in: CGRect(x: pageRect.maxX - margin - 54, y: rowY + 12, width: 54, height: 15),
                font: .systemFont(ofSize: 10, weight: .regular),
                color: secondaryColor,
                alignment: .right
            )
            UIColor(white: 0.93, alpha: 1).setFill()
            UIBezierPath(rect: CGRect(x: margin, y: rowY + 39, width: pageRect.width - margin * 2, height: 0.5)).fill()
            linkHandler?(CGRect(x: margin, y: rowY, width: pageRect.width - margin * 2, height: 39), index)
        }
    }

    private static func drawThumbnail(_ profile: SectionProfile, in rect: CGRect) {
        let background = UIBezierPath(roundedRect: rect, cornerRadius: 4)
        UIColor(white: 0.96, alpha: 1).setFill()
        background.fill()

        let points = profile.profiles.flatMap { $0 }
        guard let first = points.first, first.count == 2 else { return }
        var minX = first[0], maxX = first[0], minY = first[1], maxY = first[1]
        for point in points where point.count == 2 {
            minX = min(minX, point[0]); maxX = max(maxX, point[0])
            minY = min(minY, point[1]); maxY = max(maxY, point[1])
        }
        let extent = max(maxX - minX, maxY - minY, 1)
        let scale = min(rect.width / extent, rect.height / extent) * 0.82
        let centerX = rect.midX - (minX + maxX) / 2 * scale
        let centerY = rect.midY + (minY + maxY) / 2 * scale

        guard let context = UIGraphicsGetCurrentContext() else { return }
        context.saveGState()
        background.addClip()
        UIColor.black.setStroke()
        for loop in profile.profiles {
            guard loop.count >= 2 else { continue }
            let path = UIBezierPath()
            for (index, point) in loop.enumerated() where point.count == 2 {
                let mapped = CGPoint(x: centerX + point[0] * scale, y: centerY - point[1] * scale)
                if index == 0 { path.move(to: mapped) } else { path.addLine(to: mapped) }
            }
            path.lineWidth = 0.7
            path.stroke()
        }
        context.restoreGState()
    }

    private static func drawSection(_ record: SectionRecord, index: Int, documentName: String?) {
        var y = margin
        drawText(
            "\(L10n.format("Section %d", index + 1)) · \(record.label)",
            in: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 28),
            font: .systemFont(ofSize: 18, weight: .bold),
            color: titleColor
        )
        y += 26
        drawText(
            "\(L10n.text("Document")): \(documentName ?? "AssemView")  ·  \(record.date.formatted(date: .abbreviated, time: .shortened))",
            in: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 16),
            font: .systemFont(ofSize: 9, weight: .regular),
            color: secondaryColor
        )
        y += 24

        let stats = "\(L10n.text("Area")) \(record.profile.areaText)   ·   \(L10n.format("Perimeter %@", record.profile.perimeterText))   ·   \(L10n.format("Loops %d", record.profile.loops))"
        drawText(
            stats,
            in: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 20),
            font: .systemFont(ofSize: 11, weight: .medium),
            color: titleColor
        )
        y += 26

        let drawingRect = CGRect(
            x: margin,
            y: y,
            width: pageRect.width - margin * 2,
            height: pageRect.maxY - y - 62
        )
        drawProfile(record.profile, in: drawingRect)
    }

    private static func drawProfile(_ profile: SectionProfile, in rect: CGRect) {
        let points = profile.profiles.flatMap { $0 }
        guard let first = points.first, first.count == 2 else { return }
        var minX = first[0], maxX = first[0], minY = first[1], maxY = first[1]
        for point in points where point.count == 2 {
            minX = min(minX, point[0]); maxX = max(maxX, point[0])
            minY = min(minY, point[1]); maxY = max(maxY, point[1])
        }
        let extent = max(maxX - minX, maxY - minY, 1)
        let padding = max(extent * 0.12, 4)
        let effectiveWidth = maxX - minX + padding * 2
        let effectiveHeight = maxY - minY + padding * 2
        let scale = min(rect.width / effectiveWidth, rect.height / effectiveHeight)
        let originX = rect.midX - (minX + maxX) / 2 * scale
        let originY = rect.midY + (minY + maxY) / 2 * scale
        let map: (Double, Double) -> CGPoint = { u, v in
            CGPoint(x: originX + u * scale, y: originY - v * scale)
        }

        let lineWidth = max(0.5, min(2.5, extent * scale * 0.0006))
        UIColor.black.setStroke()

        func stroke(_ points: [CGPoint]) {
            guard points.count >= 2 else { return }
            let path = UIBezierPath()
            for (index, point) in points.enumerated() {
                if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            path.lineWidth = lineWidth
            path.stroke()
        }

        var featureAnnotations: [(center: [Double], radius: Double, label: String)] = []
        var seenFeatures: Set<String> = []
        func featureKey(_ center: [Double], _ radius: Double) -> String {
            String(format: "%.2f_%.2f_%.2f", center[0], center[1], radius)
        }

        if !profile.primitives.isEmpty {
            for (loopIndex, loop) in profile.primitives.enumerated() {
                let needsFallback = loop.contains { primitive in
                    switch primitive {
                    case .ellipse, .spline: return true
                    default: return false
                    }
                }
                if needsFallback, loopIndex < profile.profiles.count {
                    stroke(profile.profiles[loopIndex].map { map($0[0], $0[1]) })
                    continue
                }
                for primitive in loop {
                    switch primitive {
                    case let .line(a, b):
                        guard a.count == 2, b.count == 2 else { continue }
                        stroke([map(a[0], a[1]), map(b[0], b[1])])
                    case let .arc(center, radius, start, end):
                        guard center.count == 2, radius > 0 else { continue }
                        var sweep = end - start
                        if sweep < 0 { sweep += 360 }
                        let centerPoint = map(center[0], center[1])
                        if sweep >= 359.9 {
                            let path = UIBezierPath(ovalIn: CGRect(
                                x: centerPoint.x - radius * scale,
                                y: centerPoint.y - radius * scale,
                                width: radius * scale * 2,
                                height: radius * scale * 2
                            ))
                            path.lineWidth = lineWidth
                            path.stroke()
                        } else {
                            let path = UIBezierPath()
                            path.addArc(
                                withCenter: centerPoint,
                                radius: radius * scale,
                                startAngle: -start * .pi / 180,
                                endAngle: -end * .pi / 180,
                                clockwise: true
                            )
                            path.lineWidth = lineWidth
                            path.stroke()
                        }
                        let key = featureKey(center, radius)
                        if seenFeatures.insert(key).inserted {
                            featureAnnotations.append((center, radius, String(format: "R %.2f", radius)))
                        }
                    case let .circle(center, radius):
                        guard center.count == 2, radius > 0 else { continue }
                        let centerPoint = map(center[0], center[1])
                        let path = UIBezierPath(ovalIn: CGRect(
                            x: centerPoint.x - radius * scale,
                            y: centerPoint.y - radius * scale,
                            width: radius * scale * 2,
                            height: radius * scale * 2
                        ))
                        path.lineWidth = lineWidth
                        path.stroke()
                        let key = featureKey(center, radius)
                        if seenFeatures.insert(key).inserted {
                            featureAnnotations.append((center, radius, String(format: "Ø %.2f", radius * 2)))
                        }
                    case let .polyline(points):
                        stroke(points.filter { $0.count == 2 }.map { map($0[0], $0[1]) })
                    case .ellipse, .spline:
                        continue
                    }
                }
            }
        } else {
            for loop in profile.profiles {
                stroke(loop.filter { $0.count == 2 }.map { map($0[0], $0[1]) })
            }
        }

        let dimensionY = minY - padding * 0.45
        let dimensionX = minX - padding * 0.45
        let arrow = max(extent * 0.018, 2)
        let textHeight = max(min(16, extent * scale * 0.025), 8)

        drawLine(from: map(minX, minY), to: map(minX, dimensionY), width: lineWidth * 0.7)
        drawLine(from: map(maxX, minY), to: map(maxX, dimensionY), width: lineWidth * 0.7)
        drawLine(from: map(minX, dimensionY), to: map(maxX, dimensionY), width: lineWidth * 0.7)
        drawArrow(at: map(minX, dimensionY), toward: map(minX + arrow, dimensionY), size: textHeight * 0.8)
        drawArrow(at: map(maxX, dimensionY), toward: map(maxX - arrow, dimensionY), size: textHeight * 0.8)

        drawLine(from: map(minX, minY), to: map(dimensionX, minY), width: lineWidth * 0.7)
        drawLine(from: map(minX, maxY), to: map(dimensionX, maxY), width: lineWidth * 0.7)
        drawLine(from: map(dimensionX, minY), to: map(dimensionX, maxY), width: lineWidth * 0.7)
        drawArrow(at: map(dimensionX, minY), toward: map(dimensionX, minY + arrow), size: textHeight * 0.8)
        drawArrow(at: map(dimensionX, maxY), toward: map(dimensionX, maxY - arrow), size: textHeight * 0.8)

        let widthLabel = String(format: "W %.2f mm", maxX - minX)
        let heightLabel = String(format: "H %.2f mm", maxY - minY)
        let widthLabelPoint = map((minX + maxX) / 2, dimensionY)
        let heightLabelPoint = map(dimensionX, (minY + maxY) / 2)

        drawText(
            widthLabel,
            in: CGRect(x: widthLabelPoint.x - 80, y: widthLabelPoint.y + 4, width: 160, height: textHeight + 4),
            font: .systemFont(ofSize: textHeight, weight: .medium),
            color: titleColor,
            alignment: .center
        )
        let vertical = NSMutableParagraphStyle()
        vertical.alignment = .center
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: textHeight, weight: .medium),
            .foregroundColor: titleColor,
            .paragraphStyle: vertical
        ]
        let heightText = NSAttributedString(string: heightLabel, attributes: attributes)
        let context = UIGraphicsGetCurrentContext()
        context?.saveGState()
        context?.translateBy(x: heightLabelPoint.x - 8, y: heightLabelPoint.y)
        context?.rotate(by: -.pi / 2)
        heightText.draw(in: CGRect(x: -80, y: -textHeight, width: 160, height: textHeight + 4))
        context?.restoreGState()

        let featureTextHeight = max(min(12, extent * scale * 0.022), 7)
        for feature in featureAnnotations where feature.radius > extent * 0.01 {
            let center = map(feature.center[0], feature.center[1])
            let radius = feature.radius * scale
            let diagonal = radius * 0.70710678118
            let vertex = CGPoint(x: center.x + diagonal, y: center.y - diagonal)
            let tail = max(radius * 0.5, 12)
            let end = CGPoint(x: vertex.x + tail, y: vertex.y)
            drawLine(from: center, to: vertex, width: lineWidth * 0.7)
            drawLine(from: vertex, to: end, width: lineWidth * 0.7)
            let mark = max(radius * 0.08, 2)
            drawLine(from: CGPoint(x: center.x - mark, y: center.y), to: CGPoint(x: center.x + mark, y: center.y), width: lineWidth * 0.5)
            drawLine(from: CGPoint(x: center.x, y: center.y - mark), to: CGPoint(x: center.x, y: center.y + mark), width: lineWidth * 0.5)
            drawText(
                feature.label,
                in: CGRect(x: end.x + 2, y: end.y - featureTextHeight, width: 120, height: featureTextHeight + 4),
                font: .systemFont(ofSize: featureTextHeight, weight: .medium),
                color: titleColor
            )
        }
    }

    private static func drawLine(from: CGPoint, to: CGPoint, width: CGFloat) {
        let path = UIBezierPath()
        path.move(to: from)
        path.addLine(to: to)
        path.lineWidth = width
        UIColor.black.setStroke()
        path.stroke()
    }

    private static func drawArrow(at point: CGPoint, toward target: CGPoint, size: CGFloat) {
        let dx = target.x - point.x
        let dy = target.y - point.y
        let length = max(sqrt(dx * dx + dy * dy), 0.001)
        let ux = dx / length
        let uy = dy / length
        let px = -uy
        let py = ux
        let path = UIBezierPath()
        path.move(to: point)
        path.addLine(to: CGPoint(x: point.x + ux * size + px * size * 0.4, y: point.y + uy * size + py * size * 0.4))
        path.move(to: point)
        path.addLine(to: CGPoint(x: point.x + ux * size - px * size * 0.4, y: point.y + uy * size - py * size * 0.4))
        path.lineWidth = 0.6
        path.stroke()
    }

    private static func drawFooter(pageNumber: Int, title: String) {
        let lineY = pageRect.maxY - 42
        UIColor(white: 0.86, alpha: 1).setFill()
        UIBezierPath(rect: CGRect(x: margin, y: lineY, width: pageRect.width - margin * 2, height: 1)).fill()
        drawText(
            title.isEmpty ? L10n.text("Generated by AssemView") : title,
            in: CGRect(x: margin, y: lineY + 8, width: 400, height: 14),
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
