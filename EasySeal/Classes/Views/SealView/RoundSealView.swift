//
//  RoundSealView.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import PathText
import SwiftUI

private extension RoundSeal {
    var supportsCarvingToggle: Bool {
        corporateInnerRing == nil
            && bilingualRing != true
            && effectiveBannerStyle == .none
            && effectiveBorderStyle == .standard
            && textContents[.dateString] == nil
            && textContents[.subTitle] == nil
            && textContents[.codeString] == nil
            && (verticalName == true || textContents[.mainTitle]?.layout != nil)
    }

    var supportsCenterIconPicker: Bool {
        verticalName != true
            && textContents[.dateString] == nil
            && !supportsCarvingToggle
    }

    var supportsBorderStylePicker: Bool {
        verticalName != true
            && textContents[.dateString] == nil
            && !supportsCarvingToggle
    }

    var supportsBilingualToggle: Bool {
        verticalName != true
            && textContents[.dateString] == nil
            && corporateInnerRing == nil
            && !supportsCarvingToggle
    }

    var supportsBannerToggle: Bool {
        verticalName != true
            && textContents[.dateString] == nil
            && bilingualRing != true
            && !supportsCarvingToggle
    }
}

private func sealStyledText(_ string: String, font: UIFont, color: UIColor, outline: Bool) -> Text {
    if outline {
        var attr = AttributedString(string)
        attr.font = Font(font)
        attr.foregroundColor = .clear
        attr.uiKit.strokeColor = color
        attr.uiKit.strokeWidth = 3.2
        return Text(attr)
    }
    return Text(verbatim: string).font(Font(font))
}

struct RoundSealView: View {
    var roundSealSideLength: CGFloat { seal.faceDiameter ?? 300 }
    var seal: RoundSeal

    var body: some View {
        ZStack {
            if seal.supportsCarvingToggle, seal.carvingStyle == .yin, let title = seal.textContents[.mainTitle] {
                CarvedSealArtworkView(
                    kind: .round,
                    size: CGSize(width: roundSealSideLength, height: roundSealSideLength),
                    color: seal.color.uiColor,
                    lineWidth: seal.lineWidth,
                    carvingStyle: .yin,
                    frameStyle: .outerBorder,
                    distressed: seal.distressed == true,
                    title: title,
                    layout: seal.verticalName == true ? .vertical : (title.layout ?? .columns),
                    code: nil
                )
            } else {
                GeometryReader { proxy in
                    let bounds = proxy.frame(in: .local)
                    if seal.effectiveBannerStyle != .none {
                        bannerFace(in: bounds)
                    } else {
                        borderView(in: bounds)

                        if seal.bilingualRing == true {
                            bilingualFace(in: bounds)
                        } else {
                            if seal.centerImage.hasVisibleImage {
                                SealCenterImageView(config: seal.centerImage, sealColor: seal.color.uiColor)
                                    .position(x: bounds.midX, y: bounds.midY + seal.centerImage.offset)
                            }

                            if seal.verticalName == true, let title = seal.textContents[.mainTitle] {
                                let inset = bounds.width * 0.12 + seal.lineWidth / 2
                                SealLettering(title: title, layout: .vertical, box: bounds.insetBy(dx: inset, dy: inset))
                            }

                            if let innerRing = seal.corporateInnerRing {
                                corporateFace(in: bounds, innerRing: innerRing)
                            } else if seal.textContents[.dateString] != nil {
                                dateFace(in: bounds)
                            } else if seal.verticalName != true,
                                      let title = seal.textContents[.mainTitle],
                                      title.layout == .horizontal || title.layout == .columns || title.layout == .rows {
                                let box = bounds.insetBy(dx: 34, dy: 48)
                                if let subtitle = seal.textContents[.subTitle] {
                                    SealLettering(title: title, layout: .horizontal,
                                                  box: box.divided(atDistance: box.height / 2, from: .minYEdge).slice)
                                    SealLettering(title: subtitle, layout: .horizontal,
                                                  box: box.divided(atDistance: box.height / 2, from: .minYEdge).remainder)
                                } else {
                                    let innerBox = title.layout == .horizontal ? box : bounds.insetBy(dx: 48, dy: 48)
                                    SealLettering(title: title, layout: title.layout ?? .horizontal, box: innerBox)
                                }
                            } else {
                                contentViewInRect(bounds)
                            }
                        }
                    }
                }
                .foregroundColor(Color(seal.color.uiColor))
                .sealTilted(angle: seal.tiltAngle)
                .sealDistressed(
                    enabled: seal.distressed == true,
                    text: seal.textContents[.mainTitle]?.content ?? seal.textContents[.subTitle]?.content,
                    fallback: "round",
                    intensity: seal.distressedIntensity ?? 0.6,
                    wear: seal.distressedWear,
                    scratch: seal.distressedScratch,
                    smudge: seal.distressedSmudge
                )
            }
        }
        .frame(idealWidth: roundSealSideLength, idealHeight: roundSealSideLength)
        .fixedSize(horizontal: true, vertical: true)
        .environment(\.layoutDirection, .leftToRight)
    }

