//
//  EllipseSealView.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import PathText
import SwiftUI

struct EllipseSealView: View {
    let ellipseSealHeight: CGFloat = 240
    var seal: EllipseSeal

    var body: some View {
        ZStack {
            if seal.portraitName == true, seal.carvingStyle == .yin, let name = seal.textContents[.mainTitle] {
                CarvedSealArtworkView(
                    kind: .ellipse,
                    size: CGSize(width: ellipseSealHeight * seal.widthAspectHeight, height: ellipseSealHeight),
                    color: seal.color.uiColor,
                    lineWidth: seal.lineWidth,
                    carvingStyle: .yin,
                    frameStyle: .single,
                    distressed: seal.distressed == true,
                    title: name,
                    layout: .vertical,
                    code: nil
                )
            } else {
                GeometryReader { proxy in
                    seal.shape.shape
                        .strokeBorder(lineWidth: seal.lineWidth)

                    if seal.doubleOuterRing == true {
                        let gap = max(4, seal.lineWidth + 3)
                        Ellipse()
                            .strokeBorder(lineWidth: max(1.5, seal.lineWidth * 0.45))
                            .padding(gap)
                    }

                    if seal.bilingualRing == true {
                        bilingualEllipseFace(in: proxy.frame(in: .local))
                    } else {
                        if seal.centerImage.hasVisibleImage {
                            SealCenterImageView(config: seal.centerImage, sealColor: seal.color.uiColor)
                                .position(x: proxy.size.width / 2.0,
                                          y: proxy.size.height / 2.0 + seal.centerImage.offset)
                        }

                        if seal.portraitName == true, let name = seal.textContents[.mainTitle] {
                            let box = proxy.frame(in: .local)
                            SealLettering(title: name, layout: .vertical,
                                          box: box.insetBy(dx: box.width * 0.16, dy: box.height * 0.13))
                        } else {
                            contentViewInRect(proxy.frame(in: .local))
                        }
                    }
                }
                .foregroundColor(Color(seal.color.uiColor))
                .sealTilted(angle: seal.tiltAngle)
                .sealDistressed(
                    enabled: seal.distressed == true,
                    text: seal.textContents[.mainTitle]?.content,
                    fallback: "ellipse",
                    intensity: seal.distressedIntensity ?? 0.6,
                    wear: seal.distressedWear,
                    scratch: seal.distressedScratch,
                    smudge: seal.distressedSmudge
                )
            }
        }
        .frame(idealWidth: ellipseSealHeight * seal.widthAspectHeight, idealHeight: ellipseSealHeight)
        .fixedSize(horizontal: true, vertical: true)
        .environment(\.layoutDirection, .leftToRight)
    }

