import UIKit

struct ModelReportInfo {
    let partCount: Int
    let assemblyCount: Int
    let measurementCount: Int
    let displayMode: String
    let section: String
    let explodePercent: Int
    let units: String
    let appVersion: String
    let modelBounds: String?
    let fileHash: String?
    let defaultDensity: Double?
}

struct BOMRow {
    let name: String
    let quantity: Int
    let nodeIDs: [String]
    let path: String
    let material: String?
    let volumeCM3: Double?
    let massGrams: Double?
    let level: Int
    let isAssembly: Bool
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
        bom: [BOMRow] = [],
        snapshot: UIImage? = nil,
        title: String = "AssemView Inspection Report",
        company: String = "",
        logo: UIImage? = nil,
        headerTemplate: ReportHeaderTemplate = .classic,
        headerFont: ReportHeaderFont = .system,
        headerTitleSize: Double = 22,
        customFontName: String? = nil,
        headerColorHex: String = "#FF8A3D",
        headerTitleColorHex: String = "#191C21",
        headerBackgroundHex: String = "#FFFFFF",
        logoPosition: ReportLogoPosition = .automatic,
        dualLogo: Bool = false,
        secondaryLogo: UIImage? = nil,
        secondaryLogoPosition: ReportLogoPosition = .right,
        logoScale: Double = 1,
        secondaryLogoScale: Double = 1,
        headerPattern: HeaderBackgroundPattern = .solid,
        sectionFeatures: [SectionFeature] = [],
        sectionTolerance: Double = 0
    ) -> Data? {
        guard !records.isEmpty || modelInfo != nil || !bom.isEmpty || !sectionFeatures.isEmpty else { return nil }

        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: title,
            kCGPDFContextCreator as String: "AssemView"
        ]
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)
        let bottomLimit = pageRect.maxY - 62

        return renderer.pdfData { context in
            var pageNumber = 1
            context.beginPage()
            fillPage(context.cgContext)

            var y = margin
            y = drawHeader(
                documentName: documentName,
                title: title,
                company: company,
                logo: logo,
                template: headerTemplate,
                font: headerFont,
                titleSize: headerTitleSize,
                customFontName: customFontName,
                headerColorHex: headerColorHex,
                logoPosition: logoPosition,
                        headerTitleColorHex: headerTitleColorHex,
                        headerBackgroundHex: headerBackgroundHex,
                        dualLogo: dualLogo,
                        secondaryLogo: secondaryLogo,
                secondaryLogoPosition: secondaryLogoPosition,
                        logoScale: logoScale,
                        secondaryLogoScale: secondaryLogoScale,
                        headerPattern: headerPattern,
                y: y
            )
            if let modelInfo {
                y = drawModelInfo(modelInfo, y: y)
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
                    y = drawContinuationHeader(
                        documentName: documentName,
                        title: title,
                        logo: logo,
                        template: headerTemplate,
                        font: headerFont,
                        titleSize: headerTitleSize,
                        customFontName: customFontName,
                        headerColorHex: headerColorHex,
                        logoPosition: logoPosition,
                        headerTitleColorHex: headerTitleColorHex,
                        headerBackgroundHex: headerBackgroundHex,
                        dualLogo: dualLogo,
                        secondaryLogo: secondaryLogo,
                        secondaryLogoPosition: secondaryLogoPosition,
                        logoScale: logoScale,
                        secondaryLogoScale: secondaryLogoScale,
                        headerPattern: headerPattern,
                        y: y
                    )
                    y = drawMeasurementHeader(y: y)
                }
                y = drawMeasurementRow(record, index: index, y: y)
            }

            if records.isEmpty {
                drawText(
                    L10n.text("No measurements recorded"),
                    in: CGRect(x: margin, y: y + 10, width: pageRect.width - margin * 2, height: 20),
                    font: .systemFont(ofSize: 11, weight: .medium),
                    color: secondaryColor
                )
            }

            if !sectionFeatures.isEmpty {
                drawFooter(pageNumber: pageNumber)
                context.beginPage()
                pageNumber += 1
                fillPage(context.cgContext)

                var featureIndex = 0
                repeat {
                    var featureY = margin
                    featureY = drawContinuationHeader(
                        documentName: documentName,
                        title: title,
                        logo: logo,
                        template: headerTemplate,
                        font: headerFont,
                        titleSize: headerTitleSize,
                        customFontName: customFontName,
                        headerColorHex: headerColorHex,
                        logoPosition: logoPosition,
                        headerTitleColorHex: headerTitleColorHex,
                        headerBackgroundHex: headerBackgroundHex,
                        dualLogo: dualLogo,
                        secondaryLogo: secondaryLogo,
                        secondaryLogoPosition: secondaryLogoPosition,
                        logoScale: logoScale,
                        secondaryLogoScale: secondaryLogoScale,
                        headerPattern: headerPattern,
                        y: featureY
                    )
                    featureY = drawSectionFeatureHeader(
                        features: sectionFeatures,
                        tolerance: sectionTolerance,
                        y: featureY
                    )
                    let featureBottom = pageRect.maxY - 62
                    while featureIndex < sectionFeatures.count && featureY + 20 <= featureBottom {
                        featureY = drawSectionFeatureRow(sectionFeatures[featureIndex], index: featureIndex, y: featureY)
                        featureIndex += 1
                    }
                    if featureIndex < sectionFeatures.count {
                        drawFooter(pageNumber: pageNumber)
                        context.beginPage()
                        pageNumber += 1
                        fillPage(context.cgContext)
                    }
                } while featureIndex < sectionFeatures.count
            }

            let gdtFeatures = sectionFeatures.filter { $0.gdt != nil }
            if !gdtFeatures.isEmpty {
                drawFooter(pageNumber: pageNumber)
                context.beginPage()
                pageNumber += 1
                fillPage(context.cgContext)

                var gdtIndex = 0
                repeat {
                    var gdtY = margin
                    gdtY = drawContinuationHeader(
                        documentName: documentName,
                        title: title,
                        logo: logo,
                        template: headerTemplate,
                        font: headerFont,
                        titleSize: headerTitleSize,
                        customFontName: customFontName,
                        headerColorHex: headerColorHex,
                        logoPosition: logoPosition,
                        headerTitleColorHex: headerTitleColorHex,
                        headerBackgroundHex: headerBackgroundHex,
                        dualLogo: dualLogo,
                        secondaryLogo: secondaryLogo,
                        secondaryLogoPosition: secondaryLogoPosition,
                        logoScale: logoScale,
                        secondaryLogoScale: secondaryLogoScale,
                        headerPattern: headerPattern,
                        y: gdtY
                    )
                    gdtY = drawGDTFrameHeader(features: gdtFeatures, y: gdtY)
                    let gdtBottom = pageRect.maxY - 62
                    while gdtIndex < gdtFeatures.count && gdtY + 28 <= gdtBottom {
                        gdtY = drawGDTFrameRow(gdtFeatures[gdtIndex], index: gdtIndex, y: gdtY)
                        gdtIndex += 1
                    }
                    if gdtIndex < gdtFeatures.count {
                        drawFooter(pageNumber: pageNumber)
                        context.beginPage()
                        pageNumber += 1
                        fillPage(context.cgContext)
                    }
                } while gdtIndex < gdtFeatures.count
            }

            if !bom.isEmpty {
                drawFooter(pageNumber: pageNumber)
                context.beginPage()
                pageNumber += 1
                fillPage(context.cgContext)

                var index = 0
                repeat {
                    var bomY = margin
                    bomY = drawContinuationHeader(
                        documentName: documentName,
                        title: title,
                        logo: logo,
                        template: headerTemplate,
                        font: headerFont,
                        titleSize: headerTitleSize,
                        customFontName: customFontName,
                        headerColorHex: headerColorHex,
                        logoPosition: logoPosition,
                        headerTitleColorHex: headerTitleColorHex,
                        headerBackgroundHex: headerBackgroundHex,
                        dualLogo: dualLogo,
                        secondaryLogo: secondaryLogo,
                        secondaryLogoPosition: secondaryLogoPosition,
                        logoScale: logoScale,
                        secondaryLogoScale: secondaryLogoScale,
                        headerPattern: headerPattern,
                        y: bomY
                    )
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

            if let snapshot {
                drawFooter(pageNumber: pageNumber)
                context.beginPage()
                pageNumber += 1
                fillPage(context.cgContext)
                drawSnapshotPage(
                    snapshot,
                    documentName: documentName,
                    title: title,
                    logo: logo,
                    template: headerTemplate,
                    font: headerFont,
                    titleSize: headerTitleSize,
                    customFontName: customFontName,
                    headerColorHex: headerColorHex,
                    logoPosition: logoPosition,
                    headerTitleColorHex: headerTitleColorHex,
                    headerBackgroundHex: headerBackgroundHex,
                    dualLogo: dualLogo,
                    secondaryLogo: secondaryLogo,
                        secondaryLogoPosition: secondaryLogoPosition,
                        logoScale: logoScale,
                        secondaryLogoScale: secondaryLogoScale,
                        headerPattern: headerPattern
                )
            }

            drawFooter(pageNumber: pageNumber)
        }
    }

    private static func fillPage(_ context: CGContext) {
        context.setFillColor(UIColor.white.cgColor)
        context.fill(pageRect)
    }

    private static func drawHeaderBand(
        in rect: CGRect,
        backgroundHex: String,
        pattern: HeaderBackgroundPattern,
        accent: UIColor
    ) {
        let context = UIGraphicsGetCurrentContext()
        context?.saveGState()
        UIBezierPath(rect: rect).addClip()
        if backgroundHex.uppercased() != "#FFFFFF" {
            headerAccentColor(backgroundHex).setFill()
            UIBezierPath(rect: rect).fill()
        }
        guard pattern != .solid else {
            context?.restoreGState()
            return
        }
        let patternColor = accent.withAlphaComponent(0.13)
        patternColor.setStroke()
        patternColor.setFill()
        switch pattern {
        case .solid:
            break
        case .dots:
            var y = rect.minY + 8
            while y < rect.maxY {
                var x = rect.minX + 8
                while x < rect.maxX {
                    UIBezierPath(ovalIn: CGRect(x: x, y: y, width: 2, height: 2)).fill()
                    x += 16
                }
                y += 16
            }
        case .grid:
            var x = rect.minX
            while x < rect.maxX {
                let path = UIBezierPath()
                path.move(to: CGPoint(x: x, y: rect.minY))
                path.addLine(to: CGPoint(x: x, y: rect.maxY))
                path.lineWidth = 0.5
                path.stroke()
                x += 24
            }
            var y = rect.minY
            while y < rect.maxY {
                let path = UIBezierPath()
                path.move(to: CGPoint(x: rect.minX, y: y))
                path.addLine(to: CGPoint(x: rect.maxX, y: y))
                path.lineWidth = 0.5
                path.stroke()
                y += 24
            }
        case .diagonal:
            var offset = -rect.height
            while offset < rect.width {
                let path = UIBezierPath()
                path.move(to: CGPoint(x: rect.minX + offset, y: rect.maxY))
                path.addLine(to: CGPoint(x: rect.minX + offset + rect.height, y: rect.minY))
                path.lineWidth = 0.7
                path.stroke()
                offset += 24
            }
        }
        context?.restoreGState()
    }

    private static func drawHeader(
        documentName: String?,
        title: String,
        company: String,
        logo: UIImage?,
        template: ReportHeaderTemplate,
        font: ReportHeaderFont,
        titleSize: Double,
        customFontName: String?,
        headerColorHex: String,
        logoPosition: ReportLogoPosition,
        headerTitleColorHex: String,
        headerBackgroundHex: String,
        dualLogo: Bool,
        secondaryLogo: UIImage?,
        secondaryLogoPosition: ReportLogoPosition,
        logoScale: Double,
        secondaryLogoScale: Double,
        headerPattern: HeaderBackgroundPattern,
        y: CGFloat
    ) -> CGFloat {
        let displayTitle = title.isEmpty ? L10n.text("AssemView Inspection Report") : title
        let fullWidth = pageRect.width - margin * 2
        let requestedSize = min(30, max(16, CGFloat(titleSize)))
        let compact = template == .minimal
        let renderedTitleSize = compact ? max(14, requestedSize * 0.82) : requestedSize
        let titleFont = headerUIFont(font, size: renderedTitleSize, weight: .bold, customFontName: customFontName)
        let alignment: NSTextAlignment = template == .centered ? .center : .left
        let position = resolvedLogoPosition(logoPosition, template: template)
        let accent = headerAccentColor(headerColorHex)
        let titleTint = headerAccentColor(headerTitleColorHex)
        let bandHeight = y + renderedTitleSize + 65 + (company.isEmpty ? 0 : 16)
        if headerBackgroundHex.uppercased() != "#FFFFFF" || headerPattern != .solid {
            drawHeaderBand(
                in: CGRect(x: 0, y: 0, width: pageRect.width, height: bandHeight),
                backgroundHex: headerBackgroundHex,
                pattern: headerPattern,
                accent: accent
            )
        }

        var textX = margin
        var textWidth = fullWidth
        var cursor = y
        var logoBottom = y
        let primaryScale = min(1.8, max(0.4, CGFloat(logoScale)))
        let secondaryScale = min(1.8, max(0.4, CGFloat(secondaryLogoScale)))
        let baseLogoWidth: CGFloat = compact ? 40 : 76
        let baseLogoHeight: CGFloat = compact ? 40 : 46
        let secondaryPosition = secondaryLogoPosition == .automatic
            ? (position == .left ? .right : .left)
            : secondaryLogoPosition

        if dualLogo, let secondaryLogo {
            var leftLogos: [(UIImage, CGFloat)] = []
            var rightLogos: [(UIImage, CGFloat)] = []
            var centerLogos: [(UIImage, CGFloat)] = []
            if let logo, position != .hidden {
                switch position {
                case .left: leftLogos.append((logo, primaryScale))
                case .right: rightLogos.append((logo, primaryScale))
                case .center: centerLogos.append((logo, primaryScale))
                case .automatic, .hidden: break
                }
            }
            switch secondaryPosition {
            case .left: leftLogos.append((secondaryLogo, secondaryScale))
            case .right: rightLogos.append((secondaryLogo, secondaryScale))
            case .center: centerLogos.append((secondaryLogo, secondaryScale))
            case .automatic, .hidden: break
            }

            var leftCursor = margin
            var maxSideHeight: CGFloat = 0
            for (image, scale) in leftLogos {
                let width = baseLogoWidth * scale
                let height = baseLogoHeight * scale
                drawLogo(image, in: CGRect(x: leftCursor, y: y, width: width, height: height))
                leftCursor += width + 6
                maxSideHeight = max(maxSideHeight, height)
            }
            let leftWidth = leftLogos.isEmpty ? 0 : leftCursor - margin - 6

            var rightCursor = pageRect.maxX - margin
            for (image, scale) in rightLogos {
                let width = baseLogoWidth * scale
                let height = baseLogoHeight * scale
                rightCursor -= width
                drawLogo(image, in: CGRect(x: rightCursor, y: y, width: width, height: height))
                rightCursor -= 6
                maxSideHeight = max(maxSideHeight, height)
            }
            let rightWidth = rightLogos.isEmpty ? 0 : (pageRect.maxX - margin) - rightCursor - 6

            if !centerLogos.isEmpty {
                let heights = centerLogos.map { baseLogoHeight * $0.1 }
                let centerHeight = heights.max() ?? baseLogoHeight
                let widths = centerLogos.map { baseLogoWidth * $0.1 }
                let totalWidth = widths.reduce(0, +) + CGFloat(max(0, centerLogos.count - 1)) * 6
                var centerX = pageRect.midX - totalWidth / 2
                for (index, item) in centerLogos.enumerated() {
                    let width = widths[index]
                    drawLogo(item.0, in: CGRect(x: centerX, y: y, width: width, height: heights[index]))
                    centerX += width + 6
                }
                cursor = y + centerHeight + 8
            }
            textX = margin + leftWidth + (leftWidth > 0 ? 12 : 0)
            textWidth = fullWidth - leftWidth - rightWidth
                - (leftWidth > 0 ? 12 : 0)
                - (rightWidth > 0 ? 12 : 0)
            logoBottom = y + maxSideHeight + 4
        } else if let logo, position != .hidden {
            let logoWidth = baseLogoWidth * primaryScale
            let logoHeight = baseLogoHeight * primaryScale
            switch position {
            case .left:
                drawLogo(logo, in: CGRect(x: margin, y: y, width: logoWidth, height: logoHeight))
                textX = margin + logoWidth + 12
                textWidth = fullWidth - logoWidth - 12
                logoBottom = y + logoHeight + 4
            case .right:
                drawLogo(logo, in: CGRect(x: pageRect.maxX - margin - logoWidth, y: y, width: logoWidth, height: logoHeight))
                textWidth = fullWidth - logoWidth - 12
                logoBottom = y + logoHeight + 4
            case .center:
                let ratio = logo.size.width / max(logo.size.height, 1)
                let width = min(fullWidth, logoHeight * ratio)
                drawLogo(logo, in: CGRect(x: pageRect.midX - width / 2, y: y, width: width, height: logoHeight))
                cursor = y + logoHeight + 8
                logoBottom = cursor
            case .automatic, .hidden:
                break
            }
        }

        drawText(
            displayTitle,
            in: CGRect(x: textX, y: cursor, width: textWidth, height: renderedTitleSize + 8),
            font: titleFont,
            color: titleTint,
            alignment: alignment
        )
        cursor += renderedTitleSize + 12
        if !company.isEmpty {
            drawText(
                company,
                in: CGRect(x: textX, y: cursor, width: textWidth, height: 16),
                font: .systemFont(ofSize: 10, weight: .medium),
                color: secondaryColor,
                alignment: alignment
            )
            cursor += 16
        }
        cursor = max(cursor, logoBottom)

        drawText(
            "\(L10n.text("Document")): \(documentName ?? "AssemView")",
            in: CGRect(x: margin, y: cursor, width: fullWidth, height: 18),
            font: .systemFont(ofSize: 11, weight: .medium),
            color: secondaryColor,
            alignment: template == .centered ? .center : .left
        )
        cursor += 17
        drawText(
            "\(L10n.text("Generated")): \(Date.now.formatted(date: .abbreviated, time: .shortened))",
            in: CGRect(x: margin, y: cursor, width: fullWidth, height: 18),
            font: .systemFont(ofSize: 10, weight: .regular),
            color: secondaryColor,
            alignment: template == .centered ? .center : .left
        )
        cursor += 26
        accent.setFill()
        UIBezierPath(rect: CGRect(x: margin, y: cursor, width: fullWidth, height: template == .minimal ? 1 : 2)).fill()
        return cursor + 14
    }

    private static func drawLogo(_ image: UIImage, in rect: CGRect) {
        let scale = min(rect.width / max(image.size.width, 1), rect.height / max(image.size.height, 1))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let drawRect = CGRect(
            x: rect.midX - size.width / 2,
            y: rect.midY - size.height / 2,
            width: size.width,
            height: size.height
        )
        image.draw(in: drawRect)
    }

    private static func headerUIFont(
        _ style: ReportHeaderFont,
        size: CGFloat,
        weight: UIFont.Weight,
        customFontName: String?
    ) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        switch style {
        case .system:
            return base
        case .custom:
            if let customFontName, let font = UIFont(name: customFontName, size: size) {
                return font
            }
            return base
        case .rounded:
            guard let descriptor = base.fontDescriptor.withDesign(.rounded) else { return base }
            return UIFont(descriptor: descriptor, size: size)
        case .serif:
            guard let descriptor = base.fontDescriptor.withDesign(.serif) else { return base }
            return UIFont(descriptor: descriptor, size: size)
        case .monospaced:
            return UIFont.monospacedSystemFont(ofSize: size, weight: weight)
        }
    }

    private static func drawContinuationHeader(
        documentName: String?,
        title: String,
        logo: UIImage?,
        template: ReportHeaderTemplate,
        font: ReportHeaderFont,
        titleSize: Double,
        customFontName: String?,
        headerColorHex: String,
        logoPosition: ReportLogoPosition,
        headerTitleColorHex: String,
        headerBackgroundHex: String,
        dualLogo: Bool,
        secondaryLogo: UIImage?,
        secondaryLogoPosition: ReportLogoPosition,
        logoScale: Double,
        secondaryLogoScale: Double,
        headerPattern: HeaderBackgroundPattern,
        y: CGFloat
    ) -> CGFloat {
        let displayTitle = title.isEmpty ? L10n.text("AssemView Inspection Report") : title
        let fullWidth = pageRect.width - margin * 2
        let continuationSize = max(10, min(18, CGFloat(titleSize) * 0.6))
        let titleFont = headerUIFont(font, size: continuationSize, weight: .bold, customFontName: customFontName)
        let alignment: NSTextAlignment = template == .centered ? .center : .left
        let position = resolvedLogoPosition(logoPosition, template: template)
        let accent = headerAccentColor(headerColorHex)
        let titleTint = headerAccentColor(headerTitleColorHex)
        let bandRect = CGRect(x: 0, y: 0, width: pageRect.width, height: y + 64)
        if headerBackgroundHex.uppercased() != "#FFFFFF" || headerPattern != .solid {
            drawHeaderBand(
                in: bandRect,
                backgroundHex: headerBackgroundHex,
                pattern: headerPattern,
                accent: accent
            )
        }

        var textX = margin
        var textWidth = fullWidth
        var cursor = y
        let primaryScale = min(1.8, max(0.4, CGFloat(logoScale)))
        let secondaryScale = min(1.8, max(0.4, CGFloat(secondaryLogoScale)))
        let baseWidth: CGFloat = 46
        let baseHeight: CGFloat = 22
        let secondaryPosition = secondaryLogoPosition == .automatic
            ? (position == .left ? .right : .left)
            : secondaryLogoPosition

        if dualLogo, let secondaryLogo {
            var leftLogos: [(UIImage, CGFloat)] = []
            var rightLogos: [(UIImage, CGFloat)] = []
            var centerLogos: [(UIImage, CGFloat)] = []
            if let logo, position != .hidden {
                switch position {
                case .left: leftLogos.append((logo, primaryScale))
                case .right: rightLogos.append((logo, primaryScale))
                case .center: centerLogos.append((logo, primaryScale))
                case .automatic, .hidden: break
                }
            }
            switch secondaryPosition {
            case .left: leftLogos.append((secondaryLogo, secondaryScale))
            case .right: rightLogos.append((secondaryLogo, secondaryScale))
            case .center: centerLogos.append((secondaryLogo, secondaryScale))
            case .automatic, .hidden: break
            }

            var leftCursor = margin
            var maxSideHeight: CGFloat = 0
            for (image, scale) in leftLogos {
                let width = baseWidth * scale
                let height = baseHeight * scale
                drawLogo(image, in: CGRect(x: leftCursor, y: y, width: width, height: height))
                leftCursor += width + 6
                maxSideHeight = max(maxSideHeight, height)
            }
            let leftWidth = leftLogos.isEmpty ? 0 : leftCursor - margin - 6
            var rightCursor = pageRect.maxX - margin
            for (image, scale) in rightLogos {
                let width = baseWidth * scale
                let height = baseHeight * scale
                rightCursor -= width
                drawLogo(image, in: CGRect(x: rightCursor, y: y, width: width, height: height))
                rightCursor -= 6
                maxSideHeight = max(maxSideHeight, height)
            }
            let rightWidth = rightLogos.isEmpty ? 0 : (pageRect.maxX - margin) - rightCursor - 6
            if !centerLogos.isEmpty {
                let heights = centerLogos.map { baseHeight * $0.1 }
                let centerHeight = heights.max() ?? baseHeight
                let widths = centerLogos.map { baseWidth * $0.1 }
                let totalWidth = widths.reduce(0, +) + CGFloat(max(0, centerLogos.count - 1)) * 6
                var centerX = pageRect.midX - totalWidth / 2
                for (index, item) in centerLogos.enumerated() {
                    drawLogo(item.0, in: CGRect(x: centerX, y: y, width: widths[index], height: heights[index]))
                    centerX += widths[index] + 6
                }
                cursor = y + centerHeight + 5
            }
            textX = margin + leftWidth + (leftWidth > 0 ? 8 : 0)
            textWidth = fullWidth - leftWidth - rightWidth
                - (leftWidth > 0 ? 8 : 0)
                - (rightWidth > 0 ? 8 : 0)
            _ = maxSideHeight
        } else if let logo, position != .hidden {
            let logoWidth = baseWidth * primaryScale
            let logoHeight = baseHeight * primaryScale
            switch position {
            case .left:
                drawLogo(logo, in: CGRect(x: margin, y: y, width: logoWidth, height: logoHeight))
                textX = margin + logoWidth + 8
                textWidth = fullWidth - logoWidth - 8
            case .right:
                drawLogo(logo, in: CGRect(x: pageRect.maxX - margin - logoWidth, y: y, width: logoWidth, height: logoHeight))
                textWidth = fullWidth - logoWidth - 8
            case .center:
                let ratio = logo.size.width / max(logo.size.height, 1)
                let width = min(fullWidth, logoHeight * ratio)
                drawLogo(logo, in: CGRect(x: pageRect.midX - width / 2, y: y, width: width, height: logoHeight))
                cursor = y + logoHeight + 5
            case .automatic, .hidden:
                break
            }
        }

        drawText(
            displayTitle,
            in: CGRect(x: textX, y: cursor, width: textWidth, height: continuationSize + 5),
            font: titleFont,
            color: titleTint,
            alignment: alignment
        )
        cursor += continuationSize + 5
        drawText(
            documentName ?? "AssemView",
            in: CGRect(x: textX, y: cursor, width: textWidth, height: 11),
            font: .systemFont(ofSize: 8, weight: .regular),
            color: secondaryColor,
            alignment: alignment
        )
        cursor += 12

        accent.setFill()
        UIBezierPath(rect: CGRect(x: margin, y: cursor, width: fullWidth, height: 0.8)).fill()
        return cursor + 10
    }

    private static func resolvedLogoPosition(
        _ position: ReportLogoPosition,
        template: ReportHeaderTemplate
    ) -> ReportLogoPosition {
        guard position == .automatic else { return position }
        switch template {
        case .classic: return .right
        case .centered: return .center
        case .minimal: return .left
        }
    }

    private static func headerAccentColor(_ hex: String) -> UIColor {
        let cleaned = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")).uppercased()
        guard cleaned.count == 6, let value = UInt64(cleaned, radix: 16) else {
            return accentColor
        }
        return UIColor(
            red: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: 1
        )
    }

    private static func sectionFeatureColumns() -> [(title: String, x: CGFloat, width: CGFloat)] {
        [
            ("No.", margin, 18),
            ("Type", margin + 20, 52),
            ("Size", margin + 74, 126),
            ("Nominal", margin + 202, 58),
            ("Tol", margin + 262, 64),
            ("Δ mm", margin + 328, 48),
            ("Geom mm", margin + 378, 48),
            ("Status", margin + 428, pageRect.width - margin * 2 - 428)
        ]
    }

    private static func drawSectionFeatureHeader(
        features: [SectionFeature],
        tolerance: Double,
        y: CGFloat
    ) -> CGFloat {
        var cursor = y
        drawText(
            L10n.text("Section Features"),
            in: CGRect(x: margin, y: cursor, width: pageRect.width - margin * 2, height: 26),
            font: .systemFont(ofSize: 20, weight: .bold),
            color: titleColor
        )
        cursor += 25

        let checked = features.filter { $0.status != .unchecked }
        let nominalChecked = features.filter { $0.nominalDeviation != nil }
        let nominalFailed = features.filter { $0.status == .nominalFail }.count
        let geometricFailed = features.filter { $0.status == .geometricFail }.count
        let gdtFailed = features.filter { $0.status == .gdtFail }.count
        let statusText: String
        let statusColor: UIColor
        if gdtFailed > 0 {
            statusText = L10n.text("GDT FAIL")
            statusColor = UIColor(red: 0.78, green: 0.16, blue: 0.16, alpha: 1)
        } else if nominalFailed > 0 {
            statusText = L10n.text("NOM FAIL")
            statusColor = UIColor(red: 0.78, green: 0.16, blue: 0.16, alpha: 1)
        } else if geometricFailed > 0 {
            statusText = L10n.text("GEOM FAIL")
            statusColor = approximateColor
        } else {
            statusText = L10n.text("PASS")
            statusColor = exactColor
        }
        let maxNominal = nominalChecked.compactMap(\.nominalDeviation).map(abs).max()
        let maxGeometric = features.compactMap(\.deviation).max()
        let maxText = maxNominal.map { String(format: "%.3f", $0) }
            ?? maxGeometric.map { String(format: "%.3f", $0) }
            ?? "—"
        let summary = "\(L10n.text("Tolerance")) ±\(String(format: "%.3f", tolerance))"
            + "  ·  \(L10n.text("Nominal")) \(nominalChecked.count) / \(nominalFailed) \(L10n.text("fail"))"
            + "  ·  \(L10n.text("Geom")) \(geometricFailed) \(L10n.text("fail"))"
            + "  ·  GDT \(gdtFailed) \(L10n.text("fail"))"
            + "  ·  \(L10n.text("Max Δ")) \(maxText)"
        drawText(
            summary,
            in: CGRect(x: margin, y: cursor, width: pageRect.width - margin * 2 - 72, height: 14),
            font: .systemFont(ofSize: 8, weight: .regular),
            color: secondaryColor
        )
        drawText(
            statusText,
            in: CGRect(x: pageRect.maxX - margin - 68, y: cursor - 2, width: 68, height: 16),
            font: .systemFont(ofSize: 9, weight: .bold),
            color: statusColor,
            alignment: .right
        )
        cursor += 20

        let columns = sectionFeatureColumns()
        UIColor(white: 0.90, alpha: 1).setFill()
        UIBezierPath(rect: CGRect(x: margin, y: cursor, width: pageRect.width - margin * 2, height: 22)).fill()
        for column in columns {
            drawText(
                L10n.text(column.title),
                in: CGRect(x: column.x, y: cursor + 5, width: column.width, height: 13),
                font: .systemFont(ofSize: 7.5, weight: .bold),
                color: secondaryColor
            )
        }
        return cursor + 22
    }

    private static func drawSectionFeatureRow(_ feature: SectionFeature, index: Int, y: CGFloat) -> CGFloat {
        let columns = sectionFeatureColumns()
        if index.isMultiple(of: 2) {
            UIColor(white: 0.975, alpha: 1).setFill()
            UIBezierPath(rect: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 20)).fill()
        }
        let values: [String] = [
            "\(index + 1)",
            feature.kind,
            feature.sizeText,
            feature.nominalText,
            feature.toleranceText,
            feature.nominalDeviationText,
            feature.deviationText,
            feature.statusText
        ]
        let statusColor: UIColor
        switch feature.status {
        case .pass: statusColor = exactColor
        case .geometricFail: statusColor = approximateColor
        case .nominalFail: statusColor = UIColor(red: 0.78, green: 0.16, blue: 0.16, alpha: 1)
        case .gdtFail: statusColor = UIColor(red: 0.78, green: 0.16, blue: 0.16, alpha: 1)
        case .unchecked: statusColor = secondaryColor
        }
        for (columnIndex, column) in columns.enumerated() {
            let color: UIColor
            if columnIndex == 7 {
                color = statusColor
            } else if columnIndex == 5 && feature.status == .nominalFail {
                color = statusColor
            } else if columnIndex == 0 || columnIndex == 3 || columnIndex == 4 {
                color = secondaryColor
            } else {
                color = titleColor
            }
            drawText(
                values[columnIndex],
                in: CGRect(x: column.x, y: y + 4, width: column.width, height: 13),
                font: .systemFont(ofSize: columnIndex == 2 ? 8 : 7.5, weight: columnIndex == 7 ? .semibold : .regular),
                color: color
            )
        }
        return y + 20
    }

    private static func drawModelInfo(_ info: ModelReportInfo, y: CGFloat) -> CGFloat {
        let items: [(String, String)] = [
            (L10n.text("Parts"), "\(info.partCount)"),
            (L10n.text("Assemblies"), "\(info.assemblyCount)"),
            (L10n.text("Measurements"), "\(info.measurementCount)"),
            (L10n.text("Display"), info.displayMode),
            (L10n.text("Section"), info.section),
            (L10n.text("Explode"), "\(info.explodePercent)%"),
            (L10n.text("Units"), info.units),
            (L10n.text("App Version"), info.appVersion),
            (L10n.text("Bounds"), info.modelBounds ?? "—"),
            (L10n.text("Default Density"), info.defaultDensity.map { String(format: "%.3f g/cm³", $0) } ?? "—")
        ]
        let columns = 2
        let rows = (items.count + columns - 1) / columns
        let gap: CGFloat = 8
        let cellWidth = (pageRect.width - margin * 2 - gap) / CGFloat(columns)
        let cellHeight: CGFloat = 34

        for (index, item) in items.enumerated() {
            let column = index % columns
            let row = index / columns
            let frame = CGRect(
                x: margin + CGFloat(column) * (cellWidth + gap),
                y: y + CGFloat(row) * (cellHeight + gap),
                width: cellWidth,
                height: cellHeight
            )
            UIColor(white: 0.96, alpha: 1).setFill()
            UIBezierPath(roundedRect: frame, cornerRadius: 6).fill()
            drawText(
                item.0,
                in: CGRect(x: frame.minX + 10, y: frame.minY + 5, width: frame.width - 20, height: 12),
                font: .systemFont(ofSize: 8, weight: .semibold),
                color: secondaryColor
            )
            drawText(
                item.1,
                in: CGRect(x: frame.minX + 10, y: frame.minY + 17, width: frame.width - 20, height: 14),
                font: .systemFont(ofSize: 10, weight: .semibold),
                color: titleColor
            )
        }

        var nextY = y + CGFloat(rows) * (cellHeight + gap) + 8
        if let hash = info.fileHash, !hash.isEmpty {
            drawText(
                "SHA-256: \(hash)",
                in: CGRect(x: margin, y: nextY, width: pageRect.width - margin * 2, height: 12),
                font: .monospacedSystemFont(ofSize: 7.5, weight: .regular),
                color: secondaryColor
            )
            nextY += 16
        }
        return nextY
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
        let valueText = record.mode == .angle ? record.valueText : record.primaryText
        let values: [String] = [
            "\(index + 1)",
            record.title,
            valueText,
            record.angleText ?? "—",
            record.supplementValueText ?? "—",
            record.directedValueText ?? "—",
            record.exact ? L10n.text("Exact") : L10n.text("Approx"),
            record.date.formatted(date: .omitted, time: .shortened)
        ]

        for (columnIndex, column) in columns.enumerated() {
            let color: UIColor
            if columnIndex == 6 {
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

    private static func drawGDTFrameHeader(features: [SectionFeature], y: CGFloat) -> CGFloat {
        var cursor = y
        drawText(
            L10n.text("GD&T Frames"),
            in: CGRect(x: margin, y: cursor, width: pageRect.width - margin * 2, height: 26),
            font: .systemFont(ofSize: 20, weight: .bold),
            color: titleColor
        )
        cursor += 25
        let failed = features.filter { $0.status == .gdtFail }.count
        let checked = features.filter { $0.gdtEvaluation != nil }.count
        let status = failed == 0 ? L10n.text("PASS") : L10n.text("GDT FAIL")
        let statusColor = failed == 0 ? exactColor : UIColor(red: 0.78, green: 0.16, blue: 0.16, alpha: 1)
        drawText(
            "\(L10n.text("GD&T Frames"))  ·  \(checked) \(L10n.text("checked"))  ·  \(failed) \(L10n.text("fail"))",
            in: CGRect(x: margin, y: cursor, width: pageRect.width - margin * 2 - 76, height: 14),
            font: .systemFont(ofSize: 8.5, weight: .regular),
            color: secondaryColor
        )
        drawText(
            status,
            in: CGRect(x: pageRect.maxX - margin - 72, y: cursor - 2, width: 72, height: 16),
            font: .systemFont(ofSize: 9, weight: .bold),
            color: statusColor,
            alignment: .right
        )
        cursor += 21
        UIColor(white: 0.90, alpha: 1).setFill()
        UIBezierPath(rect: CGRect(x: margin, y: cursor, width: pageRect.width - margin * 2, height: 22)).fill()
        let headers: [(String, CGFloat, CGFloat)] = [
            ("No.", margin, 18),
            ("Feature", margin + 22, 100),
            ("Frame", margin + 126, 230),
            ("Measured", margin + 360, 60),
            ("Status", margin + 424, pageRect.width - margin * 2 - 424)
        ]
        for header in headers {
            drawText(
                L10n.text(header.0),
                in: CGRect(x: header.1, y: cursor + 5, width: header.2, height: 13),
                font: .systemFont(ofSize: 8, weight: .bold),
                color: secondaryColor
            )
        }
        return cursor + 22
    }

    private static func drawGDTFrameRow(_ feature: SectionFeature, index: Int, y: CGFloat) -> CGFloat {
        if index.isMultiple(of: 2) {
            UIColor(white: 0.975, alpha: 1).setFill()
            UIBezierPath(rect: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 28)).fill()
        }
        drawText(
            "\(index + 1)",
            in: CGRect(x: margin, y: y + 7, width: 18, height: 14),
            font: .systemFont(ofSize: 8.5, weight: .regular),
            color: secondaryColor
        )
        drawText(
            "\(feature.kind) · \(feature.sizeText)",
            in: CGRect(x: margin + 22, y: y + 7, width: 100, height: 14),
            font: .systemFont(ofSize: 8.5, weight: .regular),
            color: titleColor
        )

        let frameRect = CGRect(x: margin + 126, y: y + 4, width: 230, height: 20)
        UIColor(white: 0.55, alpha: 1).setStroke()
        let framePath = UIBezierPath(rect: frameRect)
        framePath.lineWidth = 0.8
        framePath.stroke()
        drawText(
            feature.gdtFrameText ?? "—",
            in: frameRect.insetBy(dx: 6, dy: 3),
            font: .monospacedSystemFont(ofSize: 8, weight: .semibold),
            color: titleColor
        )

        drawText(
            feature.gdtEvaluation != nil ? feature.gdtValueText : "—",
            in: CGRect(x: margin + 360, y: y + 7, width: 60, height: 14),
            font: .systemFont(ofSize: 8.5, weight: .medium),
            color: titleColor
        )

        let statusColor: UIColor
        switch feature.status {
        case .pass: statusColor = exactColor
        case .gdtFail: statusColor = UIColor(red: 0.78, green: 0.16, blue: 0.16, alpha: 1)
        case .geometricFail: statusColor = approximateColor
        case .nominalFail: statusColor = UIColor(red: 0.78, green: 0.16, blue: 0.16, alpha: 1)
        case .unchecked: statusColor = secondaryColor
        }
        drawText(
            feature.statusText,
            in: CGRect(x: margin + 424, y: y + 7, width: pageRect.width - margin * 2 - 424, height: 14),
            font: .systemFont(ofSize: 8.5, weight: .semibold),
            color: statusColor
        )
        return y + 28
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
        let partRows = bom.filter { !$0.isAssembly }
        drawText(
            "\(L10n.text("Document")): \(documentName ?? "AssemView")  ·  \(L10n.text("Total Parts")): \(partRows.reduce(0) { $0 + $1.quantity })  ·  \(L10n.text("Unique Parts")): \(partRows.count)",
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
        let volume = row.volumeCM3.map { String(format: "%.1f", $0) } ?? "—"
        let weight = row.massGrams.map { String(format: "%.1f", $0) } ?? "—"
        let indent = String(repeating: "  ", count: row.level)
        let values: [String] = [
            row.isAssembly ? "" : "\(index + 1)",
            indent + row.name,
            "\(row.quantity)",
            row.material ?? "—",
            volume,
            weight,
            row.path
        ]
        for (columnIndex, column) in columns.enumerated() {
            drawText(
                values[columnIndex],
                in: CGRect(x: column.x, y: y + 4, width: column.width, height: 14),
                font: .systemFont(
                    ofSize: columnIndex == 1 ? 8.5 : 7.5,
                    weight: row.isAssembly && columnIndex == 1 ? .bold : (columnIndex == 1 ? .medium : .regular)
                ),
                color: columnIndex == 6 ? secondaryColor : titleColor
            )
        }
        return y + bomRowHeight
    }

    private static func drawSnapshotPage(
        _ image: UIImage,
        documentName: String?,
        title: String,
        logo: UIImage?,
        template: ReportHeaderTemplate,
        font: ReportHeaderFont,
        titleSize: Double,
        customFontName: String?,
        headerColorHex: String,
        logoPosition: ReportLogoPosition,
        headerTitleColorHex: String,
        headerBackgroundHex: String,
        dualLogo: Bool,
        secondaryLogo: UIImage?,
        secondaryLogoPosition: ReportLogoPosition,
        logoScale: Double,
        secondaryLogoScale: Double,
        headerPattern: HeaderBackgroundPattern
    ) {
        var y = margin
        y = drawContinuationHeader(
            documentName: documentName,
            title: title,
            logo: logo,
            template: template,
            font: font,
            titleSize: titleSize,
            customFontName: customFontName,
            headerColorHex: headerColorHex,
            logoPosition: logoPosition,
                        headerTitleColorHex: headerTitleColorHex,
                        headerBackgroundHex: headerBackgroundHex,
                        dualLogo: dualLogo,
                        secondaryLogo: secondaryLogo,
            secondaryLogoPosition: secondaryLogoPosition,
                        logoScale: logoScale,
                        secondaryLogoScale: secondaryLogoScale,
                        headerPattern: headerPattern,
            y: y
        )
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

    private static func measurementColumns() -> [(title: String, x: CGFloat, width: CGFloat)] {
        [
            ("No.", margin, 24),
            ("Type", margin + 28, 72),
            ("Value", margin + 104, 96),
            ("Angle", margin + 204, 50),
            ("Suppl.", margin + 258, 50),
            ("Directed", margin + 312, 60),
            ("Acc.", margin + 376, 48),
            ("Time", margin + 428, pageRect.width - margin * 2 - 428)
        ]
    }

    private static func bomColumns() -> [(title: String, x: CGFloat, width: CGFloat)] {
        [
            ("No.", margin, 24),
            ("Part", margin + 28, 126),
            ("Qty", margin + 158, 32),
            ("Material", margin + 194, 78),
            ("Volume cm³", margin + 276, 62),
            ("Weight g", margin + 342, 62),
            ("Path", margin + 408, pageRect.width - margin * 2 - 408)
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