    @ViewBuilder
    private func borderView(in box: CGRect) -> some View {
        let side = min(box.width, box.height)
        switch seal.effectiveBorderStyle {
        case .standard:
            seal.shape.shape
                .strokeBorder(lineWidth: seal.lineWidth)
        case .doubleRing:
            seal.shape.shape
                .strokeBorder(lineWidth: seal.lineWidth)
            let gap = max(4, seal.lineWidth + 4)
            Circle()
                .strokeBorder(lineWidth: max(1.5, seal.lineWidth * 0.45))
                .padding(gap)
        case .scalloped:
            let lobes = max(12, min(48, seal.borderTeethCount ?? 24))
            ScallopedRingShape(lobes: lobes, waveDepthRatio: 0.042, bandWidthRatio: max(0.075, min(0.115, seal.lineWidth / max(side, 1) * 2.5 + 0.055)))
                .fill(style: FillStyle(eoFill: true))
            let innerThinPad = side * 0.115
            Circle()
                .strokeBorder(lineWidth: max(2.0, seal.lineWidth * 0.35))
                .padding(innerThinPad)
        case .serrated:
            let teeth = max(18, min(72, seal.borderTeethCount ?? 36))
            SerratedRingShape(teeth: teeth, toothDepthRatio: 0.046, bandWidthRatio: max(0.082, min(0.12, seal.lineWidth / max(side, 1) * 2.4 + 0.06)))
                .fill(style: FillStyle(eoFill: true))
            let innerThinPad = side * 0.12
            Circle()
                .strokeBorder(lineWidth: max(2.0, seal.lineWidth * 0.35))
                .padding(innerThinPad)
        case .starRing:
            let outerW = max(3.0, seal.lineWidth * 0.72)
            Circle()
                .strokeBorder(lineWidth: outerW)
            let thinPad = outerW + 3.0
            Circle()
                .strokeBorder(lineWidth: max(1.5, outerW * 0.35))
                .padding(thinPad)
            let starCount = max(10, min(36, seal.borderTeethCount ?? 18))
            let starRingR = side * 0.425
            let starSize = max(8.0, min(side * 0.048, (2 * .pi * starRingR) / CGFloat(starCount) * 0.56))
            ForEach(0..<starCount, id: \.self) { idx in
                let angle = CGFloat(idx) / CGFloat(starCount) * .pi * 2 - .pi / 2
                Image(systemName: "star.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: starSize, height: starSize)
                    .rotationEffect(.radians(Double(angle + .pi / 2)))
                    .position(
                        x: box.midX + starRingR * cos(angle),
                        y: box.midY + starRingR * sin(angle)
                    )
            }
            let innerRingPad = side * 0.125
            Circle()
                .strokeBorder(lineWidth: max(2.2, outerW * 0.45))
                .padding(innerRingPad)
        case .octagon:
            RegularPolygonShape(sides: 8)
                .strokeBorder(lineWidth: seal.lineWidth)
            let gap = max(5, seal.lineWidth + 4)
            RegularPolygonShape(sides: 8)
                .strokeBorder(lineWidth: max(1.8, seal.lineWidth * 0.4))
                .padding(gap)
        case .hexagon:
            RegularPolygonShape(sides: 6, startAngleOffset: -.pi / 2)
                .strokeBorder(lineWidth: seal.lineWidth)
            let gap = max(5, seal.lineWidth + 4)
            RegularPolygonShape(sides: 6, startAngleOffset: -.pi / 2)
                .strokeBorder(lineWidth: max(1.8, seal.lineWidth * 0.4))
                .padding(gap)
        case .diamond:
            DiamondShape()
                .strokeBorder(lineWidth: seal.lineWidth)
            let gap = max(7, seal.lineWidth + 5)
            DiamondShape()
                .strokeBorder(lineWidth: max(1.8, seal.lineWidth * 0.4))
                .padding(gap)
        case .shield:
            ShieldShape()
                .strokeBorder(lineWidth: seal.lineWidth)
            let gap = max(6, seal.lineWidth + 4)
            ShieldShape()
                .strokeBorder(lineWidth: max(1.8, seal.lineWidth * 0.4))
                .padding(gap)
        }
    }

    // MARK: - Bilingual Dual-Ring Face (Outer English + Inner Divider + Inner Chinese + Center Emblem)

    @ViewBuilder
    private func bilingualFace(in box: CGRect) -> some View {
        let side = min(box.width, box.height)
        let extraBorderPad: CGFloat = {
            switch seal.effectiveBorderStyle {
            case .scalloped, .serrated, .starRing: return side * 0.065
            case .doubleRing, .octagon, .hexagon, .shield: return side * 0.03
            case .diamond: return side * 0.09
            case .standard: return 0
            }
        }()
        let isOutline = seal.outlineText == true

        // Inner divider circle between outer English ring and inner Chinese ring
        let dividerDiameter = side * seal.effectiveInnerRingRatio - extraBorderPad * 1.15
        Circle()
            .strokeBorder(lineWidth: max(2.0, seal.lineWidth * 0.55))
            .frame(width: dividerDiameter, height: dividerDiameter)
            .position(x: box.midX, y: box.midY)

        // Outer ring: English company name (.mainTitle)
        if let english = seal.textContents[.mainTitle], !english.content.isEmpty {
            let outerClearR = side * 0.5 - seal.lineWidth - extraBorderPad
            let baseOuterR = (outerClearR + dividerDiameter / 2) / 2
            let outerR = min(side * 0.44, max(dividerDiameter / 2 + 8, baseOuterR - english.offset * 0.35))
            let hasBottomCode = !(seal.textContents[.codeString]?.content.isEmpty ?? true)
            let glyphs = curvedGlyphLayout(
                for: english,
                radius: outerR,
                maxSpanDegrees: hasBottomCode ? 235 : 300,
                maxFontSize: side * 0.092
            )
            ForEach(glyphs) { glyph in
                let radians = CGFloat(glyph.angleDegrees) * .pi / 180
                sealStyledText(glyph.display, font: glyph.font, color: seal.color.uiColor, outline: isOutline)
                    .fixedSize()
                    .rotationEffect(.degrees(glyph.angleDegrees))
                    .position(x: box.midX + outerR * sin(radians), y: box.midY - outerR * cos(radians))
            }
        }

        // Inner ring: Chinese company name (.detail)
        if let chinese = seal.textContents[.detail], !chinese.content.isEmpty {
            let baseInnerR = dividerDiameter / 2 - side * 0.085
            let innerR = min(dividerDiameter / 2 - 14, max(side * 0.14, baseInnerR - chinese.offset * 0.3))
            let hasSubTitle = !(seal.textContents[.subTitle]?.content.isEmpty ?? true)
            let glyphs = curvedGlyphLayout(
                for: chinese,
                radius: innerR,
                maxSpanDegrees: hasSubTitle ? 210 : 255,
                maxFontSize: side * 0.095
            )
            ForEach(glyphs) { glyph in
                let radians = CGFloat(glyph.angleDegrees) * .pi / 180
                sealStyledText(glyph.display, font: glyph.font, color: seal.color.uiColor, outline: isOutline)
                    .fixedSize()
                    .rotationEffect(.degrees(glyph.angleDegrees))
                    .position(x: box.midX + innerR * sin(radians), y: box.midY - innerR * cos(radians))
            }
        }

        // Center Star / Custom Logo / Built-in Icon
        if seal.centerImage.hasVisibleImage {
            let hasSubTitle = !(seal.textContents[.subTitle]?.content.isEmpty ?? true)
            let yShift = hasSubTitle ? -side * 0.02 + seal.centerImage.offset : seal.centerImage.offset
            SealCenterImageView(config: seal.centerImage, sealColor: seal.color.uiColor)
                .position(x: box.midX, y: box.midY + yShift)
        }

        // Optional lower inner subtitle (e.g., 合同专用章)
        if let subTitle = seal.textContents[.subTitle], !subTitle.content.isEmpty {
            let subW = dividerDiameter * 0.72
            let subH = side * 0.11
            let subY = box.midY + dividerDiameter * 0.25 + (subTitle.offset - 20) * 0.35
            SealLettering(
                title: subTitle,
                layout: .horizontal,
                box: CGRect(x: box.midX - subW / 2, y: subY - subH / 2, width: subW, height: subH)
            )
        }

        // Optional bottom outer serial number (.codeString)
        if let code = seal.textContents[.codeString], !code.content.isEmpty {
            let outerClearR = side * 0.5 - seal.lineWidth - extraBorderPad
            let codeR = (outerClearR + dividerDiameter / 2) / 2 - code.offset * 0.25
            let glyphs = curvedGlyphLayout(
                for: code,
                radius: codeR,
                maxSpanDegrees: 110,
                maxFontSize: side * 0.07
            )
            ForEach(glyphs) { glyph in
                let radians = CGFloat(glyph.angleDegrees) * .pi / 180
                sealStyledText(glyph.display, font: glyph.font, color: seal.color.uiColor, outline: isOutline)
                    .fixedSize()
                    .rotationEffect(.degrees(-glyph.angleDegrees))
                    .position(x: box.midX + codeR * sin(radians), y: box.midY + codeR * cos(radians))
            }
        }
    }

    // MARK: - Cross-Center Banner Face (Double-Line / Solid-Fill / Borderless + Free Angle)

    @ViewBuilder
    private func bannerFace(in box: CGRect) -> some View {
        let side = min(box.width, box.height)
        let tiltDegrees = Double(seal.effectiveBannerAngle)
        let bannerHeight = side * 0.23
        let bannerWidth = side * 0.96
        let bannerLineW = max(3.0, min(6.0, seal.lineWidth * 0.55))
        let variant = seal.effectiveBannerVariant
        let isOutline = seal.outlineText == true
        let hasArcRing = seal.effectiveBorderStyle == .scalloped
            || seal.effectiveBorderStyle == .serrated
            || seal.effectiveBorderStyle == .starRing
        let isPolygonShape = seal.effectiveBorderStyle == .diamond || seal.effectiveBorderStyle == .shield
        let innerCircleDiameter = hasArcRing ? side * 0.50 : side * 0.72

        ZStack {
            // Layer 1: Outer border, inner circle, top/bottom arcs, and optional decorative emblem,
            // with a clean transparent cutout punched where the banner crosses.
            ZStack {
                borderView(in: box)

                if !isPolygonShape {
                    Circle()
                        .strokeBorder(lineWidth: max(2.2, seal.lineWidth * 0.42))
                        .frame(width: innerCircleDiameter, height: innerCircleDiameter)
                        .position(x: box.midX, y: box.midY)
                }

                // Top/bottom arcs & decorative emblems rotate with the banner tilt so arc text never clips
                ZStack {
                    if let topText = seal.textContents[.mainTitle], !topText.content.isEmpty {
                        let arcR = hasArcRing ? side * 0.315 : (seal.effectiveBorderStyle == .shield ? side * 0.335 : (isPolygonShape ? side * 0.28 : side * 0.415))
                        let glyphs = curvedGlyphLayout(
                            for: topText,
                            radius: arcR,
                            maxSpanDegrees: isPolygonShape ? 90 : 128,
                            maxFontSize: side * 0.085
                        )
                        ForEach(glyphs) { glyph in
                            let radians = CGFloat(glyph.angleDegrees) * .pi / 180
                            sealStyledText(glyph.display, font: glyph.font, color: seal.color.uiColor, outline: isOutline)
                                .fixedSize()
                                .rotationEffect(.degrees(glyph.angleDegrees))
                                .position(x: box.midX + arcR * sin(radians), y: box.midY - arcR * cos(radians))
                        }
                    }

                    if let bottomText = seal.textContents[.codeString], !bottomText.content.isEmpty {
                        let arcR = hasArcRing ? side * 0.315 : (isPolygonShape ? side * 0.26 : side * 0.415)
                        let glyphs = curvedGlyphLayout(
                            for: bottomText,
                            radius: arcR,
                            maxSpanDegrees: isPolygonShape ? 90 : 128,
                            maxFontSize: side * 0.085
                        )
                        ForEach(glyphs) { glyph in
                            let radians = CGFloat(glyph.angleDegrees) * .pi / 180
                            sealStyledText(glyph.display, font: glyph.font, color: seal.color.uiColor, outline: isOutline)
                                .fixedSize()
                                .rotationEffect(.degrees(-glyph.angleDegrees))
                                .position(x: box.midX + arcR * sin(radians), y: box.midY + arcR * cos(radians))
                        }
                    }

                    if seal.centerImage.hasVisibleImage {
                        let emblemSize = min(seal.centerImage.side, side * 0.13)
                        let topConfig = ImageConfig(
                            image: seal.centerImage.image,
                            side: emblemSize,
                            offset: 0,
                            customImageData: seal.centerImage.customImageData,
                            tintWithSealColor: seal.centerImage.tintWithSealColor,
                            whiteThreshold: seal.centerImage.whiteThreshold,
                            circularCrop: seal.centerImage.circularCrop
                        )
                        SealCenterImageView(config: topConfig, sealColor: seal.color.uiColor)
                            .position(x: box.midX, y: box.midY - bannerHeight * 0.78)

                        HStack(spacing: 5) {
                            ForEach(0..<3, id: \.self) { _ in
                                Image(systemName: "star.fill")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: side * 0.045, height: side * 0.045)
                            }
                        }
                        .position(x: box.midX, y: box.midY + bannerHeight * 0.78)
                    }
                }
                .rotationEffect(.degrees(tiltDegrees))

                // True transparent cutout band across the full width behind the banner
                Rectangle()
                    .fill(Color.black)
                    .frame(width: side * 1.12, height: bannerHeight)
                    .rotationEffect(.degrees(tiltDegrees))
                    .position(x: box.midX, y: box.midY)
                    .blendMode(.destinationOut)
            }
            .compositingGroup()

            // Layer 2: Banner bar (double-line / solid-fill reverse / borderless)
            Group {
                if variant == .solidFill {
                    ZStack {
                        // Top & bottom thin accent rule outside the solid band
                        Rectangle()
                            .frame(width: bannerWidth, height: max(2.2, bannerLineW * 0.6))
                            .offset(y: -bannerHeight / 2 + bannerLineW * 0.3)
                        Rectangle()
                            .frame(width: bannerWidth, height: max(2.2, bannerLineW * 0.6))
                            .offset(y: bannerHeight / 2 - bannerLineW * 0.3)

                        // Solid ink strip with true knocked-out transparent text
                        ZStack {
                            Rectangle()
                                .frame(width: bannerWidth, height: bannerHeight - bannerLineW * 2.4)
                            if let bannerText = seal.textContents[.subTitle], !bannerText.content.isEmpty {
                                let innerH = bannerHeight - bannerLineW * 2.4
                                let textBox = CGRect(
                                    x: (bannerWidth - bannerWidth * 0.88) / 2,
                                    y: (innerH - innerH * 0.80) / 2,
                                    width: bannerWidth * 0.88,
                                    height: innerH * 0.80
                                )
                                SealLettering(title: bannerText, layout: .horizontal, box: textBox)
                                    .frame(width: bannerWidth, height: innerH)
                                    .foregroundColor(.black)
                                    .blendMode(.destinationOut)
                            }
                        }
                        .compositingGroup()
                    }
                } else {
                    ZStack {
                        if variant == .doubleLine {
                            Rectangle()
                                .frame(width: bannerWidth, height: bannerLineW)
                                .offset(y: -bannerHeight / 2 + bannerLineW / 2)
                            Rectangle()
                                .frame(width: bannerWidth, height: bannerLineW)
                                .offset(y: bannerHeight / 2 - bannerLineW / 2)
                        }

                        if let bannerText = seal.textContents[.subTitle], !bannerText.content.isEmpty {
                            let textBox = CGRect(
                                x: (bannerWidth - bannerWidth * 0.88) / 2,
                                y: (bannerHeight - bannerHeight * 0.74) / 2,
                                width: bannerWidth * 0.88,
                                height: bannerHeight * 0.74
                            )
                            SealLettering(title: bannerText, layout: .horizontal, box: textBox)
                                .frame(width: bannerWidth, height: bannerHeight)
                        }
                    }
                }
            }
            .frame(width: bannerWidth, height: bannerHeight)
            .rotationEffect(.degrees(tiltDegrees))
            .position(x: box.midX, y: box.midY)
        }
    }

