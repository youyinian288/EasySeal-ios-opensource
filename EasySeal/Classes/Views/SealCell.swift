//
//  SealCell.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import SwiftUI
import ImageIO

// 为SealItem类型添加扩展，增加图片相关的计算属性与内存缓存
extension SealItem {
    private static let fullImageCache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 64
        cache.totalCostLimit = 96 * 1024 * 1024
        return cache
    }()

    private static let thumbnailImageCache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 128
        cache.totalCostLimit = 24 * 1024 * 1024
        return cache
    }()

    private static let signingImageCache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 32
        cache.totalCostLimit = 48 * 1024 * 1024
        return cache
    }()

    var imageCacheKey: NSString {
        "\(id)-\(modifyDate.timeIntervalSince1970)" as NSString
    }

    private static func pixelCost(of image: UIImage) -> Int {
        image.cgImage.map { $0.bytesPerRow * $0.height }
            ?? Int(image.size.width * image.scale * image.size.height * image.scale * 4)
    }

    func primeImageCaches(with image: UIImage) {
        let key = imageCacheKey
        let cost = Self.pixelCost(of: image)
        Self.fullImageCache.setObject(image, forKey: key, cost: cost)
        Self.thumbnailImageCache.removeObject(forKey: key)
        Self.signingImageCache.removeObject(forKey: key)
    }

    var cachedGridThumbnail: UIImage? {
        Self.thumbnailImageCache.object(forKey: imageCacheKey)
    }

    var cachedFullOrThumbnailImage: UIImage? {
        let key = imageCacheKey
        return Self.fullImageCache.object(forKey: key) ?? Self.thumbnailImageCache.object(forKey: key)
    }

    // 返回网格列表展示用的降采样缩略图（避免主线程每次重读磁盘及渲染 2048px 原图）
    var gridThumbnailImage: UIImage? {
        Self.loadCachedGridThumbnail(filePath: filePath, cacheKey: imageCacheKey)
    }

    static func loadCachedGridThumbnail(filePath: URL, cacheKey: NSString) -> UIImage? {
        if let cached = Self.thumbnailImageCache.object(forKey: cacheKey) {
            return cached
        }
        let url = filePath as CFURL
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: 512
        ]
        if let source = CGImageSourceCreateWithURL(url, nil),
           let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) {
            let thumbnail = UIImage(cgImage: cgImage)
            Self.thumbnailImageCache.setObject(thumbnail, forKey: cacheKey, cost: cgImage.bytesPerRow * cgImage.height)
            return thumbnail
        }
        if let full = Self.loadCachedSealImage(filePath: filePath, cacheKey: cacheKey) {
            Self.thumbnailImageCache.setObject(full, forKey: cacheKey, cost: Self.pixelCost(of: full))
            return full
        }
        return nil
    }

    // 返回SwiftUI的Image类型（可选值），用于在SwiftUI视图中显示
    var image: Image? {
        guard let uiimage = gridThumbnailImage else {
            return nil
        }
        
        // 将UIImage转换为SwiftUI的Image，并设置可缩放且使用原始渲染模式（不应用 tint 颜色）
        return Image(uiImage: uiimage)
            .resizable() // 允许图片缩放
            .renderingMode(.original) // 使用图片原始颜色，不受父视图tint影响
    }
    
    // Use the same saved image as the preview, so signing does not depend on
    // a second offscreen SwiftUI rendering with potentially different layout.
    // Trim transparent padding on rect/triangle seals so legacy 1:1 snapshots don't squash on PDFs.
    var signingImage: UIImage? {
        let key = imageCacheKey
        if sealType == .rect || sealType == .triangle {
            if let cached = Self.signingImageCache.object(forKey: key) {
                return cached
            }
            guard let image = sealImage else { return nil }
            let trimmed = image.trimmedTransparentBorder()
            Self.signingImageCache.setObject(trimmed, forKey: key, cost: Self.pixelCost(of: trimmed))
            return trimmed
        }
        return sealImage
    }

    // 返回UIKit的UIImage类型（可选值），用于需要UIImage的场景（带 NSCache 缓存）
    var sealImage: UIImage? {
        Self.loadCachedSealImage(filePath: filePath, cacheKey: imageCacheKey)
    }

    static func loadCachedSealImage(filePath: URL, cacheKey: NSString) -> UIImage? {
        if let cached = Self.fullImageCache.object(forKey: cacheKey) {
            return cached
        }
        guard let uiimage = UIImage(contentsOfFile: filePath.path) else {
            return nil
        }
        let cost = uiimage.cgImage.map { $0.bytesPerRow * $0.height } ?? 0
        Self.fullImageCache.setObject(uiimage, forKey: cacheKey, cost: cost)
        return uiimage
    }
}


// 印章单元格视图，用于在列表中展示单个SealItem
struct SealCell: View {
    // 观察SealItem对象的变化，当对象属性改变时自动刷新视图
    @ObservedObject var item: SealItem
    @State private var thumbnail: UIImage?
    @State private var thumbnailKey: String = ""

    private var currentTaskKey: String {
        "\(item.id)-\(item.modifyDate.timeIntervalSince1970)"
    }

    var body: some View {
        let validStateThumb = thumbnailKey == currentTaskKey ? thumbnail : nil
        let displayImage = item.cachedGridThumbnail ?? validStateThumb
        Group {
            if let displayImage {
                Image(uiImage: displayImage)
                    .resizable()
                    .renderingMode(.original)
                    .scaledToFit()
            } else {
                Color.clear
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color.accentColor, lineWidth: 2)
        )
        .task(id: currentTaskKey) {
            let key = currentTaskKey
            if let cached = item.cachedGridThumbnail {
                thumbnail = cached
                thumbnailKey = key
                return
            }
            let filePath = item.filePath
            let cacheKey = item.imageCacheKey
            let loaded = await Task.detached(priority: .userInitiated) {
                SealItem.loadCachedGridThumbnail(filePath: filePath, cacheKey: cacheKey)
            }.value
            if !Task.isCancelled {
                thumbnail = loaded
                thumbnailKey = key
            }
        }
    }
}

struct SealCell_Previews: PreviewProvider {
    static var item = SealItem.demo
    static var previews: some View {
        SealCell(item: SealItem.demo)
    }
}
