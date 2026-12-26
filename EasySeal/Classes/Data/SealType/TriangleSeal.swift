//
//  File.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import SwiftUI

struct TriangleSeal: SealType {
    /// True equilateral triangle aspect ratio: width / height = 2 / sqrt(3) ≈ 1.1547
    var widthAspectHeight: CGFloat = 2.0 / sqrt(3.0)
    
    static func createDemo() -> TriangleSeal {
        createDemoWith(thirdSideUp: true)
    }
    
    enum SubType: String,Codable {
        case single
        case twoAspectOne
        case oneOneTwoAspect
    }
    
    static func createDemoWith(thirdSideUp:Bool, subType: SubType = .single) -> TriangleSeal {
        return .init(color: .red, lineWidth: 5, textContents: [:], isThirdSideUp: thirdSideUp, subType: subType)
    }
    
    static var sealShape: SealShape {
        return .triangle
    }
    
    var color: PickedColor  = .red
    var lineWidth: CGFloat  = 5
    var textContents: [SealContentType:TextConfig]
    var isThirdSideUp: Bool = false
    var subType: SubType = .single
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
        let aspect = max(0.3, min(3.0, widthAspectHeight))
        let w: CGFloat = 40
        let h = max(10, (w / aspect * 10).rounded() / 10)
        return (w, h)
    }

    var sealView: AnyView {
        return AnyView(TriangleSealView(seal:self))
    }
}
