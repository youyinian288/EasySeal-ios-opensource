//
//  PDFFileItem.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import PDFKit
import SwiftUI
import UIKit

extension PDFPage {
    /// 读取 PDF 页面字典中的 `/UserUnit`（ISO 32000-1 表 30），缺失或非法时默认 `1.0`。
    var effectiveUserUnit: CGFloat {
        guard let dict = pageRef?.dictionary else { return 1.0 }
        var value: CGPDFReal = 1.0
        if CGPDFDictionaryGetNumber(dict, "UserUnit", &value), value.isFinite, value > 0 {
            return CGFloat(value)
        }
        return 1.0
    }
}

// MARK: - PDFFileItem
// PDFFileItem 类表示一个 PDF 文件项目，继承自 FileBasedItem。
// 它是一个 ObservableObject，意味着其属性的变化可以在 SwiftUI 视图中被观察到。
class PDFFileItem: FileBasedItem,ObservableObject {
    
    // MARK: - Overrides from FileBasedItem
    // 覆写父类的文件扩展名，指定 PDF 文件项目的扩展名为 "pdf"。
    override class var fileExtension: String {
        return "pdf"
    }
    
    // 覆写父类的默认文件夹，指定 PDF 文件存储在 ESDataManager.Config.fileFolder 中。
    override class var defaultFolder: URL {
        return ESDataManager.Config.fileFolder
    }
    
    // MARK: - Static Properties
    // 一个静态计算属性，提供一个演示用的 PDFFileItem 实例。
    // 如果 ESDataManager.shared.files 中有文件，则返回第一个；否则创建一个默认的演示 PDF 文件。
    static var demo: PDFFileItem {
        return ESDataManager.shared.files.first ?? .init(id: UUID().uuidString,from: .inBundle, fileName:"pdfdemo")
    }
    
    // MARK: - Initialization
    // 初始化一个新的 PDFFileItem 实例。
    // id: 唯一标识符。
    // from: 项目的来源。
    // fileName: PDF 文件的文件名（不包含扩展名）。
    // createDate: 创建日期，默认为当前日期。
    // modifyDate: 修改日期，默认为当前日期。
    override init(id: String, from: FileBasedItem.ComeFrom, fileName: String, createDate: Date = Date(), modifyDate: Date = Date()) {
        super.init(id: id, from: from, fileName: fileName, createDate: createDate, modifyDate: modifyDate)
    }
    
    // 必需的初始化器，用于从解码器中解码 PDFFileItem 实例。
    // 这是 Codable 协议的一部分。
    required init(from decoder: Decoder) throws {
//        fatalError("init(from:) has not been implemented") // 原始代码注释掉了 fatalError
        try super.init(from: decoder) // 调用父类的解码初始化器。
    }
    
    // MARK: - Published Properties
    // @Published 属性，表示加载的 PDF 文档。
    // 当这个属性改变时，任何观察这个 PDFFileItem 实例的 SwiftUI 视图都会更新。
    @Published private(set) var pdfDocument: PDFDocument?
    @Published private(set) var isLoadingDocument = false
    @Published private(set) var documentLoadFailed = false
    private var loadID = UUID()

    // Open only the selected PDF, off the main thread. PDFView owns the result
    // on the main thread after the background task has finished.
    func loadDocument() {
        guard pdfDocument == nil, !isLoadingDocument else { return }
        let url = filePath
        let request = UUID()
        loadID = request
        documentLoadFailed = false
        isLoadingDocument = true
        DispatchQueue.global(qos: .userInitiated).async {
            let document = PDFDocument(url: url)
            DispatchQueue.main.async {
                guard self.loadID == request else { return }
                self.pdfDocument = document
                self.documentLoadFailed = document == nil
                self.isLoadingDocument = false
            }
        }
    }

    private func invalidateDocument() {
        let wasOpen = pdfDocument != nil || isLoadingDocument
        loadID = UUID()
        pdfDocument = nil
        isLoadingDocument = false
        documentLoadFailed = false
        if wasOpen { loadDocument() }
    }
    
