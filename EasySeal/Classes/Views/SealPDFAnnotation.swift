//
//  SealPDFAnnotation.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import UIKit
import PDFKit

// 自定义PDF印章注释类，继承自PDFAnnotation
// 用于在PDF中显示和处理印章图片
class SealPDFAnnotation: PDFAnnotation, NSSecureCoding {
    static var supportsSecureCoding: Bool { true }
    // 印章图片对象，存储要显示的印章图像
    var sealImage: UIImage? {
        didSet {
            cachedNormalizedCGImage = sealImage.flatMap(Self.makeNormalizedUpCGImage(from:))
        }
    }

    // 预计算的朝上 CGImage 缓存，避免每次 draw(with:in:) 重复离屏渲染
    private var cachedNormalizedCGImage: CGImage?

    /// 返回已规范化为 .up 方向的 UIImage，供拖动/缩放覆盖层直接展示
    var normalizedUpUIImage: UIImage? {
        if let cgImage = cachedNormalizedCGImage {
            return UIImage(cgImage: cgImage, scale: sealImage?.scale ?? 1.0, orientation: .up)
        }
        return sealImage
    }
    
    // 自定义初始化方法
    // 参数说明：
    // - sealImage: 印章图片
    // - bounds: 注释在PDF中的位置和大小
    // - properties: 注释的附加属性
    init(with sealImage: UIImage?, forBounds bounds: CGRect, withProperties properties: [AnyHashable : Any]?) {
        // 初始化印章图片并一次性规范化缓存 CGImage
        self.sealImage = sealImage
        self.cachedNormalizedCGImage = sealImage.flatMap(Self.makeNormalizedUpCGImage(from:))
        // 调用父类初始化方法，指定注释类型为印章(stamp)
        super.init(bounds: bounds, forType: PDFAnnotationSubtype.stamp, withProperties: properties)
        // 设置印章是否应该被打印（true表示可以打印）
        shouldPrint = true
        // 设置印章是否应该被显示（true表示可以显示）
        shouldDisplay = true
    }
    
    // 归档方法，用于将对象序列化（如保存到文件时）
    override func encode(with coder: NSCoder) {
        // 将印章图片编码并存储到指定键"sealImage"
        coder.encode(sealImage, forKey: "sealImage")
        // 调用父类的归档方法
        super.encode(with: coder)
    }
    
    // 解档初始化方法，用于从序列化数据中恢复对象
    required init?(coder aDecoder: NSCoder) {
        let decoded = aDecoder.decodeObject(of: UIImage.self, forKey: "sealImage")
        self.sealImage = decoded
        self.cachedNormalizedCGImage = decoded.flatMap(Self.makeNormalizedUpCGImage(from:))
        super.init(coder: aDecoder)
    }
    
    // 将非 .up 方向的图片规范化为朝上的 CGImage，避免导入照片印章绘制时倒置或旋转
    private static func makeNormalizedUpCGImage(from image: UIImage) -> CGImage? {
        if image.imageOrientation == .up {
            return image.cgImage
        }
        let size = image.size
        guard size.width > 0, size.height > 0 else { return image.cgImage }
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        format.opaque = false
        let rendered = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return rendered.cgImage ?? image.cgImage
    }

    // 重写绘制方法，定义印章在PDF中的显示方式
    // 参数说明：
    // - box: 绘制的参考区域（PDF显示框）
    // - context: 绘制上下文
    override func draw(with box: PDFDisplayBox, in context: CGContext) {
        // 使用预缓存的朝上 CGImage 绘制，避免每帧重绘离屏位图
        guard let cgImage = cachedNormalizedCGImage ?? self.sealImage.flatMap(Self.makeNormalizedUpCGImage(from:)) else { return }
        
        // 将当前上下文压入栈（保存当前绘图状态）
        UIGraphicsPushContext(context)
        // 保存当前上下文状态（如变换矩阵、裁剪区域等）
        context.saveGState()
        context.setBlendMode(.multiply)

        // PDFKit 在 .cropBox 等非零原点显示框下传入的 context 原点对齐到 box.origin，
        // 需先扣除 box.origin 再按页面旋转角度绘制，避免印章偏移并被裁剪框切平。
        let boxOrigin = self.page?.bounds(for: box).origin ?? .zero
        let drawBounds = self.bounds.offsetBy(dx: -boxOrigin.x, dy: -boxOrigin.y)

        let rotation = ((self.page?.rotation ?? 0) % 360 + 360) % 360
        if rotation == 0 {
            context.draw(cgImage, in: drawBounds)
        } else {
            context.translateBy(x: drawBounds.midX, y: drawBounds.midY)
            context.rotate(by: CGFloat(rotation) * .pi / 180.0)
            let swapped = (rotation == 90 || rotation == 270)
            let drawW = swapped ? drawBounds.height : drawBounds.width
            let drawH = swapped ? drawBounds.width : drawBounds.height
            context.draw(cgImage, in: CGRect(x: -drawW / 2, y: -drawH / 2, width: drawW, height: drawH))
        }

        // 恢复之前保存的上下文状态
        context.restoreGState()
        // 弹出栈，恢复到之前的上下文
        UIGraphicsPopContext()
    }
}