    @ViewBuilder
    private func bilingualEllipseFace(in box: CGRect) -> some View {
        let ratio = seal.effectiveInnerRingRatio
        let innerW = box.width * ratio
        let innerH = box.height * ratio
        let innerRect = CGRect(
            x: box.midX - innerW / 2,
            y: box.midY - innerH / 2,
            width: innerW,
            height: innerH
        )

        Ellipse()
            .strokeBorder(lineWidth: max(2.0, seal.lineWidth * 0.55))
            .frame(width: innerW, height: innerH)
            .position(x: box.midX, y: box.midY)

        // Outer English top arc (.mainTitle)
        if let english = seal.textContents[.mainTitle], !english.content.isEmpty {
            let rxOuter = (box.width / 2 - seal.lineWidth + innerW / 2) / 2
            let ryOuter = (box.height / 2 - seal.lineWidth + innerH / 2) / 2
            let outerRect = CGRect(x: box.midX - rxOuter, y: box.midY - ryOuter, width: rxOuter * 2, height: ryOuter * 2)
            let attr = SealScriptSupport.attributedString(
                for: english.content,
                pickedFont: english.font,
                size: english.fontSize,
                color: seal.color.uiColor,
                kern: english.wordSpace
            )
            PathText(text: attr, path: centeredTitlePath(in: outerRect, textWidth: attr.size().width))
        }

        // Inner Chinese top arc (.detail)
        if let chinese = seal.textContents[.detail], !chinese.content.isEmpty {
            let rxInner = max(16, innerW / 2 - chinese.fontSize * 0.68 - 4)
            let ryInner = max(16, innerH / 2 - chinese.fontSize * 0.68 - 4)
            let arcRect = CGRect(x: box.midX - rxInner, y: box.midY - ryInner, width: rxInner * 2, height: ryInner * 2)
            let attr = SealScriptSupport.attributedString(
                for: chinese.content,
                pickedFont: chinese.font,
                size: chinese.fontSize,
                color: seal.color.uiColor,
                kern: chinese.wordSpace
            )
            PathText(text: attr, path: centeredTitlePath(in: arcRect, textWidth: attr.size().width))
        }

        // Center Star / Logo
        if seal.centerImage.hasVisibleImage {
            let hasSub = !(seal.textContents[.subTitle]?.content.isEmpty ?? true)
            let yShift = hasSub ? -innerH * 0.04 + seal.centerImage.offset : seal.centerImage.offset
            SealCenterImageView(config: seal.centerImage, sealColor: seal.color.uiColor)
                .position(x: box.midX, y: box.midY + yShift)
        }

        // Optional inner lower subtitle (e.g. 报关专用章 / 合同专用章)
        if let sub = seal.textContents[.subTitle], !sub.content.isEmpty {
            let subW = innerRect.width * 0.72
            let subH = innerRect.height * 0.24
            let subY = box.midY + innerRect.height * 0.26 + (sub.offset - 20) * 0.3
            SealLettering(
                title: sub,
                layout: .horizontal,
                box: CGRect(x: box.midX - subW / 2, y: subY - subH / 2, width: subW, height: subH)
            )
        }

        // Optional outer bottom serial code (.codeString)
        if let code = seal.textContents[.codeString], !code.content.isEmpty {
            let rxOuter = (box.width / 2 - seal.lineWidth + innerW / 2) / 2
            let ryOuter = (box.height / 2 - seal.lineWidth + innerH / 2) / 2
            let outerRect = CGRect(x: box.midX - rxOuter, y: box.midY - ryOuter, width: rxOuter * 2, height: ryOuter * 2)
            let attr = SealScriptSupport.attributedString(
                for: code.content,
                pickedFont: code.font,
                size: code.fontSize,
                color: seal.color.uiColor,
                kern: code.wordSpace
            )
            PathText(text: attr, path: centeredBottomPath(in: outerRect, textWidth: attr.size().width))
        }
    }

    @ViewBuilder
    func contentViewInRect(_ rect: CGRect) -> some View {
        let mainIsArabic = seal.textContents[.mainTitle]?.containsArabic == true
        let codeIsArabic = seal.textContents[.codeString]?.containsArabic == true

        if mainIsArabic, let mainTitle = seal.textContents[.mainTitle] {
            let inset = seal.contentRectIn(rect.insetBy(
                dx: (seal.lineWidth + mainTitle.offset) * seal.widthAspectHeight * 0.9,
                dy: seal.lineWidth + mainTitle.offset
            ))
            PolarWarpedArcText(
                text: mainTitle.content,
                font: mainTitle.font,
                fontSize: mainTitle.fontSize,
                color: seal.color.uiColor,
                geometry: .ellipse(center: CGPoint(x: inset.midX, y: inset.midY), rx: inset.width / 2, ry: inset.height / 2),
                isBottom: false,
                maxSpanDegrees: seal.sideSeparator != nil ? 150 : 170,
                opticalArabicBoost: true
            )
        }

        if codeIsArabic, let code = seal.textContents[.codeString] {
            let codeRect = rect.insetBy(
                dx: (code.offset + seal.lineWidth) * seal.widthAspectHeight * 0.9,
                dy: code.offset + seal.lineWidth
            )
            PolarWarpedArcText(
                text: code.content,
                font: code.font,
                fontSize: code.fontSize,
                color: seal.color.uiColor,
                geometry: .ellipse(center: CGPoint(x: codeRect.midX, y: codeRect.midY), rx: codeRect.width / 2, ry: codeRect.height / 2),
                isBottom: true,
                maxSpanDegrees: seal.sideSeparator != nil ? 145 : 160,
                opticalArabicBoost: true
            )
        }

        if let separator = seal.sideSeparator, !separator.isEmpty {
            let insetX = (seal.lineWidth + 22) * seal.widthAspectHeight * 0.72
            let sepFont = Font.system(size: 14, weight: .bold)
            Text(verbatim: separator)
                .font(sepFont)
                .position(x: rect.minX + insetX, y: rect.midY)
            Text(verbatim: separator)
                .font(sepFont)
                .position(x: rect.maxX - insetX, y: rect.midY)
        }

        nonArabicEllipsePaths(in: rect, skipMain: mainIsArabic, skipCode: codeIsArabic)
    }