    private struct CurvedGlyph: Identifiable {
        let id: Int
        let display: String
        let font: UIFont
        let angleDegrees: Double
    }

    private func curvedGlyphLayout(
        for textConfig: TextConfig,
        radius: CGFloat,
        maxSpanDegrees: CGFloat,
        maxFontSize: CGFloat
    ) -> [CurvedGlyph] {
        let letters = Array(textConfig.content)
        guard !letters.isEmpty, radius > 0 else { return [] }

        func measure(size: CGFloat) -> (displays: [String], fonts: [UIFont], widths: [CGFloat], spacing: CGFloat, totalArc: CGFloat) {
            var displays: [String] = []
            var fonts: [UIFont] = []
            var widths: [CGFloat] = []
            displays.reserveCapacity(letters.count)
            fonts.reserveCapacity(letters.count)
            widths.reserveCapacity(letters.count)

            for ch in letters {
                let resolved = SealScriptSupport.resolve(ch, pickedFont: textConfig.font, size: size)
                let measured = (resolved.display as NSString).size(withAttributes: [.font: resolved.font]).width
                let width = max(measured, ch.isWhitespace ? size * 0.3 : size * 0.22)
                displays.append(resolved.display)
                fonts.append(resolved.font)
                widths.append(width)
            }
            let spacing = max(0, textConfig.wordSpace * 0.35 + size * 0.06)
            let totalArc = widths.reduce(0, +) + CGFloat(max(0, letters.count - 1)) * spacing
            return (displays, fonts, widths, spacing, totalArc)
        }

        let maxArc = radius * maxSpanDegrees * .pi / 180
        var fontSize = min(textConfig.fontSize, maxFontSize)
        var measured = measure(size: fontSize)

        if measured.totalArc > maxArc && measured.totalArc > 0 {
            let ratio = maxArc / measured.totalArc
            fontSize = max(fontSize * ratio, maxFontSize * 0.42)
            measured = measure(size: fontSize)
        }

        let overflowScale = (measured.totalArc > maxArc && measured.totalArc > 0)
            ? (maxArc / measured.totalArc)
            : 1.0

        let effectiveArc = measured.totalArc * overflowScale
        var cursor = -effectiveArc / 2
        var result: [CurvedGlyph] = []
        result.reserveCapacity(letters.count)

        for idx in letters.indices {
            let w = measured.widths[idx] * overflowScale
            let centerArc = cursor + w / 2
            let angleDeg = Double((centerArc / radius) * 180 / .pi)
            result.append(CurvedGlyph(
                id: idx,
                display: measured.displays[idx],
                font: measured.fonts[idx],
                angleDegrees: angleDeg
            ))
            cursor += w + measured.spacing * overflowScale
        }
        return result
    }

