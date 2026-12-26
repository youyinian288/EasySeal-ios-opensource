//
//  File.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import SwiftUI

struct SquareSeal: SealType {
    var widthAspectHeight: CGFloat {
        return 1
    }
    
    static func createDemo() -> SquareSeal {
        return .init(textContents: [:])
    }
    
    static var sealShape: SealShape {
        return .square
    }
    
    var color: PickedColor  = .red
    var lineWidth: CGFloat  = 10
    var textContents: [SealContentType:TextConfig]
    var carvingStyle: SealCarvingStyle? = nil
    var frameStyle: SealFrameStyle? = nil
    var organicFrame: Bool? = nil
    var artMotif: SealArtMotif? = nil
    var distressed: Bool? = nil
    var distressedWear: CGFloat? = nil
    var distressedScratch: CGFloat? = nil
    var distressedSmudge: CGFloat? = nil
    var physicalWidthMm: CGFloat? = nil
    var physicalHeightMm: CGFloat? = nil

    var physicalSizeMm: (width: CGFloat, height: CGFloat)? {
        guard let w = physicalWidthMm, let h = physicalHeightMm, w > 0, h > 0 else { return nil }
        return (w, h)
    }

    var defaultPhysicalSizeMm: (width: CGFloat, height: CGFloat) {
        (20, 20)
    }
    
    var sealView: AnyView {
        return AnyView(SquareSealView(seal: self))
    }
}
