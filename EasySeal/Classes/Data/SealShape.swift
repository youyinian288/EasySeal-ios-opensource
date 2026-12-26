//
//  SealShape.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
//import UIKit
import SwiftUI
/*
定义印章的各种形状（圆、椭圆、三角、方形、矩形、自定义、导入等）。
提供了各种形状的绘制、尺寸计算等方法。
便于扩展和统一管理印章形状。
*/

// MARK: - AspectShape
/**
定义了印章形状的绘制和尺寸计算。
*/

// MARK: - AspectShape
// 一个泛型结构体，用于包装任何符合 InsettableShape 协议的形状。
// 它的主要作用是提供一个统一的方式来处理形状的内边距 (inset)。
struct AspectShape: InsettableShape {
    // 形状的内边距量。
    var insetAmount: CGFloat = 0
    
    // 遵循 InsettableShape 协议的要求。
    // 返回一个新的形状实例，其内边距增加了给定的量。
    func inset(by amount: CGFloat) -> some InsettableShape {
        var shape = self // 创建当前形状的副本。
        shape.insetAmount += amount // 增加内边距量。
        return shape // 返回新的形状。
    }

    // 初始化器，接受一个任何符合 InsettableShape 协议的形状。
    // 它存储了原始形状的路径生成逻辑。
    init<S: InsettableShape>(_ wrapped: S) {
        _path = { rect in
            let path = wrapped.path(in: rect) // 调用被包装形状的 path 方法。
            return path
        }
    }

    // 遵循 Shape 协议的要求。
    // 在给定的矩形内生成形状路径，并应用当前的内边距。
    func path(in rect: CGRect) -> Path {
        // 在应用路径生成逻辑之前，先根据 insetAmount 缩小矩形。
        return _path(rect.insetBy(dx: insetAmount, dy: insetAmount))
    }

    // 一个私有闭包，用于存储被包装形状的路径生成逻辑。
    private let _path: (CGRect) -> Path
}

// MARK: - Arc
// 一个表示弧形的 InsettableShape 结构体。
struct Arc: InsettableShape {
    var startAngle: Angle // 弧的起始角度。
    var endAngle: Angle   // 弧的结束角度。
    var clockwise:Bool    // 绘制方向是否为顺时针。
    
    var insetAmount: CGFloat = 0 // 弧形的内边距量。
    
    // 遵循 InsettableShape 协议。
    // 返回一个新的 Arc 实例，其内边距增加了给定的量。
    func inset(by amount: CGFloat) -> some InsettableShape {
        var arc = self
        arc.insetAmount += amount
        return arc
    }
    
    // 在给定的矩形内生成弧形路径。
    func path(in rect: CGRect) -> Path {
        var path = Path()
        // 在矩形中心绘制弧形，半径根据矩形较短边的一半和内边距计算。
        path.addArc(center: .init(x: rect.midX, y: rect.midY), radius: min(rect.width, rect.height)/2.0 - insetAmount, startAngle: startAngle, endAngle: endAngle, clockwise: clockwise)
        return path
    }
}

// MARK: - HorizontalLine
// 一个表示水平线的 InsettableShape 结构体。
struct HorizontalLine: InsettableShape {
    // 在给定矩形内生成水平线路径。
    func path(in rect: CGRect) -> Path {
        var path = Path()
        // 应用内边距得到新的矩形。
        let newRect = rect.insetBy(dx: insetAmount, dy: insetAmount)
        // 从新矩形的左中点移动到右中点，形成水平线。
        path.move(to: .init(x: newRect.minX, y: newRect.midY))
        path.addLine(to: .init(x: newRect.maxX, y: newRect.midY))
        return path
    }
    
    var insetAmount: CGFloat = 0 // 水平线的内边距量。

    // 遵循 InsettableShape 协议。
    // 返回一个新的 HorizontalLine 实例，其内边距增加了给定的量。
    func inset(by amount: CGFloat) -> some InsettableShape {
        var line = self
        line.insetAmount += amount
        return line
    }
}

