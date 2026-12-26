//
//  DocumentScanner.swift
//  EasySeal
//
//  扫描纸质文件：调用系统 VisionKit 文档扫描（自动寻边、透视校正），
//  把扫描页合成 PDF 后走与「导入文件」相同的导入流程。
//

import SwiftUI
import UIKit
import VisionKit

struct DocumentScannerView: UIViewControllerRepresentable {
    static var isSupported: Bool { VNDocumentCameraViewController.isSupported }

    /// 扫描完成时返回扫描结果对象（由调用方按页流式读取，避免一次性解码全部分辨率图片导致 OOM）；取消或失败时返回 nil
    var onFinish: (VNDocumentCameraScan?) -> Void

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: VNDocumentCameraViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let onFinish: (VNDocumentCameraScan?) -> Void

        init(onFinish: @escaping (VNDocumentCameraScan?) -> Void) {
            self.onFinish = onFinish
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            onFinish(scan)
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            onFinish(nil)
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            onFinish(nil)
        }
    }
}

extension ESDataManager {
    /// A4 宽度（PDF 点）。扫描页按此宽度等比排版，保证盖章时印章大小与普通 A4 文件一致。
    private static let scanPageWidth: CGFloat = 595

    /// 按页流式把扫描件合成为 PDF 并导入文件列表（逐页释放位图，避免多页扫描内存峰值）。
    func importScannedPages(scan: VNDocumentCameraScan, completion: @escaping (Result<Void, PDFImportError>) -> Void) {
        let pageCount = scan.pageCount
        guard pageCount > 0 else {
            DispatchQueue.main.async { completion(.failure(.unavailable)) }
            return
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd HH.mm"
        let baseName = "\("Scan".localized()) \(formatter.string(from: Date()))"
        let temporaryFolder = FileManager.default.temporaryDirectory
            .appendingPathComponent("scan-\(UUID().uuidString)", isDirectory: true)
        let temporaryPDF = temporaryFolder.appendingPathComponent(baseName).appendingPathExtension("pdf")

        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try FileManager.default.createDirectory(at: temporaryFolder, withIntermediateDirectories: true)
                try Self.renderScanPDF(pageCount: pageCount, pageAt: { scan.imageOfPage(at: $0) }, to: temporaryPDF)
            } catch {
                try? FileManager.default.removeItem(at: temporaryFolder)
                DispatchQueue.main.async { completion(.failure(.unavailable)) }
                return
            }
            DispatchQueue.main.async {
                self.importPDF(from: temporaryPDF) { result in
                    try? FileManager.default.removeItem(at: temporaryFolder)
                    completion(result)
                }
            }
        }
    }

    /// 兼容传入已解码图片数组的调用方。
    func importScannedPages(_ images: [UIImage], completion: @escaping (Result<Void, PDFImportError>) -> Void) {
        guard !images.isEmpty else {
            DispatchQueue.main.async { completion(.failure(.unavailable)) }
            return
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd HH.mm"
        let baseName = "\("Scan".localized()) \(formatter.string(from: Date()))"
        let temporaryFolder = FileManager.default.temporaryDirectory
            .appendingPathComponent("scan-\(UUID().uuidString)", isDirectory: true)
        let temporaryPDF = temporaryFolder.appendingPathComponent(baseName).appendingPathExtension("pdf")

        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try FileManager.default.createDirectory(at: temporaryFolder, withIntermediateDirectories: true)
                try Self.renderScanPDF(pageCount: images.count, pageAt: { images[$0] }, to: temporaryPDF)
            } catch {
                try? FileManager.default.removeItem(at: temporaryFolder)
                DispatchQueue.main.async { completion(.failure(.unavailable)) }
                return
            }
            DispatchQueue.main.async {
                self.importPDF(from: temporaryPDF) { result in
                    try? FileManager.default.removeItem(at: temporaryFolder)
                    completion(result)
                }
            }
        }
    }

    private static func renderScanPDF(pageCount: Int, pageAt: (Int) -> UIImage, to url: URL) throws {
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: scanPageWidth, height: scanPageWidth * 1.414))
        try renderer.writePDF(to: url) { context in
            for index in 0..<pageCount {
                autoreleasepool {
                    let rawImage = pageAt(index)
                    // 先压缩为 JPEG，控制扫描件体积（每页通常几百 KB）
                    let page = rawImage.jpegData(compressionQuality: 0.72).flatMap(UIImage.init(data:)) ?? rawImage
                    guard page.size.width > 0, page.size.height > 0 else { return }
                    let height = scanPageWidth * page.size.height / page.size.width
                    let bounds = CGRect(x: 0, y: 0, width: scanPageWidth, height: height)
                    context.beginPage(withBounds: bounds, pageInfo: [:])
                    page.draw(in: bounds)
                }
            }
        }
    }
}