    @ViewBuilder
    private func corporateArcPathText(
        for textConfig: TextConfig,
        in box: CGRect,
        radius: CGFloat,
        maxSpanDegrees: CGFloat,
        maxFontSize: CGFloat,
        isBottom: Bool
    ) -> some View {
        PolarWarpedArcText(
            text: textConfig.content,
            font: textConfig.font,
            fontSize: min(textConfig.fontSize, maxFontSize),
            color: seal.color.uiColor,
            geometry: .circle(center: CGPoint(x: box.midX, y: box.midY), radius: radius),
            isBottom: isBottom,
            maxSpanDegrees: maxSpanDegrees,
            opticalArabicBoost: true
        )
    }

    @ViewBuilder
    private func corporateFace(in box: CGRect, innerRing: Bool) -> some View {
        let side = box.width
        if innerRing {
            Circle().strokeBorder(lineWidth: max(2, seal.lineWidth * 0.65))
                .frame(width: side * 0.56, height: side * 0.56)
                .position(x: box.midX, y: box.midY)
        }
        if let company = seal.textContents[.mainTitle] {
            let radius = min(side * 0.40, max(side * 0.33, side * 0.38 + company.offset))
            if company.containsArabic {
                corporateArcPathText(
                    for: company,
                    in: box,
                    radius: radius,
                    maxSpanDegrees: seal.sideSeparator != nil ? 160 : 210,
                    maxFontSize: side * 0.125,
                    isBottom: false
                )
            } else {
                let glyphs = curvedGlyphLayout(
                    for: company,
                    radius: radius,
                    maxSpanDegrees: seal.sideSeparator != nil ? 165 : 260,
                    maxFontSize: side * 0.14
                )
                ForEach(glyphs) { glyph in
                    let radians = CGFloat(glyph.angleDegrees) * .pi / 180
                    Text(verbatim: glyph.display)
                        .font(Font(glyph.font))
                        .fixedSize()
                        .rotationEffect(.degrees(glyph.angleDegrees))
                        .position(x: box.midX + radius * sin(radians), y: box.midY - radius * cos(radians))
                }
            }
        }
        if let separator = seal.sideSeparator, !separator.isEmpty {
            let sepRadius = side * 0.38
            let sepFont = Font.system(size: max(11, side * 0.055), weight: .bold)
            Text(verbatim: separator)
                .font(sepFont)
                .position(x: box.midX - sepRadius, y: box.midY)
            Text(verbatim: separator)
                .font(sepFont)
                .position(x: box.midX + sepRadius, y: box.midY)
        }
        if let role = seal.textContents[.subTitle] {
            SealLettering(title: role, layout: role.layout ?? .rows,
                          box: box.insetBy(dx: side * 0.255, dy: side * 0.255))
        }
        if let bottom = seal.textContents[.codeString], !bottom.content.isEmpty {
            let radius = min(side * 0.40, max(side * 0.33, side * 0.38 - bottom.offset))
            if bottom.containsArabic {
                corporateArcPathText(
                    for: bottom,
                    in: box,
                    radius: radius,
                    maxSpanDegrees: seal.sideSeparator != nil ? 155 : 175,
                    maxFontSize: side * 0.115,
                    isBottom: true
                )
            } else {
                let glyphs = curvedGlyphLayout(
                    for: bottom,
                    radius: radius,
                    maxSpanDegrees: seal.sideSeparator != nil ? 155 : 180,
                    maxFontSize: side * 0.12
                )
                ForEach(glyphs) { glyph in
                    let radians = CGFloat(glyph.angleDegrees) * .pi / 180
                    Text(verbatim: glyph.display)
                        .font(Font(glyph.font))
                        .fixedSize()
                        .rotationEffect(.degrees(-glyph.angleDegrees))
                        .position(x: box.midX + radius * sin(radians), y: box.midY + radius * cos(radians))
                }
            }
        }
    }

