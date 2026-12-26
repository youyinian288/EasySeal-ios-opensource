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
自定义印章类型的具体实现，遵循 SealType 协议。
包含颜色、线宽、文本内容等属性。
提供 demo 工厂方法。
主要用于用户自定义的印章样式。
*/
struct CustomSeal: SealType {
    var widthAspectHeight: CGFloat = 1.0
    
    static func createDemo() -> CustomSeal {
        return .init(textContents: [:])
    }
    
    static var sealShape: SealShape {
        return .custom
    }
    
    var color: PickedColor  = .red
    var lineWidth: CGFloat  = 10
    var textContents: [SealContentType:TextConfig]
    
    var sealView: AnyView {
        return AnyView(CustomSealView(seal: self))
    }
}

