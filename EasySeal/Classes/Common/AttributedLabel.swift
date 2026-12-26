//
//  AttributedLabel.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import SwiftUI
import UIKit // 引入 UIKit 框架，因为我们要使用 UILabel

/// 一个 SwiftUI 视图，用于封装 UIKit 的 UILabel，以显示富文本 (NSAttributedString)。
/// 它还解决了 SwiftUI 中 UILabel 布局的一个已知问题。
struct AttributedLabel: UIViewRepresentable {
    /// 要显示的富文本内容。
    var attributedText: NSAttributedString?

    /// 标签的宽度。
    /// 之所以需要这个属性，是因为 SwiftUI 在布局 UILabel 时存在一个已知的 Bug。
    /// 参考 Stack Overflow 上的解决方案：https://stackoverflow.com/a/58474880
    /// 设置 `preferredMaxLayoutWidth` 可以帮助 UILabel 正确计算其高度。
    var width: CGFloat

    /// 文本的对齐方式，默认为自然对齐 (NSTextAlignment.natural)。
    var alignment: NSTextAlignment = .natural

    /// MARK: - makeUIView: 创建并配置 UIKit 视图实例
    ///
    /// 这个方法负责创建并返回一个 UILabel 的实例。
    /// 它在 SwiftUI 视图第一次出现时被调用一次。
    func makeUIView(context: Context) -> UILabel {
        let label = UILabel() // 创建一个 UILabel 实例

        // 设置标签可以显示多行文本 (0 表示不限制行数)。
        label.numberOfLines = 0
        // 设置文本的断行模式为按单词断行。
        label.lineBreakMode = .byWordWrapping
        // 设置标签的首选最大布局宽度。
        // 这对于 UILabel 计算其自身的高度至关重要，特别是在 Auto Layout 和某些 SwiftUI 布局场景下。
        // 这是为了解决前面提到的 SwiftUI 布局 Bug 的关键。
        label.preferredMaxLayoutWidth = width
        // 设置标签的富文本内容。
        label.attributedText = attributedText
        // 设置文本的对齐方式。
        label.textAlignment = alignment

        return label // 返回配置好的 UILabel 实例
    }

    /// MARK: - updateUIView: 根据 SwiftUI 状态更新 UIKit 视图
    ///
    /// 当 SwiftUI 视图的状态发生变化时，这个方法会被调用，以更新相应的 UIKit 视图。
    func updateUIView(_ label: UILabel, context: Context) {
        // 更新标签的富文本内容。
        // 由于 `attributedText` 是一个 `@State` 或 `@Binding` 可能会发生变化，
        // 我们需要在这里将最新的值赋给 `UILabel`。
        label.attributedText = attributedText
        // 注意：这里没有更新 width 或 alignment，因为通常这些属性在创建后不太会动态改变，
        // 并且 `preferredMaxLayoutWidth` 只需要在初始化时设置一次即可。
        // 如果 `width` 或 `alignment` 确实需要动态更新，也应该在这里进行相应的赋值。
    }
}