    private func nonArabicEllipsePaths(in rect: CGRect, skipMain: Bool, skipCode: Bool) -> some View {
        var paths: [PathText] = []

        if !skipMain, let mainTitle = seal.textContents[.mainTitle] {
            let rect = seal.contentRectIn(rect.insetBy(
                dx: (seal.lineWidth + mainTitle.offset) * seal.widthAspectHeight * 0.9,
                dy: seal.lineWidth + mainTitle.offset
            ))
            let mainText = SealScriptSupport.attributedString(
                for: mainTitle.content,
                pickedFont: mainTitle.font,
                size: mainTitle.fontSize,
                color: seal.color.uiColor,
                kern: mainTitle.wordSpace
            )
            paths.append(PathText(text: mainText, path: centeredTitlePath(in: rect, textWidth: mainText.size().width)))
        }

        if let dateTitle = seal.textContents[.dateString] {
            paths.append(seal.horizontalPathText(for: dateTitle, in: rect, yOffset: -6))
        }

        if let subTitle = seal.textContents[.subTitle] {
            paths.append(seal.horizontalPathText(for: subTitle, in: rect, yOffset: 35))
        }

        if let thirdString = seal.textContents[.detail] {
            paths.append(seal.horizontalPathText(for: thirdString, in: rect))
        }

        if !skipCode, let code = seal.textContents[.codeString] {
            let codeRect = rect.insetBy(
                dx: (code.offset + seal.lineWidth) * seal.widthAspectHeight * 0.9,
                dy: code.offset + seal.lineWidth
            )
            let codeText = SealScriptSupport.attributedString(
                for: code.content,
                pickedFont: code.font,
                size: code.fontSize,
                color: seal.color.uiColor,
                kern: code.wordSpace
            )
            paths.append(PathText(text: codeText, path: centeredBottomPath(in: codeRect, textWidth: codeText.size().width)))
        }

        return ForEach(Array(paths.enumerated()), id: \.offset) { _, item in item }
    }

    private func centeredTitlePath(in rect: CGRect, textWidth: CGFloat) -> Path {
        let a = rect.width / 2
        let b = rect.height / 2
        guard a > 0, b > 0, textWidth > 0 else { return Path() }

        // Ramanujan's perimeter approximation converts the title width to an arc fraction.
        let perimeter = CGFloat.pi * (3 * (a + b) - sqrt((3 * a + b) * (a + 3 * b)))
        let halfSpan = min(textWidth / (2 * perimeter), 0.35)
        let ellipse = Ellipse().path(in: rect)
        // The top is at 3/4 of the path. Longer titles cross its seam on the right.
        var path = ellipse.trimmedPath(from: 0.75 - halfSpan, to: 1)
        if halfSpan > 0.25 {
            path.addPath(ellipse.trimmedPath(from: 0, to: halfSpan - 0.25))
        }
        return path
    }

    private func centeredBottomPath(in rect: CGRect, textWidth: CGFloat) -> Path {
        let a = rect.width / 2
        let b = rect.height / 2
        guard a > 0, b > 0, textWidth > 0 else { return Path() }

        let perimeter = CGFloat.pi * (3 * (a + b) - sqrt((3 * a + b) * (a + 3 * b)))
        let halfSpan = min(textWidth / (2 * perimeter), 0.22)
        let trimmed = Ellipse().path(in: rect).trimmedPath(from: 0.25 - halfSpan, to: 0.25 + halfSpan)
        let bez = UIBezierPath.reversing(.init(cgPath: trimmed.cgPath))()
        return Path(bez.cgPath)
    }
}

