//
//  File.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import SwiftUI
/*
作用：
导入型印章类型的实现，遵循 SealType 协议。
主要用于用户导入的外部印章图片或配置。
包含颜色、线宽、文本内容等属性。
提供 demo 工厂方法和默认配置。
*/
struct ImportSeal: SealType {
    var imageAspectRatio: CGFloat?

    var widthAspectHeight: CGFloat {
        return imageAspectRatio ?? 1
    }
    
    static func createDemo() -> ImportSeal {
        return .init(textContents: [:])
    }
    
    static var sealShape: SealShape {
        return .importSeal
    }
    
    var color: PickedColor  = .red
    var lineWidth: CGFloat  = 10
    var textContents: [SealContentType:TextConfig]
    var physicalWidthMm: CGFloat? = nil
    var physicalHeightMm: CGFloat? = nil

    var physicalSizeMm: (width: CGFloat, height: CGFloat)? {
        guard let w = physicalWidthMm, let h = physicalHeightMm, w > 0, h > 0 else { return nil }
        return (w, h)
    }
    
    static var defaultSealConfig : ImportSeal {
        return .init(textContents: [:])
    }
    
    var sealView: AnyView {
        return AnyView(ImportSealView(seal: self))
    }
}

