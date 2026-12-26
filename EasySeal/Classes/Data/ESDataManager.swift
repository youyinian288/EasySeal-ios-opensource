//
//  ESDataManager.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import UIKit
import SwiftUI
import PDFKit
/**
全局数据管理器，负责应用内所有 PDF 文件和印章（Seal）的增删改查、磁盘存储、初始化、排序等。
管理文件和印章的加载、保存、删除。
管理数据文件夹、印章文件夹、PDF 文件夹的路径和创建。
提供字体预加载、文件名生成等辅助功能。
采用单例模式（ESDataManager.shared）。
*/

// MARK: - Date Formatter
// 一个日期格式化器实例，配置为将日期格式化为 "yyyyMMddHHmmss" 字符串格式。
// 这用于根据当前日期和时间生成唯一的文件名。
let dateFormarter: DateFormatter = {
    let formarter = DateFormatter.init()
    formarter.locale = Locale(identifier: "en_US_POSIX")
    formarter.calendar = Calendar(identifier: .gregorian)
    formarter.dateFormat = "yyyyMMddHHmmss"
    return formarter
}()

// MARK: - ESDataManager
// 一个单例类，负责管理应用程序数据，包括 PDF 文件和“印章”图片。
// 它处理从磁盘加载、保存、创建、更新和删除这些项目。
class ESDataManager: ObservableObject {
    // MARK: - Configuration
    // 定义数据管理器使用的文件夹名称和 URL 的静态属性。
    struct Config {
        static let dataFolderName = "ESAppData" // 主应用程序数据文件夹名称。
        static let sealsFolderName = "Seals"     // 印章图片子文件夹。
        static let filesFolderName = "Files"     // PDF 文件子文件夹。
        
        // 缓存主应用程序数据文件夹的 URL，避免每次访问重复查询 FileManager。
        static let dataFolder: URL = {
            FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first!.appendingPathComponent(dataFolderName)
        }()
        
        // 缓存印章文件夹的 URL。仅在必要时创建目录，避免每次 cell 渲染都触发 fileExists 系统调用。
        static let sealFolder: URL = {
            let url = dataFolder.appendingPathComponent(sealsFolderName)
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true, attributes: nil)
            return url
        }()
        
