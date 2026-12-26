//
//  FileItem.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import SwiftUI

// MARK: - FileBasedItem
/**
文件基类，定义了文件的基本属性和操作方法。
实现 Identifiable、Codable、Hashable 协议。
包含文件 ID、来源、文件名、创建日期、修改日期等属性。
提供文件路径计算、保存、删除等方法。
*/  
import Foundation

// MARK: - FileBasedItem
// 这是一个抽象基类，用于表示基于文件的项目。
// 它遵循 Identifiable（用于 SwiftUI 列表）、Codable（用于归档到文件）和 Hashable 协议。
class FileBasedItem: Identifiable,Codable,Hashable {
    // MARK: - Hashable Conformance
    // 判断两个 FileBasedItem 实例是否相等。
    // 它们通过比较它们的 `id` 属性来判断是否相等。
    static func == (lhs: FileBasedItem, rhs: FileBasedItem) -> Bool {
        return lhs.id == rhs.id
    }
    
    // 计算实例的哈希值。
    // 仅使用 `id` 属性来生成哈希值。
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    // MARK: - Enumerations
    // 定义项目的来源。
    enum ComeFrom: String,Codable {
        case byImport // 通过导入创建（例如，从用户相册或文件应用导入）。
        case inBundle // 存在于应用程序包中（例如，预设的资源文件）。
        case byCreate // 通过应用程序内部创建（例如，用户在应用内生成）。
    }
    
    // MARK: - Properties
    let id : String // 唯一标识符，通常是一个 UUID 字符串。
    let from: ComeFrom // 项目的来源类型。
    var fileName: String // 文件名（不包含路径和扩展名）。
    var createDate: Date // 项目的创建日期。
    var modifyDate: Date // 项目的最后修改日期。
    
    // MARK: - Initialization
    // 初始化一个新的 FileBasedItem 实例。
    // id: 唯一标识符。
    // from: 项目的来源。
    // fileName: 文件名。
    // createDate: 创建日期，默认为当前日期。
    // modifyDate: 修改日期，默认为当前日期。
    init(id: String,from: ComeFrom,fileName:String,createDate:Date = Date(),modifyDate:Date = Date()) {
        self.id = id
        self.from = from
        self.fileName = fileName
        self.createDate = createDate
        self.modifyDate = modifyDate
    }
    
    // MARK: - Static Methods
    // 从 JSON 配置文件中加载一个 FileBasedItem 实例。
    // file: JSON 配置文件的 URL。
    // 返回一个 Self 类型的可选实例（如果加载成功）。
    class func itemFromJsonFile(_ file: URL) -> Self? {
        let data: Data
        do {
            data = try .init(contentsOf: file) // 尝试从 URL 读取数据。
        } catch  {
            print("cannot read data from:\(file) with error:\(error)") // 打印读取数据时的错误。
            return nil
        }
        
        let item: Self
        do {
            item = try JSONDecoder().decode(self, from: data) // 尝试将数据解码为当前类型（Self）。
        } catch {
            print("cannot init item from:\(file) with error:\(error)") // 打印解码时的错误。
            return nil
        }
        
        return item
    }
    
    // MARK: - Class Properties
    // 配置文件的文件扩展名（例如 "json"）。
    static let configFileExtension = "json"
    
    // MARK: - Instance Methods
    // 使用给定的数据更新项目关联的实际文件。
    // data: 要写入文件的二进制数据。
    final func updateFileWithData(_ data: Data) {
        do {
            try data.write(to: filePath, options: .atomic) // 将数据原子写入 `filePath` 指定的位置。
        } catch {
            print(error) // 打印写入文件时的错误。
        }
    }
    
    // 将项目自身的元数据（即 Codable 属性）保存到磁盘上的配置文件。
    @discardableResult
    final func saveToDisk() -> Bool {
        do {
            let data = try JSONEncoder().encode(self) // 将当前实例编码为 JSON 数据。
            try data.write(to: configFile, options: .atomic) // 将 JSON 数据原子写入 `configFile` 指定的位置。
            return true
        } catch {
            print(error) // 打印编码或写入文件时的错误。
            return false
        }
    }
    
    // MARK: - Computed Properties
    // 计算项目配置文件的完整 URL。
    // 例如：`lastFolder/fileName.json`
    final var configFile: URL {
        return lastFolder.appendingPathComponent(fileName + "." + type(of: self).configFileExtension)
    }
    
    // 计算项目实际数据文件（如图片或 PDF）的完整 URL。
    // 例如：`lastFolder/fileName.png` 或 `lastFolder/fileName.pdf`
    final var filePath: URL {
        return lastFolder.appendingPathComponent(fileName + "." + type(of: self).fileExtension)
    }
    
    // 根据项目的 `from` 属性返回项目文件所在的最终文件夹 URL。
    // 如果是 `.inBundle`，则返回应用程序的资源或捆绑包 URL。
    // 否则，返回子类定义的 `defaultFolder`。
    private var lastFolder: URL {
        switch from {
        case .inBundle:
            return Bundle.main.resourceURL ?? Bundle.main.bundleURL
        default:
            return type(of: self).defaultFolder
        }
    }
    
    // MARK: - Overridable Class Properties
    // 这是一个应该由子类覆盖的属性，用于定义存储文件和配置文件的默认文件夹。
    // 默认实现返回应用程序的捆绑包 URL，这通常不是可写的位置。
    class var defaultFolder: URL {
        return Bundle.main.bundleURL
    }
    
    // 这是一个应该由子类覆盖的属性，用于定义项目实际数据文件的文件扩展名。
    // 例如，SealItem 可能会返回 "png"，PDFFileItem 可能会返回 "pdf"。
    class var fileExtension: String {
        return "" // 默认为空字符串，强制子类提供具体实现。
    }
    
    // MARK: - Deletion
    // 从磁盘中删除项目的实际数据文件和配置文件（互不阻塞，避免图片缺失时残留孤立 JSON）。
    func deleteFile() {
        try? FileManager.default.removeItem(at: filePath)
        try? FileManager.default.removeItem(at: configFile)
    }
}
