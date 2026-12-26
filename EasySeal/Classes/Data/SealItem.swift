//
//  SealItem.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
/**
印章（Seal）的数据模型，继承自 FileBasedItem。
包含印章的配置信息（如形状、内容等）。
负责印章的保存、加载、序列化等。
支持 SwiftUI 的数据绑定（ObservableObject）。
*/

import Foundation
import SwiftUI // 假设 ObservableObject 来自 SwiftUI 框架。

// MARK: - SealItem
// SealItem 类表示一个印章项目，继承自 FileBasedItem。
// 它是一个 ObservableObject，意味着其属性的变化可以在 SwiftUI 视图中被观察到。
class SealItem: FileBasedItem,ObservableObject {
    // @Published 属性，表示印章的配置。
    // 当这个属性改变时，任何观察这个 SealItem 实例的 SwiftUI 视图都会更新。
    @Published var config: AnySeal
    // 印章的形状类型，例如圆形、方形等。
    var sealType: SealShape
    /// 跨端同步时保留的展示名称（不修改磁盘文件名，避免路径失效）
    var displayName: String?
    /// 来自 Web 端的原始配置 JSON（仅当 Web 印章无法无损映射且未在 iOS 重新编辑时保留透传）
    var preservedWebConfigJSON: String?
    /// 来自 Web 端的原始形状名称（与 `preservedWebConfigJSON` 配对，避免回传成 `imported`）
    var preservedWebShape: String?

    var effectiveName: String {
        if let displayName, !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return displayName
        }
        return fileName
    }
    
    // MARK: - Overrides from FileBasedItem
    // 覆写父类的文件扩展名，指定印章图片文件的扩展名为 "png"。
    override class var fileExtension: String {
        return "png"
    }
    
    // 覆写父类的默认文件夹，指定印章文件存储在 ESDataManager.Config.sealFolder 中。
    override class var defaultFolder: URL {
        return ESDataManager.Config.sealFolder
    }
    
    // MARK: - Initialization
    // 初始化一个新的 SealItem 实例。
    // id: 唯一标识符。
    // from: 项目的来源（例如，导入，在捆绑包中，或通过创建）。
    // fileName: 印章的文件名（不包含扩展名）。
    // createDate: 创建日期，默认为当前日期。
    // modifyDate: 修改日期，默认为当前日期。
    // config: 印章的具体配置，封装在 AnySeal 中。
    init(id: String,from: ComeFrom,fileName:String,createDate:Date = Date(),modifyDate:Date = Date(),config:AnySeal) {
        self.config = config
        self.sealType = config.shape // 从配置中设置印章类型。
        // 调用父类的初始化器。
        super.init(id: id, from: from, fileName: fileName, createDate: createDate, modifyDate: modifyDate)
    }
    
    // MARK: - Codable Conformance (Decoding)
    // 定义用于 Codable 协议的编码/解码键。
    enum Key: String, CodingKey {
        case config   // 对应 `config` 属性。
        case sealType // 对应 `sealType` 属性。
        case displayName
        case preservedWebConfigJSON
        case preservedWebShape
    }
    
    // 必需的初始化器，用于从解码器中解码 SealItem 实例。
    // 这是 Codable 协议的一部分。
    required init(from decoder: Decoder) throws {
        // 创建一个用于解码键控值的容器。
        let container = try decoder.container(keyedBy: Key.self)
        // 解码 `sealType` 属性。
        sealType = try container.decode(SealShape.self, forKey: .sealType)
        // 解码 `config` 属性。
        config = try container.decode(AnySeal.self, forKey: .config)
        displayName = try container.decodeIfPresent(String.self, forKey: .displayName)
        preservedWebConfigJSON = try container.decodeIfPresent(String.self, forKey: .preservedWebConfigJSON)
        preservedWebShape = try container.decodeIfPresent(String.self, forKey: .preservedWebShape)
        // 调用父类的解码初始化器。
        try super.init(from: decoder)
    }
    
    // MARK: - Codable Conformance (Encoding)
    // 将 SealItem 实例编码到给定的编码器中。
    // 这是 Codable 协议的一部分。
    override func encode(to encoder: Encoder) throws {
        // 创建一个用于编码键控值的容器。
        var container = encoder.container(keyedBy: Key.self)
        // 编码 `config` 属性。
        try container.encode(config, forKey: Key.config)
        // 编码 `sealType` 属性。
        try container.encode(sealType, forKey: .sealType)
        try container.encodeIfPresent(displayName, forKey: .displayName)
        try container.encodeIfPresent(preservedWebConfigJSON, forKey: .preservedWebConfigJSON)
        try container.encodeIfPresent(preservedWebShape, forKey: .preservedWebShape)
        // 调用父类的编码方法。
        try super.encode(to: encoder)
    }
    
    // MARK: - Static Properties
    // 一个静态计算属性，提供一个演示用的 SealItem 实例。
    // 如果 ESDataManager.shared.seals 中有印章，则返回第一个；否则创建一个默认的圆形印章。
    static var demo: SealItem {
        return  ESDataManager.shared.seals.first ?? SealItem.init(id: UUID().uuidString,from: .inBundle, fileName:"sealDemo", config: AnySeal(RoundSeal(textContents: [:], centerImage: .none)))
    }
}