    @ViewBuilder
    private func dateFace(in box: CGRect) -> some View {
        let radius = box.width / 2 - seal.lineWidth / 2
        let band = box.height * 0.16
        let halfChord = sqrt(max(0, radius * radius - band * band))
        ForEach([-band, band], id: \.self) { offset in
            Rectangle()
                .frame(width: 2 * halfChord, height: max(2, seal.lineWidth / 2))
                .position(x: box.midX, y: box.midY + offset)
        }
        ForEach([SealContentType.mainTitle, .dateString, .subTitle], id: \.self) { key in
            if let field = seal.textContents[key] {
                let center = key == .dateString ? box.midY : box.midY + (key == .mainTitle ? -1 : 1) * box.height * 0.28
                let width = box.width * (key == .dateString ? 0.86 : 0.61)
                let height = box.height * (key == .dateString ? 0.26 : 0.20)
                SealLettering(title: field, layout: .horizontal,
                              box: CGRect(x: box.midX - width / 2, y: center - height / 2,
                                          width: width, height: height))
            }
        }
    }

    @ViewBuilder
    func contentViewInRect(_ rect: CGRect) -> some View {
        let mainIsArabic = seal.verticalName != true && (seal.textContents[.mainTitle]?.containsArabic == true)
        let codeIsArabic = seal.textContents[.codeString]?.containsArabic == true

        if mainIsArabic, let mainTitle = seal.textContents[.mainTitle] {
            let insetRect = seal.contentRectIn(rect.insetBy(dx: mainTitle.offset + seal.lineWidth, dy: mainTitle.offset + seal.lineWidth))
            let radius = min(insetRect.width, insetRect.height) / 2.0
            if radius > 4 {
                PolarWarpedArcText(
                    text: mainTitle.content,
                    font: mainTitle.font,
                    fontSize: mainTitle.fontSize,
                    color: seal.color.uiColor,
                    geometry: .circle(center: CGPoint(x: insetRect.midX, y: insetRect.midY), radius: radius),
                    isBottom: false,
                    maxSpanDegrees: 200,
                    opticalArabicBoost: true
                )
            }
        }

        if codeIsArabic, let code = seal.textContents[.codeString] {
            let insetRect = rect.insetBy(dx: code.offset + seal.lineWidth, dy: code.offset + seal.lineWidth)
            let radius = min(insetRect.width, insetRect.height) / 2.0
            if radius > 4 {
                PolarWarpedArcText(
                    text: code.content,
                    font: code.font,
                    fontSize: code.fontSize,
                    color: seal.color.uiColor,
                    geometry: .circle(center: CGPoint(x: insetRect.midX, y: insetRect.midY), radius: radius),
                    isBottom: true,
                    maxSpanDegrees: 170,
                    opticalArabicBoost: true
                )
            }
        }

        nonArabicPaths(in: rect, skipMain: mainIsArabic, skipCode: codeIsArabic)
    }