struct EllipseSealView_Previews: PreviewProvider {
    static var previews: some View {
        EllipseSealView(seal: EllipseSeal.createDemo())
    }
}

struct EllipseSealEditor: View {
    @Binding var seal: EllipseSeal

    var body: some View {
        let isArabicSeal = SealLanguage.current == .arabic || seal.textContents.values.contains(where: { $0.containsArabic })
        let isBilingual = seal.bilingualRing == true
        VStack(alignment: .leading, spacing: 10) {
            SealEditorContainer(
                textContents: $seal.textContents,
                titleProvider: { type in
                    if isBilingual {
                        switch type {
                        case .mainTitle: return "Outer English".localized()
                        case .detail: return "Inner Chinese".localized()
                        default: break
                        }
                    }
                    if isArabicSeal {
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
                        centerImage: seal.portraitName == true ? nil : $seal.centerImage,
                        carvingStyle: seal.portraitName == true ? Binding($seal.carvingStyle, default: .yang) : nil,
                        distressed: Binding($seal.distressed, default: false),
                        distressedIntensity: Binding($seal.distressedIntensity, default: 0.6),
                        distressedWear: Binding($seal.distressedWear, default: seal.distressedIntensity ?? 0.6),
                        distressedScratch: Binding($seal.distressedScratch, default: (seal.distressedIntensity ?? 0.6) * 0.55),
                        distressedSmudge: Binding($seal.distressedSmudge, default: (seal.distressedIntensity ?? 0.6) * 0.65),
                        tiltAngle: Binding($seal.tiltAngle, default: 0),
                        physicalWidthMm: $seal.physicalWidthMm,
                        physicalHeightMm: $seal.physicalHeightMm,
                        defaultPhysicalSizeMm: seal.defaultPhysicalSizeMm,
                        physicalAspectRatio: seal.widthAspectHeight,
                        physicalSizePresetsMm: seal.portraitName == true ? [14, 16, 18, 20, 24] : [35, 40, 45, 50, 55]
                    )

                    if seal.portraitName != true {
                        Toggle("Double outer ring".localized(), isOn: Binding($seal.doubleOuterRing, default: false))
                            .font(.subheadline)

                        VStack(alignment: .leading, spacing: 8) {
                            Toggle(
                                "Bilingual dual-ring".localized(),
                                isOn: Binding(
                                    get: { seal.bilingualRing == true },
                                    set: { enabled in
                                        seal.bilingualRing = enabled ? true : nil
                                        if enabled {
                                            if seal.textContents[.detail] == nil {
                                                let defaultZh = SealLanguage.current == .traditional ? "超級酷炫科技有限公司" : "超级酷炫科技有限公司"
                                                seal.textContents[.detail] = .init(
                                                    content: defaultZh,
                                                    font: SealLanguage.current == .traditional ? .songtiTC : .songtiSC,
                                                    fontSize: 20,
                                                    fontSizeRange: .init(min: 12, max: 36, theStep: 1),
                                                    offset: 0,
                                                    offsetRange: .init(min: -15, max: 20, theStep: 1),
                                                    wordSpace: 2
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
                                        in: 0.50...0.76,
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
                }
            }

            if isArabicSeal {
                MENAQuickEditorSection(
                    textContents: $seal.textContents,
                    showDateControls: seal.textContents[.dateString] != nil,
                    showArcControls: seal.textContents[.codeString] != nil,
                    sideSeparator: $seal.sideSeparator,
                    insertTarget: .subTitle
                )
            }
        }
    }
}

struct EllipseSealEditor_Previews: PreviewProvider {
    @State static var seal = EllipseSeal.createDemo()

    static var previews: some View {
        VStack {
            EllipseSealView(seal: seal)
            EllipseSealEditor(seal: $seal)
            Spacer()
        }
    }
}