// MARK: - Triangle
// 一个表示三角形的 InsettableShape 结构体。
struct Triangle: InsettableShape {
    // 在给定矩形内生成三角形路径。
    func path(in rect: CGRect) -> Path {
        // 应用内边距得到新的矩形。
        let newRect = rect.insetBy(dx: insetAmount, dy: insetAmount)
        var path = Path()
        // 定义三角形的三个顶点：顶部中点，右下角，左下角。
        path.move(to: .init(x: newRect.midX, y: newRect.minY))
        path.addLine(to: .init(x: newRect.maxX, y: newRect.maxY))
        path.addLine(to: .init(x: newRect.minX, y: newRect.maxY))
        path.closeSubpath() // 闭合路径。
        return path
    }
    
    var insetAmount: CGFloat = 0 // 三角形的内边距量。
    
    // 遵循 InsettableShape 协议。
    // 返回一个新的 Triangle 实例，其内边距增加了给定的量。
    func inset(by amount: CGFloat) -> some InsettableShape {
        var triange = self
        triange.insetAmount += amount
        return triange
    }
}

// MARK: - ScallopedRingShape (Wavy / Flower-Edge Seal Border)
struct ScallopedRingShape: Shape {
    var lobes: Int = 24
    var waveDepthRatio: CGFloat = 0.042
    var bandWidthRatio: CGFloat = 0.088

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outerR = min(rect.width, rect.height) / 2.0
        let amp = outerR * waveDepthRatio
        let baseR = outerR - amp
        let innerR = max(4, outerR - outerR * bandWidthRatio)

        var path = Path()
        let steps = max(180, lobes * 12)
        for i in 0...steps {
            let angle = CGFloat(i) / CGFloat(steps) * .pi * 2
            let r = baseR + amp * cos(CGFloat(lobes) * angle)
            let pt = CGPoint(x: center.x + r * cos(angle), y: center.y + r * sin(angle))
            if i == 0 {
                path.move(to: pt)
            } else {
                path.addLine(to: pt)
            }
        }
        path.closeSubpath()

        // Inner circular cutout (even-odd fill creates a crisp wavy outer ring band)
        path.addEllipse(in: CGRect(
            x: center.x - innerR,
            y: center.y - innerR,
            width: innerR * 2,
            height: innerR * 2
        ))
        return path
    }
}

// MARK: - SerratedRingShape (Sawtooth / Certification Badge Border)
struct SerratedRingShape: Shape {
    var teeth: Int = 36
    var toothDepthRatio: CGFloat = 0.048
    var bandWidthRatio: CGFloat = 0.095

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outerR = min(rect.width, rect.height) / 2.0
        let valleyR = outerR * (1.0 - toothDepthRatio)
        let innerR = max(4, outerR * (1.0 - bandWidthRatio))

        var path = Path()
        let totalVertices = teeth * 2
        for i in 0..<totalVertices {
            let angle = CGFloat(i) / CGFloat(totalVertices) * .pi * 2 - .pi / 2
            let r = (i % 2 == 0) ? outerR : valleyR
            let pt = CGPoint(x: center.x + r * cos(angle), y: center.y + r * sin(angle))
            if i == 0 {
                path.move(to: pt)
            } else {
                path.addLine(to: pt)
            }
        }
        path.closeSubpath()

        path.addEllipse(in: CGRect(
            x: center.x - innerR,
            y: center.y - innerR,
            width: innerR * 2,
            height: innerR * 2
        ))
        return path
    }
}

// MARK: - RegularPolygonShape (Octagon / Hexagon Badge Border)
struct RegularPolygonShape: InsettableShape {
    var sides: Int = 8
    var startAngleOffset: CGFloat? = nil
    var insetAmount: CGFloat = 0

    func inset(by amount: CGFloat) -> some InsettableShape {
        var copy = self
        copy.insetAmount += amount
        return copy
    }