    private func applyOutlineIfNeeded(_ attr: NSAttributedString) -> NSAttributedString {
        guard seal.outlineText == true else { return attr }
        let mutable = NSMutableAttributedString(attributedString: attr)
        mutable.addAttributes([
            .strokeColor: seal.color.uiColor,
            .strokeWidth: 3.2,
            .foregroundColor: UIColor.clear
        ], range: NSRange(location: 0, length: mutable.length))
        return mutable
    }

    private func nonArabicPaths(in rect: CGRect, skipMain: Bool, skipCode: Bool) -> some View {
        var paths: [PathText] = []

        if !skipMain, seal.verticalName != true, let mainTitle = seal.textContents[.mainTitle] {
            let rect = seal.contentRectIn(rect.insetBy(dx: mainTitle.offset + seal.lineWidth, dy: mainTitle.offset + seal.lineWidth))
            let radius = min(rect.width, rect.height) / 2.0
            if radius > 1 {
                let mainText = applyOutlineIfNeeded(SealScriptSupport.attributedString(for: mainTitle.content, pickedFont: mainTitle.font, size: mainTitle.fontSize, color: seal.color.uiColor, kern: mainTitle.wordSpace))
                let degree = Double((mainText.size().width / (2 * .pi * radius)) * 360)
                paths.append(PathText(text: mainText, path: Arc(startAngle: Angle(degrees: 270 - degree / 2.0), endAngle: Angle(degrees: 270 + degree / 2.0), clockwise: false).path(in: rect)))
            }
        }

        if let subTitle = seal.textContents[.subTitle] {
            paths.append(seal.horizontalPathText(for: subTitle, in: rect, yOffset: 35))
        }

        if !skipCode, let code = seal.textContents[.codeString] {
            let rect = rect.insetBy(dx: code.offset + seal.lineWidth, dy: code.offset + seal.lineWidth)
            let radius = min(rect.width, rect.height) / 2.0
            if radius > 1 {
                let codeText = applyOutlineIfNeeded(SealScriptSupport.attributedString(for: code.content, pickedFont: code.font, size: code.fontSize, color: seal.color.uiColor, kern: code.wordSpace))
                let degree = Double((codeText.size().width / (2 * .pi * radius)) * 360)
                paths.append(PathText(text: codeText, path: Arc(startAngle: Angle(degrees: 90 + degree / 2.0), endAngle: Angle(degrees: 90 - degree / 2.0), clockwise: true).path(in: rect)))
            }
        }

        return ForEach(Array(paths.enumerated()), id: \.offset) { _, item in item }
    }
}

