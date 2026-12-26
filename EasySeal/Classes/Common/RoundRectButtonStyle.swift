//
//  RoundRectButtonStyle.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import SwiftUI

/// 套餐卡片的按压反馈：按下时轻微缩小，松开回弹。
struct PressablePlanCardStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

/// 一个自定义的按钮样式，可以创建一个带有圆角矩形边框的按钮。
struct RoundRectButtonStyle: ButtonStyle {

    // MARK: - 可配置属性

    /// 按钮的固定高度。如果为 nil，则按钮高度会自适应内容或父视图提供的空间。
    var height: CGFloat?
    /// 按钮的固定宽度。如果为 nil，则按钮宽度会自适应内容或父视图提供的空间。
    var width: CGFloat?
    /// 矩形边框的圆角半径。 [3]
    var cornerRadius: CGFloat = 6
    /// 矩形边框的线条宽度。 [1]
    var lineWidth: CGFloat = 1
    /// 是否固定水平尺寸，防止标签内容被压缩或截断。
    var fixedSizeHorizontal = true
    /// 是否固定垂直尺寸，防止标签内容被压缩或截断。
    var fixedSizeVertical = true
    /// 标签内容与边框之间的内边距。
    var paddingSpace: CGFloat = 2

    // MARK: - makeBody 方法

    /// 这是 `ButtonStyle` 协议的核心方法，用于构建按钮的具体外观和行为。 [4]
    /// - Parameter configuration: 包含按钮的当前状态，例如 `isPressed` (是否被按下) 和 `label` (按钮的内容)。
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .lineLimit(2)
            .minimumScaleFactor(0.75)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: self.width ?? .infinity, minHeight: self.height ?? 40)
            .foregroundColor(configuration.isPressed ? .gray : Color.accentColor)
            .background(
                RoundedRectangle(cornerRadius: self.cornerRadius)
                    .stroke(
                        configuration.isPressed ? .gray : Color.accentColor,
                        lineWidth: self.lineWidth
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: self.cornerRadius))
    }
}
