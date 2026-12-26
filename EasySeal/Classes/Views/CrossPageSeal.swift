//
//  CrossPageSeal.swift
//  EasySeal
//
//  骑缝章：把一枚印章按页数竖向切成 N 条，依次贴在每一页的右边缘。
//  算法与 Web 版 easy-seal `src/lib/pdf.ts` 的 createCrossPageSealPlacements 保持一致：
//  - 按页数等分印章宽度，第 i 页放第 i 条
//  - 所有页使用同一缩放比例和同一垂直位置，纸张叠放时印章能拼合
//  - 缩放比例受印章默认尺寸、最矮页面高度、每页宽度共同约束
//

import UIKit
import PDFKit

/// 骑缝章的一条切片。同组切片共享 `groupID`（并写入 PDF 注释键值以在保存重开后保持同组）。
final class CrossPageSealAnnotation: SealPDFAnnotation {
    static let groupAnnotationKey = PDFAnnotationKey(rawValue: "/EasySealCrossPageGroup")
    let groupID: UUID

    init(stripImage: UIImage, bounds: CGRect, groupID: UUID) {
        self.groupID = groupID
        super.init(with: stripImage, forBounds: bounds, withProperties: nil)
        setValue(groupID.uuidString, forAnnotationKey: Self.groupAnnotationKey)
    }

    required init?(coder aDecoder: NSCoder) {
        self.groupID = UUID()
        super.init(coder: aDecoder)
    }
}

enum CrossPageSeal {
    enum BuildError: Error {
        case notEnoughPages
        case invalidImage
    }

    static func groupID(for annotation: PDFAnnotation) -> String? {
        if let strip = annotation as? CrossPageSealAnnotation {
            return strip.groupID.uuidString
        }
        return annotation.value(forAnnotationKey: CrossPageSealAnnotation.groupAnnotationKey) as? String
    }

    static func isCrossPage(_ annotation: PDFAnnotation) -> Bool {
        groupID(for: annotation) != nil
    }

    private static func normalizedRotation(_ page: PDFPage) -> Int {
        ((page.rotation % 360) + 360) % 360
    }

    private static func visualSize(of box: CGRect, rotation: Int) -> CGSize {
        (rotation == 90 || rotation == 270) ? CGSize(width: box.height, height: box.width) : box.size
    }

    /// 生成骑缝章切片（尚未添加到页面）。
    /// - Parameters:
    ///   - image: 印章图片
    ///   - sealSize: 普通盖章时的印章尺寸（PDF 点），作为整枚骑缝章的期望宽高
    ///   - document: 目标 PDF，至少两页
    static func makeStrips(image: UIImage, sealSize: CGSize, document: PDFDocument) throws -> [(page: PDFPage, annotation: CrossPageSealAnnotation)] {
        let pages = (0..<document.pageCount).compactMap { document.page(at: $0) }
        guard pages.count >= 2 else { throw BuildError.notEnoughPages }
        guard let cgImage = image.cgImage, cgImage.width >= pages.count, cgImage.height > 0,
              sealSize.width > 0, sealSize.height > 0 else { throw BuildError.invalidImage }

        let boxes = pages.map { $0.bounds(for: .cropBox) }
        let rotations = pages.map(normalizedRotation)
        let userUnits = pages.map(\.effectiveUserUnit)
        let visualSizes = zip(boxes, rotations).map { visualSize(of: $0.0, rotation: $0.1) }
        let physicalVisualSizes = zip(visualSizes, userUnits).map {
            CGSize(width: $0.0.width * $0.1, height: $0.0.height * $0.1)
        }

        let pixelWidth = CGFloat(cgImage.width)
        let pixelHeight = CGFloat(cgImage.height)

        // 以整数像素切分，最后一条吸收余数，避免拼合时出现缝隙。
        let edges = (0...pages.count).map { Int((CGFloat($0) * pixelWidth / CGFloat(pages.count)).rounded(.down)) }
        let stripPixelWidths = (0..<pages.count).map { CGFloat(edges[$0 + 1] - edges[$0]) }

        let minVisualHeight = physicalVisualSizes.map(\.height).min() ?? 0
        var scale = min(sealSize.width / pixelWidth, sealSize.height / pixelHeight, minVisualHeight / pixelHeight)
        for (vSize, stripWidth) in zip(physicalVisualSizes, stripPixelWidths) where stripWidth > 0 {
            scale = min(scale, vSize.width / stripWidth)
        }
        guard scale.isFinite, scale > 0 else { throw BuildError.invalidImage }

        let physicalDisplayHeight = pixelHeight * scale
        // 与 Web 版一致：距视觉页面顶部的物理距离在所有页上相同。
        let physicalTopOffset = (minVisualHeight - physicalDisplayHeight) / 2
        let groupID = UUID()

        return try pages.indices.map { index in
            let cropRect = CGRect(x: CGFloat(edges[index]), y: 0, width: stripPixelWidths[index], height: pixelHeight)
            guard let strip = cgImage.cropping(to: cropRect) else { throw BuildError.invalidImage }
            let box = boxes[index]
            let rotation = rotations[index]
            let unit = max(0.0001, userUnits[index])
            let stripW = (stripPixelWidths[index] * scale) / unit
            let displayHeight = physicalDisplayHeight / unit
            let topOffset = physicalTopOffset / unit
            let bounds: CGRect
            switch rotation {
            case 90:
                bounds = CGRect(x: box.minX + topOffset,
                                y: box.maxY - stripW,
                                width: displayHeight,
                                height: stripW)
            case 180:
                bounds = CGRect(x: box.minX,
                                y: box.minY + topOffset,
                                width: stripW,
                                height: displayHeight)
            case 270:
                bounds = CGRect(x: box.maxX - topOffset - displayHeight,
                                y: box.minY,
                                width: displayHeight,
                                height: stripW)
            default:
                bounds = CGRect(x: box.maxX - stripW,
                                y: box.maxY - topOffset - displayHeight,
                                width: stripW,
                                height: displayHeight)
            }
            let annotation = CrossPageSealAnnotation(stripImage: UIImage(cgImage: strip, scale: image.scale, orientation: .up),
                                                     bounds: bounds,
                                                     groupID: groupID)
            return (pages[index], annotation)
        }
    }

