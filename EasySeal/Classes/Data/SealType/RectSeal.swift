//
//  File.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import SwiftUI

struct SealTableRow: Codable, Equatable, Identifiable {
    var id: String = UUID().uuidString
    var label: String
    var value: String
}

struct RectSeal: SealType {
    static func createDemo() -> RectSeal {
        let sample = SealLanguage.current.defaultSample
        return RectSeal.init(color: .red, lineWidth: 5, textContents: [
            
            .mainTitle: .init(content: sample.company, font: sample.font, fontSize: 35, fontSizeRange: .init(min: 20, max: 100, theStep: 1), offset: 0, offsetRange: .init(min: 0, max: 70, theStep: 1)),
            .codeString:.init(content: "1234567890102", font: .songtiSC, fontSize: 25, fontSizeRange: .init(min: 10, max: 40, theStep: 1), offset: 0, offsetRange: .init(min: 0, max: 50, theStep: 1))
            
        ], widthAspectHeight: 2.0/3.0)
    }
    
    static var sealShape: SealShape {
        return .rect
    }
    
    var color: PickedColor  = .red
    var lineWidth: CGFloat  = 10
    var textContents: [SealContentType:TextConfig]
    var widthAspectHeight: CGFloat = 2.0/3.0
    var carvingStyle: SealCarvingStyle? = nil
    var frameStyle: SealFrameStyle? = nil
    var organicFrame: Bool? = nil
    var artMotif: SealArtMotif? = nil
    var distressed: Bool? = nil
    var distressedWear: CGFloat? = nil
    var distressedScratch: CGFloat? = nil
    var distressedSmudge: CGFloat? = nil
    var tableRows: [SealTableRow]? = nil
    var tableDateColor: PickedColor? = nil
    var dateBand: Bool? = nil
    var physicalWidthMm: CGFloat? = nil
    var physicalHeightMm: CGFloat? = nil
    var leftLogoData: Data? = nil
    var leftLogoTint: Bool? = nil
    var leftLogoWidthRatio: CGFloat? = nil
    var signatureLine: Bool? = nil
    var autoIncrementSerial: Bool? = nil
    var serialPrefix: String? = nil
    var serialNumber: Int? = nil
    var serialDigits: Int? = nil

    var physicalSizeMm: (width: CGFloat, height: CGFloat)? {
        guard let w = physicalWidthMm, let h = physicalHeightMm, w > 0, h > 0 else { return nil }
        return (w, h)
    }

    var defaultPhysicalSizeMm: (width: CGFloat, height: CGFloat) {
        let aspect = max(0.2, min(5.0, widthAspectHeight))
        if aspect >= 1.0 {
            let w: CGFloat = 50
            let h = max(10, (w / aspect * 10).rounded() / 10)
            return (w, h)
        } else {
            let h: CGFloat = 45
            let w = max(10, (h * aspect * 10).rounded() / 10)
            return (w, h)
        }
    }

    var sealView: AnyView {
        return AnyView(RectSealView(seal: self))
    }
}
