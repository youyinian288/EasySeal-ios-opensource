//
//  TriangleSealView.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import SwiftUI

struct TriangleSealView: View {
    let sealHeight: CGFloat = 250
    var seal: TriangleSeal

    private var rotatedTriangle: some InsettableShape {
        seal.shape.shape.rotation(.init(radians: seal.isThirdSideUp ? .pi : 0))
    }

    var body: some View {
        ZStack {
            GeometryReader { proxy in
                rotatedTriangle.strokeBorder(lineWidth: seal.lineWidth, antialiased: true)
                contentViewInRect(proxy.frame(in: .local))
            }
            .clipShape(rotatedTriangle)
            .foregroundColor(Color(seal.color.uiColor))
            .sealDistressed(
                enabled: seal.distressed == true,
                text: seal.textContents[.mainTitle]?.content,
                fallback: "triangle",
                wear: seal.distressedWear,
                scratch: seal.distressedScratch,
                smudge: seal.distressedSmudge
            )
        }
        .frame(idealWidth: sealHeight * seal.widthAspectHeight, idealHeight: sealHeight)
        .fixedSize(horizontal: true, vertical: true)
        .environment(\.layoutDirection, .leftToRight)
    }

    @ViewBuilder
    private func titleView(in rect: CGRect, type: SealContentType, offset: CGFloat) -> some View {
        if let title = seal.textContents[type] {
            let text = SealScriptSupport.attributedString(
                for: title.content.bidiIsolatedForArabic(),
                pickedFont: title.font,
                size: title.fontSize,
                color: seal.color.uiColor,
                kern: title.containsArabic ? 0 : title.wordSpace
            )
            AttributedLabel(attributedText: text, width: rect.width / 2.0, alignment: .center)
                .offset(.init(width: 0, height: title.offset + offset))
        }
    }

    private func divider(yOffset: CGFloat = 0) -> some View {
        HorizontalLine()
            .strokeBorder(lineWidth: seal.lineWidth, antialiased: true)
            .offset(.init(width: 0, height: yOffset))
    }

    @ViewBuilder
    func contentViewInRect(_ rect: CGRect) -> some View {
        let sign: CGFloat = seal.isThirdSideUp ? -1 : 1
        switch seal.subType {
        case .single:
            titleView(in: rect, type: .mainTitle, offset: 0)
        case .twoAspectOne:
            divider(yOffset: sign * sealHeight / 6.0)
            titleView(in: rect, type: .mainTitle, offset: seal.isThirdSideUp ? sealHeight / 14.0 : -sealHeight / 6.0)
            titleView(in: rect, type: .subTitle, offset: seal.isThirdSideUp ? -sealHeight * 0.30 : sealHeight * 0.30)
        case .oneOneTwoAspect:
            divider()
            divider(yOffset: sign * sealHeight / 5.0)
            titleView(in: rect, type: .mainTitle, offset: sealHeight * (seal.isThirdSideUp ? -2.0 / 5.0 : -1.0 / 4.0))
            titleView(in: rect, type: .subTitle, offset: sealHeight * (seal.isThirdSideUp ? -1.0 / 4.0 : 0))
            titleView(in: rect, type: .detail, offset: sealHeight * (seal.isThirdSideUp ? 1.0 / 9.0 : 1.0 / 6.0))
        }
    }
}

struct TriangleSealView_Previews: PreviewProvider {
    static var previews: some View {
        TriangleSealView(seal: TriangleSeal.createDemo())
    }
}

struct TriangleSealEditor: View {
    @Binding var seal: TriangleSeal

    var body: some View {
        SealEditorContainer(textContents: $seal.textContents) {
            GeneralConfigView(
                pickedColor: $seal.color,
                strokeWidth: $seal.lineWidth,
                strokeWidthChoose: .init(min: 0, max: 20, theStep: 1),
                centerImageSide: .constant(0),
                distressed: Binding($seal.distressed, default: false),
                distressedWear: Binding($seal.distressedWear, default: 0.6),
                distressedScratch: Binding($seal.distressedScratch, default: 0.35),
                distressedSmudge: Binding($seal.distressedSmudge, default: 0.4),
                physicalWidthMm: $seal.physicalWidthMm,
                physicalHeightMm: $seal.physicalHeightMm,
                defaultPhysicalSizeMm: seal.defaultPhysicalSizeMm,
                physicalAspectRatio: seal.widthAspectHeight,
                physicalSizePresetsMm: [30, 35, 40, 45, 50]
            )
        }
    }
}

struct TriangleSealEditor_Previews: PreviewProvider {
    @State static var seal = TriangleSeal.createDemoWith(thirdSideUp: true, subType: .twoAspectOne)

    static var previews: some View {
        VStack {
            TriangleSealView(seal: seal)
            TriangleSealEditor(seal: $seal)
            Spacer()
        }
    }
}