    // MARK: - Property Observers
    // 覆写父类的 `fileName` 属性的 `didSet` 观察器。
    // 当 `fileName` 改变时，重新加载 PDFDocument，以确保 `pdfDocument` 指向正确的文件。
    override var fileName: String {
        didSet {
            invalidateDocument()
        }
    }
 
    // 覆写父类的 `modifyDate` 属性的 `didSet` 观察器。
    // 当 `modifyDate` 改变时，重新加载 PDFDocument（这对于确保缩略图缓存更新可能很重要）。
    private var preserveDocumentOnModify = false

    enum SaveError: Error, Equatable {
        case unsupportedUserUnit
        case writeFailed
    }

    @discardableResult
    func markSaved() -> Bool {
        objectWillChange.send()
        preserveDocumentOnModify = true
        modifyDate = Date()
        preserveDocumentOnModify = false
        let metadataSaved = saveToDisk()
        ESDataManager.shared.reorderFilesByModifyDate()
        return metadataSaved
    }

    func writeUpdatedDocumentResult(_ document: PDFDocument) -> Result<Void, SaveError> {
        guard let expectedPages = Self.collectExpectedPages(from: document) else {
            return .failure(.writeFailed)
        }
        let result = Self.writeAndVerifyDocument(document, expectedPages: expectedPages, destination: filePath)
        if case .success = result {
            _ = markSaved()
        }
        return result
    }

    private final class OneShotData: @unchecked Sendable {
        private var data: Data?
        init(_ data: Data) { self.data = data }
        func take() -> Data? {
            defer { data = nil }
            return data
        }
    }

