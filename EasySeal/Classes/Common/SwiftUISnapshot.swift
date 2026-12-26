//
//  SwiftUISnapshot.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import SwiftUI

import UIKit

extension View {
    /// 将一个 SwiftUI 视图转换为 UIImage。
    func asImage(scale: CGFloat = UIWindow.activeDisplayScale) -> UIImage {
        let controller = UIHostingController(rootView: self)
        controller.overrideUserInterfaceStyle = .light
        // Export the artwork without inheriting the window's status-bar/home-indicator insets.
        controller.safeAreaRegions = []
        let window = UIWindow.activeKeyWindow
        let containerSize = window?.bounds.size ?? CGSize(width: 1024, height: 1024)
        let size = controller.sizeThatFits(in: containerSize)
        controller.view.frame = CGRect(x: -size.width - 1, y: 0, width: size.width, height: size.height)
        controller.view.backgroundColor = .clear

        // The child controller and its view must have matching containment.
        let parent = window?.rootViewController
        parent?.addChild(controller)
        parent?.view.addSubview(controller.view)
        if parent != nil { controller.didMove(toParent: parent) }
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()

        let maxDimension = max(size.width, size.height)
        let boundedScale = maxDimension > 0 ? min(scale, 2048 / maxDimension) : scale
        let image = controller.view.asImage(scale: boundedScale)

        controller.willMove(toParent: nil)
        controller.view.removeFromSuperview()
        controller.removeFromParent()

        // 返回最终生成的图片。
        return image
    }
}
//
extension UIView {
    /// 将一个 UIView 转换为 UIImage。
    func asImage(scale: CGFloat = UIWindow.activeDisplayScale) -> UIImage {
        // UIGraphicsImageRenderer 是一个用于创建位图图像的渲染器。 [7]
        // 相比于旧的 UIGraphicsBeginImageContextWithOptions API，它性能更好，并且支持广色域。 [8]
        // 我们使用视图的 bounds 来初始化渲染器，确保生成的图片尺寸与视图完全一致。 [2]
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(bounds: bounds, format: format)
        
        // image(actions:) 方法接收一个闭包，在该闭包内执行绘图操作。
        return renderer.image { rendererContext in
            // [!!] 如果取消下面的注释，可以对最终生成的图片进行裁剪。
            
            // 创建一个带圆角的贝塞尔曲线路径。 [14]
            // UIBezierPath(roundedRect: bounds, cornerRadius: 20).cgPath
            
            // 将该路径添加到图形上下文中。
            // rendererContext.cgContext.addPath(...)
            
            // 使用 clip() 方法，将上下文的绘制区域裁剪为刚刚添加的路径形状。 [6, 9, 13]
            // 这意味着之后所有的绘制操作都只会在这个圆角矩形内部生效。
            // rendererContext.cgContext.clip()
            
            // 将视图的 layer 内容渲染到当前的图形上下文中。
            // 这是将视图内容转换为图像的核心步骤。
            layer.render(in: rendererContext.cgContext)
        }
    }
}