struct RoundSealView_Previews: PreviewProvider {
    static var previews: some View {
        RoundSealView(seal: RoundSeal.createDemo())
    }
}

struct RoundSealEditor: View {
    @Binding var seal: RoundSeal

    var body: some View {
        let hasDate = seal.textContents[.dateString] != nil
        let isBilingual = seal.bilingualRing == true
        let isBanner = seal.effectiveBannerStyle != .none
        let isArabicSeal = SealLanguage.current == .arabic || seal.textContents.values.contains(where: { $0.containsArabic })
        VStack(alignment: .leading, spacing: 10) {
            SealEditorContainer(
                textContents: $seal.textContents,
                initialTab: isBanner && seal.textContents[.subTitle] != nil ? .subTitle : .mainTitle,
                titleProvider: { type in
                    if hasDate && type == .mainTitle { return "Seal department".localized() }
                    if hasDate && type == .subTitle { return "Seal signer".localized() }
                    if isBilingual {
                        switch type {
                        case .mainTitle: return "Outer English".localized()
                        case .detail: return "Inner Chinese".localized()
                        default: break
                        }
                    }
                    if isBanner {
                        switch type {
                        case .mainTitle: return "Top arc".localized()
                        case .subTitle: return "Banner text".localized()
                        case .codeString: return "Bottom arc".localized()
                        default: break
                        }
                    }
                    if isArabicSeal && !hasDate && seal.corporateInnerRing != nil {
                        switch type {
                        case .mainTitle: return "Top arc".localized()
                        case .subTitle: return "Center".localized()
                        case .codeString: return "Bottom arc".localized()
                        default: break
                        }
                    }
                    return type.title
                }
            ) {
                VStack(alignment: .leading, spacing: 10) {
                    GeneralConfigView(
                        pickedColor: $seal.color,
                        strokeWidth: $seal.lineWidth,
                        strokeWidthChoose: .init(min: 0, max: 10, theStep: 1),
                        centerImageSide: $seal.centerImage.side,
                        centerImageSideChoose: seal.centerImage.image == .none ? nil : .init(min: 20, max: 120, theStep: 1),
                        centerImage: seal.supportsCenterIconPicker ? $seal.centerImage : nil,
                        carvingStyle: seal.supportsCarvingToggle ? Binding($seal.carvingStyle, default: .yang) : nil,
                        distressed: Binding($seal.distressed, default: false),
                        distressedIntensity: Binding($seal.distressedIntensity, default: 0.6),
                        distressedWear: Binding($seal.distressedWear, default: seal.distressedIntensity ?? 0.6),
                        distressedScratch: Binding($seal.distressedScratch, default: (seal.distressedIntensity ?? 0.6) * 0.55),
                        distressedSmudge: Binding($seal.distressedSmudge, default: (seal.distressedIntensity ?? 0.6) * 0.65),
                        tiltAngle: Binding($seal.tiltAngle, default: 0),
                        outlineText: seal.supportsBorderStylePicker ? Binding($seal.outlineText, default: false) : nil,
                        physicalWidthMm: $seal.physicalWidthMm,
                        physicalHeightMm: $seal.physicalHeightMm,
                        defaultPhysicalSizeMm: seal.defaultPhysicalSizeMm,
                        physicalAspectRatio: seal.widthAspectHeight,
                        physicalSizePresetsMm: [18, 30, 38, 40, 42, 45]
                    )

                    if seal.supportsBilingualToggle {
                        VStack(alignment: .leading, spacing: 8) {
                            Toggle(
                                "Bilingual dual-ring".localized(),
                                isOn: Binding(
                                    get: { seal.bilingualRing == true },
                                    set: { enabled in
                                        seal.bilingualRing = enabled ? true : nil
                                        if enabled {
                                            seal.bannerStyle = .none
                                            if seal.textContents[.detail] == nil {
                                                let defaultZh = SealLanguage.current == .traditional ? "超級酷炫科技有限公司" : "超级酷炫科技有限公司"
                                                seal.textContents[.detail] = .init(
                                                    content: defaultZh,
                                                    font: SealLanguage.current == .traditional ? .songtiTC : .songtiSC,
                                                    fontSize: 25,
                                                    fontSizeRange: .init(min: 14, max: 45, theStep: 1),
                                                    offset: 0,
                                                    offsetRange: .init(min: -20, max: 30, theStep: 1),
                                                    wordSpace: 3
                                                )
                                            }
                                        } else {
                                            seal.textContents.removeValue(forKey: .detail)
                                        }
                                    }
                                )
                            )
                            .font(.subheadline)

                            if seal.bilingualRing == true {
                                HStack {
                                    Text("Inner ring size".localizedWithColon())
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Slider(
                                        value: Binding(
                                            get: { seal.effectiveInnerRingRatio },
                                            set: { seal.innerRingRatio = $0 }
                                        ),
                                        in: 0.48...0.78,
                                        step: 0.01
                                    )
                                    Text("\(Int(round(seal.effectiveInnerRingRatio * 100)))%")
                                        .font(.caption.monospacedDigit())
                                        .foregroundColor(.secondary)
                                }

                                Button(action: {
                                    guard var outer = seal.textContents[.mainTitle],
                                          var inner = seal.textContents[.detail] else { return }
                                    let tmpText = outer.content
                                    let tmpFont = outer.font
                                    outer.content = inner.content
                                    outer.font = inner.font
                                    inner.content = tmpText
                                    inner.font = tmpFont
                                    seal.textContents[.mainTitle] = outer
                                    seal.textContents[.detail] = inner
                                }) {
                                    Label("Swap outer & inner".localized(), systemImage: "arrow.up.arrow.down")
                                        .font(.caption.weight(.medium))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Color.secondary.opacity(0.14))
                                        .cornerRadius(8)
                                }
                            }
                        }
                        .padding(8)
                        .background(Color.secondary.opacity(0.06))
                        .cornerRadius(8)
                    }

                    if seal.supportsBorderStylePicker {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Border style".localizedWithColon())
                                .font(.subheadline)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(RoundSealBorderStyle.allCases, id: \.self) { style in
                                        let selected = seal.effectiveBorderStyle == style
                                        Button(action: {
                                            seal.borderStyle = style
                                            seal.doubleOuterRing = (style == .doubleRing)
                                            if style.supportsTeethCount {
                                                seal.borderTeethCount = style.defaultTeethCount
                                            }
                                        }) {
                                            Text(verbatim: style.title)
                                                .font(.caption.weight(.medium))
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                                .background(selected ? Color.accentColor : Color.secondary.opacity(0.14))
                                                .foregroundColor(selected ? Color(UIColor.systemBackground) : .primary)
                                                .cornerRadius(8)
                                        }
                                    }
                                }
                            }

                            if seal.effectiveBorderStyle.supportsTeethCount {
                                let countBinding = Binding<Double>(
                                    get: { Double(seal.borderTeethCount ?? seal.effectiveBorderStyle.defaultTeethCount) },
                                    set: { seal.borderTeethCount = Int(round($0)) }
                                )
                                HStack {
                                    Text("Border teeth count".localizedWithColon())
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Slider(value: countBinding, in: 12...60, step: 2)
                                    Text("\(Int(round(countBinding.wrappedValue)))")
                                        .font(.caption.monospacedDigit())
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }

                    if seal.supportsBannerToggle {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Banner style".localizedWithColon())
                                .font(.subheadline)
                            Picker("", selection: Binding(
                                get: { seal.effectiveBannerStyle },
                                set: { newStyle in
                                    seal.bannerStyle = newStyle
                                    if newStyle != .none {
                                        if seal.textContents[.subTitle] == nil {
                                            seal.textContents[.subTitle] = .init(
                                                content: SealLanguage.current == .english ? "CERTIFIED" : "已审核",
                                                font: SealLanguage.current == .english ? .arial : .songtiSC,
                                                fontSize: 42,
                                                fontSizeRange: .init(min: 20, max: 64, theStep: 1),
                                                offset: 0,
                                                offsetRange: .init(min: -20, max: 20, theStep: 1),
                                                isBold: true
                                            )
                                        }
                                        seal.bannerAngle = newStyle == .tilted ? (seal.bannerAngle ?? -14) : 0
                                    }
                                }
                            )) {
                                ForEach(RoundSealBannerStyle.allCases, id: \.self) { mode in
                                    Text(mode.title).tag(mode)
                                }
                            }
                            .pickerStyle(SegmentedPickerStyle())

                            if seal.effectiveBannerStyle != .none {
                                Picker("", selection: Binding(
                                    get: { seal.effectiveBannerVariant },
                                    set: { seal.bannerVariant = $0 }
                                )) {
                                    ForEach(RoundSealBannerVariant.allCases, id: \.self) { variant in
                                        Text(variant.title).tag(variant)
                                    }
                                }
                                .pickerStyle(SegmentedPickerStyle())

                                HStack {
                                    Text("Banner angle".localizedWithColon())
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Slider(
                                        value: Binding(
                                            get: { seal.effectiveBannerAngle },
                                            set: { newVal in
                                                seal.bannerAngle = newVal
                                                seal.bannerStyle = abs(newVal) > 0.5 ? .tilted : .horizontal
                                            }
                                        ),
                                        in: -35...35,
                                        step: 1
                                    )
                                    Text("\(Int(round(seal.effectiveBannerAngle)))°")
                                        .font(.caption.monospacedDigit())
                                        .frame(width: 34, alignment: .trailing)
                                }
                            }
                        }
                    }
                }
            }