    /// 异步写入、校验并原子替换 PDF 文件：先让主线程提交当前帧（显示保存指示器），
    /// 再在主线程安全序列化 PDFData，落盘后立即释放内存缓冲再校验与原子替换，最后回主线程更新元数据并回调。
    func writeUpdatedDocumentResult(_ document: PDFDocument, completion: @escaping (Result<Void, SaveError>) -> Void) {
        let destination = filePath
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) {
            guard let expectedPages = Self.collectExpectedPages(from: document),
                  let serializedData = autoreleasepool(invoking: { document.dataRepresentation() }) else {
                completion(.failure(.writeFailed))
                return
            }
            let pendingData = OneShotData(serializedData)
            DispatchQueue.global(qos: .userInitiated).async {
                let temporary = destination.deletingLastPathComponent()
                    .appendingPathComponent(".seal-\(UUID().uuidString).pdf")
                defer { try? FileManager.default.removeItem(at: temporary) }

                let wrote: Bool = autoreleasepool {
                    guard let data = pendingData.take() else { return false }
                    do {
                        try data.write(to: temporary, options: .atomic)
                        return true
                    } catch {
                        return false
                    }
                }
                guard wrote else {
                    DispatchQueue.main.async { completion(.failure(.writeFailed)) }
                    return
                }

                let result = autoreleasepool {
                    Self.verifyAndReplace(temporary: temporary, expectedPages: expectedPages, destination: destination)
                }
                DispatchQueue.main.async {
                    if case .success = result {
                        _ = self.markSaved()
                    }
                    completion(result)
                }
            }
        }
    }

    private struct ExpectedPageMetrics {
        let userUnit: CGFloat
        let physicalWidth: CGFloat
        let physicalHeight: CGFloat
    }

    private static func collectExpectedPages(from document: PDFDocument) -> [ExpectedPageMetrics]? {
        var expectedPages: [ExpectedPageMetrics] = []
        expectedPages.reserveCapacity(document.pageCount)
        for index in 0..<document.pageCount {
            guard let page = document.page(at: index) else { return nil }
            let unit = page.effectiveUserUnit
            let crop = page.bounds(for: .cropBox)
            expectedPages.append(ExpectedPageMetrics(
                userUnit: unit,
                physicalWidth: crop.width * unit,
                physicalHeight: crop.height * unit
            ))
        }
        return expectedPages
    }

    private static func writeAndVerifyDocument(
        _ document: PDFDocument,
        expectedPages: [ExpectedPageMetrics],
        destination: URL
    ) -> Result<Void, SaveError> {
        let temporary = destination.deletingLastPathComponent()
            .appendingPathComponent(".seal-\(UUID().uuidString).pdf")
        defer { try? FileManager.default.removeItem(at: temporary) }
        guard document.write(to: temporary) else {
            return .failure(.writeFailed)
        }
        return autoreleasepool {
            verifyAndReplace(temporary: temporary, expectedPages: expectedPages, destination: destination)
        }
    }

    private static func verifyAndReplace(
        temporary: URL,
        expectedPages: [ExpectedPageMetrics],
        destination: URL
    ) -> Result<Void, SaveError> {
        guard let written = PDFDocument(url: temporary), written.pageCount == expectedPages.count else {
            return .failure(.writeFailed)
        }
        for (index, expected) in expectedPages.enumerated() {
            guard let writtenPage = written.page(at: index) else { return .failure(.writeFailed) }
            let writtenUnit = writtenPage.effectiveUserUnit
            let writtenCrop = writtenPage.bounds(for: .cropBox)
            let writtenPhysW = writtenCrop.width * writtenUnit
            let writtenPhysH = writtenCrop.height * writtenUnit
            if abs(writtenUnit - expected.userUnit) > 0.001 ||
                abs(writtenPhysW - expected.physicalWidth) > 1.0 ||
                abs(writtenPhysH - expected.physicalHeight) > 1.0 {
                return .failure(.unsupportedUserUnit)
            }
        }

        do {
            _ = try FileManager.default.replaceItemAt(destination, withItemAt: temporary)
        } catch {
            return .failure(.writeFailed)
        }
        return .success(())
    }

    func writeUpdatedDocument(_ document: PDFDocument) -> Bool {
        if case .success = writeUpdatedDocumentResult(document) {
            return true
        }
        return false
    }

    override var modifyDate: Date {
        didSet {
            if !preserveDocumentOnModify { invalidateDocument() }
        }
    }
    
    private static let thumbnailCache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 100
        cache.totalCostLimit = 32 * 1024 * 1024
        return cache
    }()
    private static let thumbnailQueue: OperationQueue = {
        let queue = OperationQueue()
        queue.name = "PDF thumbnails"
        queue.qualityOfService = .userInitiated
        queue.maxConcurrentOperationCount = 2
        return queue
    }()

    // Requests originate on the main thread; coalesce repeated requests for the same file.
    private static var thumbnailRequests: [String: [(UIImage?) -> Void]] = [:]

    // Each worker opens its own document; PDFView's document stays on the main thread.
    func loadThumbnail(completion: @escaping (UIImage?) -> Void) {
        let url = filePath
        let key = "\(id)-\(modifyDate.timeIntervalSince1970)" as NSString
        if let cached = Self.thumbnailCache.object(forKey: key) {
            completion(cached)
            return
        }
        let requestKey = key as String
        if Self.thumbnailRequests[requestKey] != nil {
            Self.thumbnailRequests[requestKey]?.append(completion)
            return
        }
        Self.thumbnailRequests[requestKey] = [completion]
        Self.thumbnailQueue.addOperation {
            let image = autoreleasepool { () -> UIImage? in
                guard let page = PDFDocument(url: url)?.page(at: 0) else { return nil }
                return page.thumbnail(of: CGSize(width: 512, height: 512), for: .cropBox)
            }
            if let image = image {
                let cost = image.cgImage.map { $0.bytesPerRow * $0.height }
                    ?? Int(image.size.width * image.scale * image.size.height * image.scale * 4)
                Self.thumbnailCache.setObject(image, forKey: key, cost: cost)
            }
            DispatchQueue.main.async {
                let callbacks = Self.thumbnailRequests.removeValue(forKey: requestKey) ?? []
                callbacks.forEach { $0(image) }
            }
        }
    }
}