    /// 文档中与给定切片同组的所有切片（包含自身）。
    static func siblings(of annotation: PDFAnnotation, in document: PDFDocument?) -> [PDFAnnotation] {
        guard let document, let targetID = groupID(for: annotation) else { return [annotation] }
        var result: [PDFAnnotation] = []
        for index in 0..<document.pageCount {
            guard let page = document.page(at: index) else { continue }
            for candidate in page.annotations where groupID(for: candidate) == targetID {
                result.append(candidate)
            }
        }
        return result.isEmpty ? [annotation] : result
    }

    /// 将同一页上拖动位置差转换成视觉垂直方向位移（视觉向上为正）。
    static func visualDeltaY(on page: PDFPage, from center: CGPoint, to targetCenter: CGPoint) -> CGFloat {
        switch normalizedRotation(page) {
        case 90: return -(targetCenter.x - center.x)
        case 180: return -(targetCenter.y - center.y)
        case 270: return targetCenter.x - center.x
        default: return targetCenter.y - center.y
        }
    }

    /// 整组沿视觉垂直方向移动 `physicalDeltaY`（按 1pt 物理点计），并限制每一条都不超出各自页面。返回实际物理移动量。
    @discardableResult
    static func moveGroup(_ strips: [PDFAnnotation], by physicalDeltaY: CGFloat) -> CGFloat {
        var delta = physicalDeltaY
        for strip in strips {
            guard let page = strip.page else { continue }
            let unit = max(0.0001, page.effectiveUserUnit)
            let box = page.bounds(for: .cropBox)
            switch normalizedRotation(page) {
            case 90:
                // 视觉向上 = -X
                delta = min(delta, (strip.bounds.minX - box.minX) * unit)
                delta = max(delta, (strip.bounds.maxX - box.maxX) * unit)
            case 180:
                // 视觉向上 = -Y
                delta = min(delta, (strip.bounds.minY - box.minY) * unit)
                delta = max(delta, (strip.bounds.maxY - box.maxY) * unit)
            case 270:
                // 视觉向上 = +X
                delta = min(delta, (box.maxX - strip.bounds.maxX) * unit)
                delta = max(delta, (box.minX - strip.bounds.minX) * unit)
            default:
                // 视觉向上 = +Y
                delta = min(delta, (box.maxY - strip.bounds.maxY) * unit)
                delta = max(delta, (box.minY - strip.bounds.minY) * unit)
            }
        }
        guard delta != 0 else { return 0 }
        for strip in strips {
            guard let page = strip.page else { continue }
            let pageDelta = delta / max(0.0001, page.effectiveUserUnit)
            switch normalizedRotation(page) {
            case 90:
                strip.bounds = strip.bounds.offsetBy(dx: -pageDelta, dy: 0)
            case 180:
                strip.bounds = strip.bounds.offsetBy(dx: 0, dy: -pageDelta)
            case 270:
                strip.bounds = strip.bounds.offsetBy(dx: pageDelta, dy: 0)
            default:
                strip.bounds = strip.bounds.offsetBy(dx: 0, dy: pageDelta)
            }
        }
        return delta
    }
}