    func path(in rect: CGRect) -> Path {
        let insetRect = rect.insetBy(dx: insetAmount, dy: insetAmount)
        let center = CGPoint(x: insetRect.midX, y: insetRect.midY)
        let radius = max(1, min(insetRect.width, insetRect.height) / 2.0)
        var path = Path()
        let startOffset = startAngleOffset ?? (-CGFloat.pi / 2 + CGFloat.pi / CGFloat(sides))
        for i in 0..<sides {
            let angle = startOffset + CGFloat(i) / CGFloat(sides) * .pi * 2
            let pt = CGPoint(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle))
            if i == 0 {
                path.move(to: pt)
            } else {
                path.addLine(to: pt)
            }
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - DiamondShape (Rhombus QC / Inspection Seal Border)
struct DiamondShape: InsettableShape {
    var insetAmount: CGFloat = 0

    func inset(by amount: CGFloat) -> some InsettableShape {
        var copy = self
        copy.insetAmount += amount
        return copy
    }

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: insetAmount, dy: insetAmount)
        var path = Path()
        path.move(to: CGPoint(x: r.midX, y: r.minY))
        path.addLine(to: CGPoint(x: r.maxX, y: r.midY))
        path.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        path.addLine(to: CGPoint(x: r.minX, y: r.midY))
        path.closeSubpath()
        return path
    }
}

// MARK: - ShieldShape (Certification / Brand Authorization Shield Border)
struct ShieldShape: InsettableShape {
    var insetAmount: CGFloat = 0

    func inset(by amount: CGFloat) -> some InsettableShape {
        var copy = self
        copy.insetAmount += amount
        return copy
    }

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: insetAmount, dy: insetAmount)
        let w = r.width
        let h = r.height
        var path = Path()
        path.move(to: CGPoint(x: r.midX, y: r.minY))
        path.addQuadCurve(
            to: CGPoint(x: r.maxX - w * 0.06, y: r.minY + h * 0.14),
            control: CGPoint(x: r.midX + w * 0.28, y: r.minY + h * 0.02)
        )
        path.addLine(to: CGPoint(x: r.maxX - w * 0.06, y: r.minY + h * 0.48))
        path.addCurve(
            to: CGPoint(x: r.midX, y: r.maxY),
            control1: CGPoint(x: r.maxX - w * 0.06, y: r.minY + h * 0.78),
            control2: CGPoint(x: r.midX + w * 0.22, y: r.minY + h * 0.92)
        )
        path.addCurve(
            to: CGPoint(x: r.minX + w * 0.06, y: r.minY + h * 0.48),
            control1: CGPoint(x: r.midX - w * 0.22, y: r.minY + h * 0.92),
            control2: CGPoint(x: r.minX + w * 0.06, y: r.minY + h * 0.78)
        )
        path.addLine(to: CGPoint(x: r.minX + w * 0.06, y: r.minY + h * 0.14))
        path.addQuadCurve(
            to: CGPoint(x: r.midX, y: r.minY),
            control: CGPoint(x: r.midX - w * 0.28, y: r.minY + h * 0.02)
        )
        path.closeSubpath()
        return path
    }
}

// MARK: - Square
// 一个表示正方形的 InsettableShape 结构体。
struct Square: InsettableShape {
    // 在给定矩形内生成正方形路径。
    func path(in rect: CGRect) -> Path {
        var newRect = rect
        // 如果矩形宽度大于高度，则以高度为边长，在宽度方向上居中。
        if rect.width > rect.height {
            newRect = .init(x: rect.midX - rect.height/2.0, y: rect.minY, width: rect.height, height: rect.height)
        } else {
            // 否则，以宽度为边长，在高度方向上居中。
            newRect = .init(x: rect.minX  , y: rect.midY - rect.width / 2.0, width: rect.width, height: rect.width)
        }
        // 应用内边距到计算出的正方形矩形。
        newRect = newRect.insetBy(dx: insetAmount, dy: insetAmount)

        var path = Path()
        // 绘制正方形的四条边。
        path.move(to: newRect.origin)
        path.addLine(to: .init(x: newRect.maxX, y: newRect.minY))
        path.addLine(to: .init(x: newRect.maxX, y: newRect.maxY))
        path.addLine(to: .init(x: newRect.minX, y: newRect.maxY))
        path.closeSubpath() // 闭合路径。
        return path
    }
    
    var insetAmount: CGFloat = 0 // 正方形的内边距量。
       
    // 遵循 InsettableShape 协议。
    // 返回一个新的 Square 实例，其内边距增加了给定的量。
    func inset(by amount: CGFloat) -> some InsettableShape {
        var square = self
        square.insetAmount += amount
        return square
    }
}

