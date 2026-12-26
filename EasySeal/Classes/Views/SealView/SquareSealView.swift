//
//  SquareSealView.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import SwiftUI

struct SquareSealView: View {
    var seal: SquareSeal

    private var usesCarvedArtwork: Bool {
        guard let title = seal.textContents[.mainTitle] else { return false }
        return seal.carvingStyle == .yin
            || seal.organicFrame == true
            || (seal.artMotif != nil && seal.artMotif != .none)
            || (seal.frameStyle != nil && seal.frameStyle != .single)
            || title.font == .sealScript
    }

    var body: some View {
        ZStack {
            if usesCarvedArtwork, let title = seal.textContents[.mainTitle] {
                CarvedSealArtworkView(
                    kind: .square,
                    size: CGSize(width: 200, height: 200),
                    color: seal.color.uiColor,
                    lineWidth: seal.lineWidth,
                    carvingStyle: seal.carvingStyle ?? .yang,
                    frameStyle: seal.frameStyle ?? .single,
                    distressed: seal.distressed == true,
                    distressedWear: seal.distressedWear ?? 0.6,
                    distressedScratch: seal.distressedScratch ?? 0.35,
                    distressedSmudge: seal.distressedSmudge ?? 0.4,
                    organicFrame: seal.organicFrame == true,
                    artMotif: seal.artMotif ?? .none,
                    title: title,
                    layout: title.layout ?? .columns,
                    code: seal.textContents[.codeString]
                )
            } else {
                GeometryReader { proxy in
                    seal.boaderPathIn(proxy.frame(in: .local))
                        .strokedPath(.init(lineWidth: seal.lineWidth))
                    contentViewInRect(proxy.frame(in: .local))
                }
                .foregroundColor(Color(seal.color.uiColor))
                .sealDistressed(
                    enabled: seal.distressed == true,
                    text: seal.textContents[.mainTitle]?.content,
                    fallback: "square",
                    wear: seal.distressedWear,
                    scratch: seal.distressedScratch,
                    smudge: seal.distressedSmudge
                )
            }
        }
        .frame(idealWidth: 200, idealHeight: 200, alignment: .center)
        .fixedSize(horizontal: true, vertical: true)
        .environment(\.layoutDirection, .leftToRight)
    }

    @ViewBuilder
    func contentViewInRect(_ rect: CGRect) -> some View {
        let mainRect = seal.textContents.count > 1 ? CGRect(x: rect.origin.x, y: rect.origin.y, width: rect.width, height: rect.height - 20) : rect
        if let title = seal.textContents[.mainTitle], title.layout != nil || title.prefersHorizontalFlow {
            let inset = seal.lineWidth + 6
            SealLettering(title: title, layout: title.layout ?? .horizontal,
                          box: mainRect.insetBy(dx: inset, dy: inset))
        } else if let main = seal.verticalTitleView(in: mainRect, type: .mainTitle) {
            main
        }

        let size = seal.contentSizeIn(rect.size)
        if let code = seal.normalTitleView(type: .codeString, width: size.width, offset: size.height / 2.0 - 20) {
            code
        }
    }
}

struct SquareSealView_Previews: PreviewProvider {
    static var previews: some View {
        SquareSealView(seal: SquareSeal.createDemo())
    }
}

struct SquareSealEditor: View {
    @Binding var seal: SquareSeal

    var body: some View {
        SealEditorContainer(textContents: $seal.textContents) {
            VStack(alignment: .leading, spacing: 10) {
                GeneralConfigView(
                    pickedColor: $seal.color,
                    strokeWidth: $seal.lineWidth,
                    strokeWidthChoose: .init(min: 0, max: 20, theStep: 1),
                    centerImageSide: .constant(0),
                    carvingStyle: Binding($seal.carvingStyle, default: .yang),
                    frameStyle: Binding($seal.frameStyle, default: .single),
                    distressed: Binding($seal.distressed, default: false),
                    distressedWear: Binding($seal.distressedWear, default: 0.6),
                    distressedScratch: Binding($seal.distressedScratch, default: 0.35),
                    distressedSmudge: Binding($seal.distressedSmudge, default: 0.4),
                    physicalWidthMm: $seal.physicalWidthMm,
                    physicalHeightMm: $seal.physicalHeightMm,
                    defaultPhysicalSizeMm: seal.defaultPhysicalSizeMm,
                    physicalAspectRatio: seal.widthAspectHeight,
                    physicalSizePresetsMm: [15, 18, 20, 24, 27, 30]
                )

                Toggle("Organic stone frame".localized(), isOn: Binding(
                    get: { seal.organicFrame == true },
                    set: { enabled in
                        seal.organicFrame = enabled ? true : nil
                        if enabled { seal.carvingStyle = .yin }
                    }
                ))
                .font(.subheadline)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Art motif".localizedWithColon())
                        .font(.subheadline)
                    Picker("", selection: Binding($seal.artMotif, default: .none)) {
                        ForEach(SealArtMotif.allCases, id: \.self) { motif in
                            Text(motif.title).tag(motif)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }
            }
        }
    }
}

struct SquareSealEditor_Previews: PreviewProvider {
    @State static var seal = SquareSeal.createDemo()

    static var previews: some View {
        VStack {
            SquareSealView(seal: seal)
            SquareSealEditor(seal: $seal)
            Spacer()
        }
    }
}