        // 缓存文件文件夹的 URL。
        static let fileFolder: URL = {
            let url = dataFolder.appendingPathComponent(filesFolderName)
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true, attributes: nil)
            return url
        }()

        static func ensureDirectoriesExist() {
            try? FileManager.default.createDirectory(at: sealFolder, withIntermediateDirectories: true, attributes: nil)
            try? FileManager.default.createDirectory(at: fileFolder, withIntermediateDirectories: true, attributes: nil)
        }
    }
    
    // 私有初始化器，确保单例模式。
    private init() {
        initData()
    }
    
    // ESDataManager 的共享单例实例。
    static let shared = ESDataManager()
    private let diskIOQueue = DispatchQueue(label: "org.easyseal.app.diskIO", qos: .utility)
    
    // @Published 属性，用于 SwiftUI 视图观察文件和印章列表的变化。
    @Published var files: [PDFFileItem]  = [] // 存储 PDF 文件项目的数组。
    @Published var seals: [SealItem] = []     // 存储印章图片项目的数组。
    @Published private(set) var fontsRevision: Int = 0
    private var hasPreloadedDownloadableFonts = false
    
    // 定义可用字体数组。假设 PickedFont 是一个枚举或结构体。
    var fonts: [PickedFont] { SealLanguage.current.fonts }
    
    // MARK: - Font Preloading
    // 预加载自定义字体，使其可用于应用程序（延迟到进入印章模板/编辑器或切换语言时按需调用）。
    func preloadFonts(force: Bool = false) {
        guard force || !hasPreloadedDownloadableFonts else { return }
        hasPreloadedDownloadableFonts = true
        let currentFonts = fonts
        DispatchQueue.global(qos: .utility).async {
            SealScriptSupport.ensureRegistered()
            let downloadable = currentFonts.filter { $0 != .sealScript }
            var anyDownloadableTriggered = false
            let group = DispatchGroup()
            for font in downloadable where UIFont(name: font.fontName, size: 1) == nil {
                anyDownloadableTriggered = true
                group.enter()
                UIFont.preload(name: font.fontName) {
                    group.leave()
                }
            }
            DispatchQueue.main.async {
                self.fontsRevision += 1
            }
            if anyDownloadableTriggered {
                group.notify(queue: .main) {
                    self.fontsRevision += 1
                }
            }
        }
    }
    
    // MARK: -- 数据管理器
    // 按修改日期降序（最新在前）对 `seals` 数组进行排序。
    func reorderSealsByModifyDate() {
        seals.sort(by: { (item1, item2) -> Bool in
            return item1.modifyDate.compare(item2.modifyDate) == .orderedDescending
        })
    }
    
    // 按修改日期降序（最新在前）对 `files` 数组进行排序。
    func reorderFilesByModifyDate() {
        files.sort(by: { (item1, item2) -> Bool in
            return item1.modifyDate.compare(item2.modifyDate) == .orderedDescending
        })
    }
    
    // 通过从磁盘加载现有的印章和 PDF 文件配置来初始化数据。
    func initData() {
        let loadBlock = { () -> ([SealItem], [PDFFileItem]) in
            Config.ensureDirectoriesExist()

            let options: FileManager.DirectoryEnumerationOptions = [
                .skipsHiddenFiles,
                .skipsPackageDescendants,
                .skipsSubdirectoryDescendants
            ]

            var loadedSeals: [SealItem] = []
            if let sealConfigs = try? FileManager.default.contentsOfDirectory(at: Config.sealFolder, includingPropertiesForKeys: nil, options: options) {
                for url in sealConfigs where url.pathExtension == SealItem.configFileExtension {
                    if let item = SealItem.itemFromJsonFile(url) {
                        loadedSeals.append(item)
                    }
                }
                loadedSeals.sort { $0.modifyDate.compare($1.modifyDate) == .orderedDescending }
            }

            var loadedFiles: [PDFFileItem] = []
            if let fileConfigs = try? FileManager.default.contentsOfDirectory(at: Config.fileFolder, includingPropertiesForKeys: nil, options: options) {
                for url in fileConfigs where url.pathExtension == SealItem.configFileExtension {
                    if let item = PDFFileItem.itemFromJsonFile(url) {
                        loadedFiles.append(item)
                    }
                }
                loadedFiles.sort { $0.modifyDate.compare($1.modifyDate) == .orderedDescending }
            }

            return (loadedSeals, loadedFiles)
        }

        DispatchQueue.global(qos: .userInitiated).async {
            let (loadedSeals, loadedFiles) = loadBlock()
            DispatchQueue.main.async {
                var seenSeals: [String: SealItem] = [:]
                for existing in self.seals {
                    seenSeals[existing.id] = existing
                }
                for loaded in loadedSeals {
                    if let existing = seenSeals[loaded.id] {
                        if loaded.modifyDate > existing.modifyDate {
                            seenSeals[loaded.id] = loaded
                        }
                    } else {
                        seenSeals[loaded.id] = loaded
                    }
                }
                self.seals = Array(seenSeals.values)
                self.reorderSealsByModifyDate()

                let currentFileIDs = Set(self.files.map(\.id))
                self.files.append(contentsOf: loadedFiles.filter { !currentFileIDs.contains($0.id) })
                self.reorderFilesByModifyDate()
            }
            SealScriptSupport.preloadInBackground()
        }
    }
    
    // 生成一个带有给定前缀、时间戳和短 UUID 后缀的唯一文件名，防止同秒创建发生覆盖。
    func newFileWithPre(_ prex: String) -> String {
        return "\(prex)\(dateFormarter.string(from: Date()))-\(UUID().uuidString.prefix(8))"
    }
    
    private static let maxImportedSealPixelDimension: CGFloat = 2048

    private static func cappedSealImage(_ image: UIImage, maxPixelDimension: CGFloat = maxImportedSealPixelDimension) -> UIImage {
        let pixelWidth = image.size.width * image.scale
        let pixelHeight = image.size.height * image.scale
        let maxSide = max(pixelWidth, pixelHeight)
        guard maxSide > maxPixelDimension, maxSide > 0 else { return image }
        let ratio = maxPixelDimension / maxSide
        let targetSize = CGSize(
            width: max(1, (pixelWidth * ratio).rounded()),
            height: max(1, (pixelHeight * ratio).rounded())
        )
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = false
        return UIGraphicsImageRenderer(size: targetSize, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }

    // 使用新图像和配置更新现有的 `SealItem`（异步原子落盘，不阻塞主线程，失败时不污染内存状态）。
    func updateSealItemWithSealImage(
        _ item: SealItem,
        sealImage: UIImage,
        config: AnySeal,
        completion: @escaping (Bool) -> Void
    ) {
        persistSealItemWithSealImage(item, sealImage: sealImage, config: config, completion: completion)
    }

    /// 异步原子落盘印章的 PNG 与 JSON 配置；在后台串行队列完成编码与写入，成功后在主线程更新内存与缓存，失败时不污染内存与磁盘。
    func persistSealItemWithSealImage(
        _ item: SealItem,
        sealImage: UIImage,
        config: AnySeal,
        completion: @escaping (Bool) -> Void
    ) {
        let newModifyDate = Date()
        let snapshot = SealItem(
            id: item.id,
            from: item.from,
            fileName: item.fileName,
            createDate: item.createDate,
            modifyDate: newModifyDate,
            config: config
        )
        snapshot.displayName = item.displayName
        snapshot.preservedWebConfigJSON = nil
        snapshot.preservedWebShape = nil

        let filePath = item.filePath
        let configFile = item.configFile
        let folder = filePath.deletingLastPathComponent()
        let token = UUID().uuidString
        let tmpPNG = folder.appendingPathComponent(".seal-img-\(token).png")
        let tmpJSON = folder.appendingPathComponent(".seal-cfg-\(token).json")
        let backupPNG = folder.appendingPathComponent(".seal-bak-\(token).png")

        diskIOQueue.async {
            let persisted: Bool = {
                defer {
                    try? FileManager.default.removeItem(at: tmpPNG)
                    try? FileManager.default.removeItem(at: tmpJSON)
                    try? FileManager.default.removeItem(at: backupPNG)
                }
                guard let pngData = sealImage.pngDataWithPhysicalSizeMm(config.seal.effectivePhysicalSizeMm),
                      let metadata = try? JSONEncoder().encode(snapshot) else {
                    return false
                }
                do {
                    try pngData.write(to: tmpPNG, options: .atomic)
                    try metadata.write(to: tmpJSON, options: .atomic)
                    if FileManager.default.fileExists(atPath: filePath.path) {
                        try? FileManager.default.copyItem(at: filePath, to: backupPNG)
                    }
                    _ = try FileManager.default.replaceItemAt(filePath, withItemAt: tmpPNG)
                    do {
                        _ = try FileManager.default.replaceItemAt(configFile, withItemAt: tmpJSON)
                    } catch {
                        if FileManager.default.fileExists(atPath: backupPNG.path) {
                            _ = try? FileManager.default.replaceItemAt(filePath, withItemAt: backupPNG)
                        }
                        return false
                    }
                    return true
                } catch {
                    return false
                }
            }()

            DispatchQueue.main.async {
                guard persisted else {
                    completion(false)
                    return
                }
                item.config = config
                item.sealType = config.shape
                item.preservedWebConfigJSON = nil
                item.preservedWebShape = nil
                item.modifyDate = newModifyDate
                item.primeImageCaches(with: sealImage)
                self.reorderSealsByModifyDate()
                completion(true)
            }
        }
    }

    // 从 `UIImage` 和配置创建新的 `SealItem`（异步原子落盘，失败时不污染内存列表）。
    func createSealItemWithSealImage(
        _ seal: UIImage,
        config: AnySeal,
        completion: @escaping (Bool) -> Void
    ) {
        let id = UUID().uuidString
        let sealName = newFileWithPre("Seal")
        let newSeal = SealItem(id: id, from: .byCreate, fileName: sealName, config: config)
        let filePath = newSeal.filePath
        let configFile = newSeal.configFile
        let folder = filePath.deletingLastPathComponent()
        let token = UUID().uuidString
        let tmpPNG = folder.appendingPathComponent(".seal-img-\(token).png")
        let tmpJSON = folder.appendingPathComponent(".seal-cfg-\(token).json")

        diskIOQueue.async {
            let persisted: Bool = {
                defer {
                    try? FileManager.default.removeItem(at: tmpPNG)
                    try? FileManager.default.removeItem(at: tmpJSON)
                }
                guard let pngData = seal.pngDataWithPhysicalSizeMm(config.seal.effectivePhysicalSizeMm),
                      let metadata = try? JSONEncoder().encode(newSeal) else {
                    return false
                }
                do {
                    try pngData.write(to: tmpPNG, options: .atomic)
                    try metadata.write(to: tmpJSON, options: .atomic)
                    try FileManager.default.moveItem(at: tmpPNG, to: filePath)
                    do {
                        try FileManager.default.moveItem(at: tmpJSON, to: configFile)
                    } catch {
                        try? FileManager.default.removeItem(at: filePath)
                        return false
                    }
                    return true
                } catch {
                    return false
                }
            }()

            DispatchQueue.main.async {
                guard persisted else {
                    completion(false)
                    return
                }
                newSeal.primeImageCaches(with: seal)
                self.seals.append(newSeal)
                self.reorderSealsByModifyDate()
                completion(true)
            }
        }
    }
    
    func saveImportedSeal(_ image: UIImage, completion: @escaping (Result<Void, Error>) -> Void) {
        guard image.size.width > 0, image.size.height > 0 else {
            completion(.failure(SealError.wrongData))
            return
        }
        diskIOQueue.async {
            do {
                let finalImage = Self.cappedSealImage(image)
                guard finalImage.size.width > 0, finalImage.size.height > 0,
                      let data = finalImage.pngData() else {
                    throw SealError.wrongData
                }
                let id = UUID().uuidString
                let config = ImportSeal(imageAspectRatio: finalImage.size.width / finalImage.size.height, textContents: [:])
                let item = SealItem(id: id, from: .byImport, fileName: "Seal-" + id, config: AnySeal(config))
                let metadata = try JSONEncoder().encode(item)
                try data.write(to: item.filePath, options: .atomic)
                do {
                    try metadata.write(to: item.configFile, options: .atomic)
                } catch {
                    try? FileManager.default.removeItem(at: item.filePath)
                    throw error
                }
                DispatchQueue.main.async {
                    item.primeImageCaches(with: finalImage)
                    self.seals.append(item)
                    self.reorderSealsByModifyDate()
                    completion(.success(()))
                }
            } catch {
                DispatchQueue.main.async {
                    completion(.failure(error))
                }
            }
        }
    }

    enum PDFImportError: Error {
        case tooLarge
        case unavailable
    }

    static let maximumPDFSize: Int64 = 50 * 1024 * 1024

    // Coordinate access to provider files and check the size again after copying,
    // since a provider may not expose a size before the file is materialized.
    func importPDF(from source: URL, completion: @escaping (Result<Void, PDFImportError>) -> Void) {
        let scoped = source.startAccessingSecurityScopedResource()
        let staging = Config.fileFolder.appendingPathComponent(".import-\(UUID().uuidString).pdf")
        DispatchQueue.global(qos: .userInitiated).async {
            defer { if scoped { source.stopAccessingSecurityScopedResource() } }
            var coordinationError: NSError?
            var importError: PDFImportError?
            NSFileCoordinator().coordinate(readingItemAt: source, options: [], error: &coordinationError) { url in
                do {
                    if let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize,
                       Int64(size) > Self.maximumPDFSize {
                        importError = .tooLarge
                        return
                    }
                    try FileManager.default.copyItem(at: url, to: staging)
                    let attributes = try FileManager.default.attributesOfItem(atPath: staging.path)
                    guard let size = (attributes[.size] as? NSNumber)?.int64Value else {
                        importError = .unavailable
                        return
                    }
                    if size > Self.maximumPDFSize { importError = .tooLarge }
                } catch {
                    importError = .unavailable
                }
            }
            if coordinationError != nil { importError = .unavailable }
            if importError == nil {
                guard let document = PDFDocument(url: staging), !document.isLocked, document.pageCount > 0 else {
                    try? FileManager.default.removeItem(at: staging)
                    DispatchQueue.main.async { completion(.failure(.unavailable)) }
                    return
                }
            }
            if let error = importError {
                try? FileManager.default.removeItem(at: staging)
                DispatchQueue.main.async { completion(.failure(error)) }
                return
            }
            let importedItem: PDFFileItem? = self.diskIOQueue.sync {
                let rawBase = source.deletingPathExtension().lastPathComponent
                    .trimmingCharacters(in: CharacterSet(charactersIn: "."))
                let safeBase = rawBase.isEmpty ? "Document" : rawBase
                var name = safeBase
                var destination = Config.fileFolder.appendingPathComponent(name).appendingPathExtension("pdf")
                var count = 1
                while FileManager.default.fileExists(atPath: destination.path) ||
                        FileManager.default.fileExists(atPath: Config.fileFolder.appendingPathComponent(name).appendingPathExtension("json").path) {
                    name = "\(safeBase)\(count)"
                    destination = Config.fileFolder.appendingPathComponent(name).appendingPathExtension("pdf")
                    count += 1
                }
                do {
                    try FileManager.default.moveItem(at: staging, to: destination)
                    let item = PDFFileItem(id: UUID().uuidString, from: .byImport, fileName: name)
                    item.saveToDisk()
                    return item
                } catch {
                    try? FileManager.default.removeItem(at: staging)
                    return nil
                }
            }
            DispatchQueue.main.async {
                guard let item = importedItem else {
                    completion(.failure(.unavailable))
                    return
                }
                self.files.append(item)
                self.reorderFilesByModifyDate()
                completion(.success(()))
            }
        }
    }

    // 从印章数组中删除特定的 `SealItem` 及其关联的文件。
    func deleteSeal(_ seal: SealItem) {
        if let index = seals.firstIndex(of: seal) {
            deleteSealsAtIndexs(Set<Int>.init(arrayLiteral: index)) // 调用批量删除函数。
        }
    }
    
    // 从文件数组中删除特定的 `PDFFileItem` 及其关联的文件。
    func deleteFile(_ file: PDFFileItem) {
        if let index = files.firstIndex(of: file) {
            deleteFilesAtIndexs(Set<Int>.init(arrayLiteral: index)) // 调用批量删除函数。
        }
    }
    
    // 从印章数组中删除指定索引处的 `SealItem` 及其关联的文件。
    func deleteSealsAtIndexs(_ indexs: Set<Int>) {
        let validIndexes = IndexSet(indexs.filter { seals.indices.contains($0) })
        let sealsToDelete = validIndexes.map { seals[$0] }
        seals.remove(atOffsets: validIndexes) // 从内存数组中删除项目。
        reorderSealsByModifyDate() // 重新排序剩余的印章。
        if !sealsToDelete.isEmpty {
            diskIOQueue.async {
                sealsToDelete.forEach { $0.deleteFile() }
            }
        }
    }
    
    // 从文件数组中删除指定索引处的 `PDFFileItem` 及其关联的文件。
    func deleteFilesAtIndexs(_ indexs: Set<Int>) {
        let validIndexes = IndexSet(indexs.filter { files.indices.contains($0) })
        let filesToDelete = validIndexes.map { files[$0] }
        files.remove(atOffsets: validIndexes)
        reorderFilesByModifyDate() // 重新排序剩余的文件。
        if !filesToDelete.isEmpty {
            diskIOQueue.async {
                filesToDelete.forEach { $0.deleteFile() }
            }
        }
    }
}

