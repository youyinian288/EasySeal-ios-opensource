//
//  RoundSeal.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import SwiftUI

enum RoundSealBorderStyle: String, Codable, CaseIterable {
    case standard    // 标准圆框
    case doubleRing  // 双外圈
    case scalloped   // 波浪花边
    case serrated    // 锯齿徽章
    case starRing    // 星环花边
    case octagon     // 八角异形
    case hexagon     // 六边形异形
    case diamond     // 菱形异形
    case shield      // 盾牌徽章

    var title: String {
        switch self {
        case .standard: return "Border standard".localized()
        case .doubleRing: return "Border double".localized()
        case .scalloped: return "Border scalloped".localized()
        case .serrated: return "Border serrated".localized()
        case .starRing: return "Border star ring".localized()
        case .octagon: return "Border octagon".localized()
        case .hexagon: return "Border hexagon".localized()
        case .diamond: return "Border diamond".localized()
        case .shield: return "Border shield".localized()
        }
    }

    var supportsTeethCount: Bool {
        self == .scalloped || self == .serrated || self == .starRing
    }

    var defaultTeethCount: Int {
        switch self {
        case .scalloped: return 24
        case .serrated: return 36
        case .starRing: return 18
        default: return 24
        }
    }
}

enum RoundSealBannerStyle: String, Codable, CaseIterable {
    case none
    case horizontal
    case tilted

    var title: String {
        switch self {
        case .none: return "Banner none".localized()
        case .horizontal: return "Banner horizontal".localized()
        case .tilted: return "Banner tilted".localized()
        }
    }
}

enum RoundSealBannerVariant: String, Codable, CaseIterable {
    case doubleLine  // 双线空心（图1、图4）
    case solidFill   // 实心反白（图5）
    case borderless  // 无边框纯字镂空（图6）

    var title: String {
        switch self {
        case .doubleLine: return "Banner double line".localized()
        case .solidFill: return "Banner solid fill".localized()
        case .borderless: return "Banner borderless".localized()
        }
    }
}

struct RoundSeal: SealType {
    var widthAspectHeight: CGFloat {
        return 1.0
    }
    
    var color: PickedColor  = .red
    var lineWidth: CGFloat  = 10
    var textContents: [SealContentType:TextConfig]
    var centerImage: ImageConfig //= Image(systemName: "star.fill")
    
    static var sealShape: SealShape {
        return .round
    }
    
    var verticalName: Bool?
    // A value selects the corporate face; true adds the inner ring.
    var corporateInnerRing: Bool?
    var bilingualRing: Bool? = nil
    var innerRingRatio: CGFloat? = nil
    var borderStyle: RoundSealBorderStyle? = nil
    var borderTeethCount: Int? = nil
    var bannerStyle: RoundSealBannerStyle? = nil
    var bannerVariant: RoundSealBannerVariant? = nil
    var bannerAngle: CGFloat? = nil
    var faceDiameter: CGFloat?
    var carvingStyle: SealCarvingStyle? = nil
    var distressed: Bool? = nil
    var distressedIntensity: CGFloat? = nil
    var distressedWear: CGFloat? = nil
    var distressedScratch: CGFloat? = nil
    var distressedSmudge: CGFloat? = nil
    var tiltAngle: CGFloat? = nil
    var outlineText: Bool? = nil
    var doubleOuterRing: Bool? = nil
    var sideSeparator: String? = nil
    var physicalWidthMm: CGFloat? = nil
    var physicalHeightMm: CGFloat? = nil

    var effectiveBorderStyle: RoundSealBorderStyle {
        if let style = borderStyle {
            return style
        }
        return doubleOuterRing == true ? .doubleRing : .standard
    }

    var effectiveBannerStyle: RoundSealBannerStyle {
        bannerStyle ?? .none
    }

    var effectiveBannerVariant: RoundSealBannerVariant {
        bannerVariant ?? .doubleLine
    }

    var effectiveBannerAngle: CGFloat {
        if let angle = bannerAngle {
            return angle
        }
        return effectiveBannerStyle == .tilted ? -14 : 0
    }

    var effectiveInnerRingRatio: CGFloat {
        let raw = innerRingRatio ?? (bilingualRing == true ? 0.67 : 0.56)
        return max(0.46, min(0.78, raw))
    }

    var physicalSizeMm: (width: CGFloat, height: CGFloat)? {
        guard let w = physicalWidthMm, let h = physicalHeightMm, w > 0, h > 0 else { return nil }
        return (w, h)
    }

    var defaultPhysicalSizeMm: (width: CGFloat, height: CGFloat) {
        (42, 42)
    }

    static func createDemo() -> RoundSeal {
        let sample = SealLanguage.current.defaultSample
        return .init(color: .red, lineWidth: 10, textContents: [
            
            .mainTitle: .init(content: sample.company, font: sample.font, fontSize: 35, fontSizeRange: .init(min: 20, max: 100, theStep: 0.5), offset: 35, offsetRange: .init(min: 0, max: 70, theStep: 1)),
            .subTitle: .init(content: sample.subtitle, font: sample.font, fontSize: 30, fontSizeRange: .init(min: 20, max: 60, theStep: 0.5), offset: 40, offsetRange: .init(min: 10, max: 100, theStep: 1)),
            .codeString:.init(content: "1234567890102", font: .songtiSC, fontSize: 25, fontSizeRange: .init(min: 10, max: 40, theStep: 0.5), offset: 5, offsetRange: .init(min: 0, max: 50, theStep: 1))
        ], centerImage: .init(image: .star, side: 50, offset: 0), physicalWidthMm: 42, physicalHeightMm: 42)
    }
    
    var sealView: AnyView {
        AnyView(RoundSealView(seal:self))
    }
}