// MARK: - SealShape
// 一个枚举，定义了不同类型的印章形状。
// 遵循 Codable（用于编码/解码），CaseIterable（用于迭代所有情况），
// Identifiable（用于在 SwiftUI 列表中唯一识别），和 Comparable（用于比较排序）。
enum SealShape: String,Codable,CaseIterable,Identifiable,Comparable {
    // 遵循 Comparable 协议，通过 id 进行比较。
    static func < (lhs: SealShape, rhs: SealShape) -> Bool {
        return lhs.id < rhs.id
    }
    
    case round      // 圆形。
    case ellipse    // 椭圆形。
    case triangle   // 三角形。
    case square     // 正方形。
    case rect       // 矩形。
    case custom     // 自定义形状。
    case importSeal // 导入的印章（通常是图片）。
    
    // 遵循 Identifiable 协议，提供一个唯一的整数 ID。
    var id: Int {
        switch self {
        case .round:
            return 1
        case .ellipse:
            return 2
        case .triangle:
            return 3
        case .square:
            return 4
        case .rect:
            return 5
        case .custom:
            return 6
        case .importSeal:
            return 0 // 通常用于排序，0 可能表示“非标准”或“最高优先级”。
        }
    }
    
    // MARK: - Layout Calculations
    // 根据给定的外部矩形和宽高比，计算内容应该放置的内部矩形。
    func  contentRectInRect(_ rect:CGRect,widthAspectHeight:CGFloat) -> CGRect {
        let contentSize = contentSizeInSize(rect.size, widthAspectHeight: widthAspectHeight) // 获取内容大小。
        // 返回居中对齐的内容矩形。
        return .init(x: rect.midX - contentSize.width/2.0, y: rect.midY - contentSize.height/2.0, width: contentSize.width, height: contentSize.height)
    }
    
    // 根据给定的总大小和宽高比，计算内容的实际大小。
    // 确保内容在给定空间内保持其宽高比。
    func contentSizeInSize(_ size: CGSize,widthAspectHeight: CGFloat) -> CGSize{
        var tempSize: CGSize = size
        switch self {
        case .square,.round:
            // 对于正方形和圆形，内容大小是给定大小中较短的边长。
            let side = min(size.width, size.height)
            tempSize = .init(width: side, height: side)
        default:
            // 对于其他形状，根据宽高比调整内容大小以适应可用空间。
            if size.width > size.height * widthAspectHeight {
                tempSize = CGSize(width: size.height * widthAspectHeight, height: size.height)
            } else {
                tempSize = CGSize(width: size.width, height: size.width / widthAspectHeight)
            }
        }
        
        return tempSize
    }
    
    // MARK: - Shape Representation
    // 返回与当前 SealShape 枚举情况对应的 AspectShape 实例。
    var shape: AspectShape {
        switch self {
        case .round:
            return AspectShape(Circle()) // 返回圆形。
        case .ellipse:
            return AspectShape(Ellipse()) // 返回椭圆形。
        case .triangle:
            return AspectShape(Triangle()) // 返回自定义三角形。
        case .square:
            return AspectShape(Square()) // 返回自定义正方形。
        case .rect:
            return AspectShape(Rectangle()) // 返回 SwiftUI 内置的矩形。
        default:
            // 默认为矩形，适用于 custom 或 importSeal（因为它们可能不直接绘制形状）。
            return AspectShape(Rectangle())
        }
    }
}

// MARK: - SealShape Extension
extension SealShape {
    // 返回与当前 SealShape 枚举情况关联的具体的印章配置类型（例如 RoundSeal.self）。
    // SealType 应该是一个协议或者基类，用于定义印章配置的通用接口。
    var sealConfigType: SealType.Type {
        switch self {
        case .custom:
            return CustomSeal.self
        case .round:
            return RoundSeal.self
        case .ellipse:
            return EllipseSeal.self
        case .triangle:
            return TriangleSeal.self
        case .square:
            return SquareSeal.self
        case .rect:
            return RectSeal.self
        case .importSeal:
            return ImportSeal.self
        }
    }
}