            if isArabicSeal {
                MENAQuickEditorSection(
                    textContents: $seal.textContents,
                    showDateControls: hasDate,
                    showArcControls: !hasDate && seal.textContents[.codeString] != nil,
                    sideSeparator: $seal.sideSeparator,
                    insertTarget: .subTitle
                )
            } else if hasDate {
                let reiwaYear = SealDateHelper.reiwaYearLabel() ?? ""
                HStack(spacing: 8) {
                    Button("Western date".localized()) {
                        seal.textContents[.dateString]?.content = SealDateHelper.westernDot()
                    }
                    .font(.caption.weight(.medium))
                    Button(String(format: "Reiwa short".localized(), reiwaYear)) {
                        seal.textContents[.dateString]?.content = SealDateHelper.reiwaShort()
                    }
                    .font(.caption.weight(.medium))
                    Button(String(format: "Reiwa full".localized(), reiwaYear)) {
                        seal.textContents[.dateString]?.content = SealDateHelper.reiwaFull()
                    }
                    .font(.caption.weight(.medium))
                }
            }
        }
    }
}

struct RoundSealEditor_Previews: PreviewProvider {
    @State static var seal = RoundSeal.createDemo()

    static var previews: some View {
        VStack {
            RoundSealView(seal: seal)
            RoundSealEditor(seal: $seal)
            Spacer()
        }
    }
}
