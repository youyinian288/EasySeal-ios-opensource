//
//  EllipseSeal.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import SwiftUI
/*
作用：
椭圆形印章类型的实现，遵循 SealType 协议。
包含颜色、线宽、文本内容、中心图案等属性。
提供 demo 工厂方法。
主要用于生成椭圆形印章。
*/
struct EllipseSeal: SealType {
    static var sealShape: SealShape {
        return .ellipse
    }
    var color: PickedColor  = .red
    var lineWidth: CGFloat  = 10
    var textContents: [SealContentType:TextConfig] = [:]
    var centerImage: ImageConfig //= Image(systemName: "star.fill")
    var widthAspectHeight: CGFloat {
        return customAspectRatio ?? (portraitName == true ? 0.68 : 4.0/3.0)
    }
    
    var portraitName: Bool?
    var customAspectRatio: CGFloat? = nil
    var bilingualRing: Bool? = nil
    var innerRingRatio: CGFloat? = nil
    var doubleOuterRing: Bool? = nil
    var carvingStyle: SealCarvingStyle? = nil
    var distressed: Bool? = nil
    var distressedIntensity: CGFloat? = nil
    var distressedWear: CGFloat? = nil
    var distressedScratch: CGFloat? = nil
    var distressedSmudge: CGFloat? = nil
    var tiltAngle: CGFloat? = nil
    var outlineText: Bool? = nil
    var sideSeparator: String? = nil
    var physicalWidthMm: CGFloat? = nil
    var physicalHeightMm: CGFloat? = nil

    var effectiveInnerRingRatio: CGFloat {
        max(0.48, min(0.76, innerRingRatio ?? 0.66))
    }

    var physicalSizeMm: (width: CGFloat, height: CGFloat)? {
        guard let w = physicalWidthMm, let h = physicalHeightMm, w > 0, h > 0 else { return nil }
        return (w, h)
    }

    var defaultPhysicalSizeMm: (width: CGFloat, height: CGFloat) {
        let aspect = max(0.3, min(3.5, widthAspectHeight))
        if portraitName == true {
            let h: CGFloat = 28
            let w = max(10, (h * aspect * 10).rounded() / 10)
            return (w, h)
        }
        let w: CGFloat = 45
        let h = max(10, (w / aspect * 10).rounded() / 10)
        return (w, h)
    }

    static func createDemo() -> EllipseSeal {
        let sample = SealLanguage.current.defaultSample
        return .init(color: .red, lineWidth: 10, textContents: [
            .mainTitle: TextConfig.init(content: sample.company, font: sample.font, fontSize: 35, fontSizeRange: .init(min: 20, max: 100, theStep: 0.5), offset: 35, offsetRange: .init(min: 0, max: 70, theStep: 1)),
            .subTitle:.init(content: sample.subtitle, font: sample.font, fontSize: 30, fontSizeRange: .init(min: 20, max: 60, theStep: 0.5), offset: 40, offsetRange: .init(min: 10, max: 100, theStep: 1)),
            .codeString:.init(content: "1234567890102", font: .songtiSC, fontSize: 25, fontSizeRange: .init(min: 10, max: 40, theStep: 0.5), offset: 5, offsetRange: .init(min: 0, max: 50, theStep: 1))
                                    
        ], centerImage: .init(image: .star, side: 50, offset: 0), physicalWidthMm: 45, physicalHeightMm: 33.8)
    }
    
    var sealView: AnyView {
        return AnyView(EllipseSealView(seal: self))
    }
}
