//
//  SealType.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import SwiftUI

/*
 用途：
 定义印章类型的协议（SealType），所有具体印章类型都要实现。
 规定了印章的基本属性（如形状、颜色、线宽、文本内容、宽高比等）和方法（如 demo 创建、内容区域计算、边框路径等）。
 提供了默认实现和序列化/反序列化工具。
 定义了印章内容类型（SealContentType），如主标题、副标题、编号、日期等。
 */

// 印章类型协议：定义了所有印章类型必须实现的基本接口
protocol SealType: Codable {
    // 静态属性：获取印章的形状类型（只读）
    static var sealShape: SealShape {get}
    // 实例属性：获取当前印章的形状类型（只读）
    var shape: SealShape {get}
    // 计算属性：返回印章的 SwiftUI 视图表示（只读）
    var sealView: AnyView {get}
    // 计算属性：返回印章的 JSON 字符串表示（只读）
    var jsonValue:String {get}
    
    // 印章颜色属性（可读写）
    var color: PickedColor  {get set}
    // 印章边框线宽属性（可读写）
    var lineWidth: CGFloat  {get set}
    // 印章文本内容字典，键为内容类型，值为文本配置（可读写）
    var textContents: [SealContentType:TextConfig] {get set}
    // 印章的宽高比属性（只读）
    var widthAspectHeight: CGFloat {get}
    
    // 静态方法：创建演示用的印章实例
    static func createDemo() -> Self
    
    // 方法：在给定矩形内计算内容区域
    func contentRectIn(_ rect:CGRect) -> CGRect
    // 方法：在给定尺寸内计算内容大小
    func contentSizeIn(_ size:CGSize) -> CGSize
    
    // 方法：在给定矩形内生成边框路径
    func boaderPathIn(_ rect:CGRect) -> Path
    // 可选真实物理尺寸（毫米）
    var physicalSizeMm: (width: CGFloat, height: CGFloat)? {get}
    // 默认真实物理尺寸（毫米），当未显式指定 physicalSizeMm 时作为标准尺寸回退
    var defaultPhysicalSizeMm: (width: CGFloat, height: CGFloat) {get}
}

// 印章错误枚举：定义印章操作中可能出现的错误类型
enum SealError:Error {
    case wrongJsonValue  // JSON 值错误
    case wrongData       // 数据错误
}

// SealType 协议的扩展：提供默认实现
extension SealType {
    // 默认实现：获取印章形状
    var shape: SealShape {
        return type(of: self).sealShape  // 返回静态属性 sealShape
    }
    
    // 默认实现：将印章转换为 JSON 字符串
    var jsonValue:String {
        // 创建 JSON 编码器
        let encoder = JSONEncoder()
        // 设置编码格式：排序键，不转义斜杠
        encoder.outputFormatting = .init([.sortedKeys,.withoutEscapingSlashes])
        // 尝试编码当前实例
        guard let  data = try? encoder.encode(self) else {
            return ""  // 编码失败返回空字符串
        }
        
        // 尝试将数据转换为 UTF-8 字符串
        guard let value = String(data: data, encoding: .utf8) else {
            return ""  // 转换失败返回空字符串
        }
        
        return value  // 返回 JSON 字符串
    }
    
    // 静态方法：从 JSON 字符串创建印章实例
    static func itemFromJsonString(_ json: String) throws -> Self {
        // 尝试将 JSON 字符串转换为数据
        guard let data = json.data(using: .utf8) else {
            throw SealError.wrongJsonValue  // JSON 值错误
        }
        
        // 尝试解码数据为当前类型
        guard let item = try? JSONDecoder().decode(Self.self, from: data) else {
            throw SealError.wrongData  // 数据错误
        }
        
        return item  // 返回解码后的实例
    }
    
    // 默认实现：在给定矩形内计算内容区域
    func contentRectIn(_ rect: CGRect) -> CGRect {
        // 调用形状的 contentRectInRect 方法，传入宽高比
        return shape.contentRectInRect(rect, widthAspectHeight: widthAspectHeight)
    }
    
    // 默认实现：在给定尺寸内计算内容大小
    func contentSizeIn(_ size: CGSize) -> CGSize {
        // 调用形状的 contentSizeInSize 方法，传入宽高比
        return shape.contentSizeInSize(size, widthAspectHeight: widthAspectHeight)
    }
    
    // 默认实现：在给定矩形内生成边框路径
    func boaderPathIn(_ rect:CGRect) -> Path {
        // 先按目标宽高比匹配外框，再等距内缩线宽的一半，防止裁切后比例畸变
        return shape.shape.path(in: contentRectIn(rect).insetBy(dx: self.lineWidth/2.0, dy: self.lineWidth/2.0))
    }

    var physicalSizeMm: (width: CGFloat, height: CGFloat)? {
        nil
    }

    var defaultPhysicalSizeMm: (width: CGFloat, height: CGFloat) {
        let aspect = max(0.2, min(5.0, widthAspectHeight))
        if aspect >= 1.0 {
            let w: CGFloat = 42
            let h = max(8, (w / aspect * 10).rounded() / 10)
            return (w, h)
        } else {
            let h: CGFloat = 42
            let w = max(8, (h * aspect * 10).rounded() / 10)
            return (w, h)
        }
    }

    var effectivePhysicalSizeMm: (width: CGFloat, height: CGFloat) {
        if let phys = physicalSizeMm, phys.width > 0, phys.height > 0 {
            return phys
        }
        return defaultPhysicalSizeMm
    }

    static func formatMmValue(_ value: CGFloat) -> String {
        let rounded = (value * 10).rounded() / 10
        if abs(rounded - rounded.rounded()) < 0.05 {
            return String(format: "%.0f", rounded)
        }
        return String(format: "%.1f", rounded)
    }

    var physicalSizeDescription: String {
        let size = effectivePhysicalSizeMm
        return "\(Self.formatMmValue(size.width)) × \(Self.formatMmValue(size.height)) mm"
    }
}

// 印章内容类型枚举：定义印章中可以包含的不同内容类型
enum SealContentType: String,Codable,Identifiable,Comparable {
    // 实现 Comparable 协议的比较方法
    static func < (lhs: SealContentType, rhs: SealContentType) -> Bool {
        return lhs.id < rhs.id  // 通过 id 进行比较
    }
    
    case general      // 通用内容
    case mainTitle    // 主标题
    case subTitle     // 副标题
    case detail       // 详细信息
    case codeString   // 编码字符串
    case dateString   // 日期字符串
    
    // 实现 Identifiable 协议的 id 属性
    var id: Int {
        switch self {
        case .general:      // 通用内容 ID 为 0
            return 0
        case .mainTitle:    // 主标题 ID 为 1
            return 1
        case .subTitle:     // 副标题 ID 为 2
            return 2
        case .detail:       // 详细信息 ID 为 3
            return 3
        case .codeString:   // 编码字符串 ID 为 4
            return 4
        case .dateString:   // 日期字符串 ID 为 5
            return 5
        }
    }
    
    // 计算属性：返回内容类型的本地化标题
    var title: String {
        switch self {
        case .general:      // 通用内容标题
            return  "General".localized()
        case .mainTitle:    // 主标题
            return "Main title".localized()
        case .subTitle:     // 副标题
            return "Subtitle".localized()
        case .codeString:   // 编码字符串标题
            return "Serial number".localized()
        case .dateString:   // 日期字符串标题
            return "Date".localized()
        case .detail:       // 详细信息标题
            return "Detail".localized()
        }
    }
}
