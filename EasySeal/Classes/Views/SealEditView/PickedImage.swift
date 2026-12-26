//
//  PickedImage.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import SwiftUI
import UIKit

public enum PickedImage: String, Codable, CaseIterable {
    case none
    case star
    case crown
    case shieldCheck
    case globe
    case gear
    case scale
    case custom

    var image: Image? {
        switch self {
        case .star:
            return Image(systemName: "star.fill")
        case .crown:
            return Image(systemName: "crown.fill")
        case .shieldCheck:
            return Image(systemName: "checkmark.shield.fill")
        case .globe:
            return Image(systemName: "globe")
        case .gear:
            return Image(systemName: "gearshape.fill")
        case .scale:
            return Image(systemName: "scalemass.fill")
        case .none, .custom:
            return nil
        }
    }

    var title: String {
        switch self {
        case .none: return "Center icon none".localized()
        case .star: return "Center icon star".localized()
        case .crown: return "Center icon crown".localized()
        case .shieldCheck: return "Center icon shield".localized()
        case .globe: return "Center icon globe".localized()
        case .gear: return "Center icon gear".localized()
        case .scale: return "Center icon scale".localized()
        case .custom: return "Center icon logo".localized()
        }
    }

    /// All choices exposed in the scrollable DIY icon picker.
    static var editorChoices: [PickedImage] {
        [.none, .star, .custom, .crown, .shieldCheck, .globe, .gear, .scale]
    }
}

/// Renders the center emblem of a round or ellipse seal (built-in symbol or custom uploaded logo).
struct SealCenterImageView: View {
    let config: ImageConfig
    let sealColor: UIColor

    var body: some View {
        switch config.image {
        case .none:
            EmptyView()
        case .star, .crown, .shieldCheck, .globe, .gear, .scale:
            if let img = config.image.image {
                img
                    .resizable()
                    .scaledToFit()
                    .frame(width: config.side, height: config.side)
                    .foregroundColor(Color(sealColor))
            }
        case .custom:
            if let rendered = config.renderedCustomUIImage(tintedWith: sealColor) {
                let base = Image(uiImage: rendered)
                    .resizable()
                    .renderingMode(.original)
                    .scaledToFit()
                    .frame(width: config.side, height: config.side)
                if config.circularCrop == true {
                    base.clipShape(Circle())
                } else {
                    base
                }
            }
        }
    }
}

enum SealLogoProcessor {
    private static let tintedCache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 48
        cache.totalCostLimit = 16 * 1024 * 1024
        return cache
    }()

    /// Resizes a user-picked logo image to a compact square-bounded PNG suitable for storing in seal JSON.
    static func normalizedPNGData(from image: UIImage, maxDimension: CGFloat = 320) -> Data? {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }
        let scale = min(1.0, maxDimension / max(size.width, size.height))
        let targetSize = CGSize(
            width: max(1, floor(size.width * scale)),
            height: max(1, floor(size.height * scale))
        )
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = false
        let resized = UIGraphicsImageRenderer(size: targetSize, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
        return resized.pngData()
    }

    /// Loads an image from a security-scoped file URL (e.g. transparent PNG from Files / iCloud Drive).
    static func loadUIImage(from url: URL) -> UIImage? {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    /// Converts a logo image into monochrome stamp ink:
    /// - Transparent PNGs keep their alpha silhouette.
    /// - Opaque logos (e.g. black/colored logo on white/light-gray background) knock out pixels brighter than `whiteThreshold`.
    static func monochromeInkImage(from data: Data, color: UIColor, whiteThreshold: CGFloat = 0.85) -> UIImage? {
        let clampedThreshold = max(0.45, min(0.96, whiteThreshold))
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        let tKey = Int(round(clampedThreshold * 100))
        let key = "\(data.hashValue)-\(data.count)-\(Int(r * 255))-\(Int(g * 255))-\(Int(b * 255))-\(tKey)" as NSString
        if let cached = tintedCache.object(forKey: key) {
            return cached
        }
        guard let source = UIImage(data: data), let cgImage = source.cgImage else { return nil }
        let width = cgImage.width
        let height = cgImage.height
        guard width > 0, height > 0 else { return nil }

        let bytesPerPixel = 4
        let bytesPerRow = width * bytesPerPixel
        var pixels = [UInt8](repeating: 0, count: height * bytesPerRow)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: &pixels,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return source
        }
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

        var transparentCount = 0
        let totalPixels = width * height
        for i in stride(from: 0, to: pixels.count, by: 4) {
            if pixels[i + 3] < 235 {
                transparentCount += 1
            }
        }
        let hasAlphaMask = Double(transparentCount) / Double(max(1, totalPixels)) > 0.05

        let targetR = UInt8(max(0, min(255, Int(round(r * 255)))))
        let targetG = UInt8(max(0, min(255, Int(round(g * 255)))))
        let targetB = UInt8(max(0, min(255, Int(round(b * 255)))))
        let softLow = max(0.25, clampedThreshold - 0.22)
        let softSpan = max(0.05, clampedThreshold - softLow)

        for i in stride(from: 0, to: pixels.count, by: 4) {
            let alphaByte = pixels[i + 3]
            if alphaByte == 0 {
                continue
            }
            let alphaF = CGFloat(alphaByte) / 255.0
            let pr = min(1.0, CGFloat(pixels[i]) / 255.0 / max(alphaF, 0.001))
            let pg = min(1.0, CGFloat(pixels[i + 1]) / 255.0 / max(alphaF, 0.001))
            let pb = min(1.0, CGFloat(pixels[i + 2]) / 255.0 / max(alphaF, 0.001))
            let luminance = 0.299 * pr + 0.587 * pg + 0.114 * pb

            let outAlpha: CGFloat
            if hasAlphaMask {
                outAlpha = alphaF
            } else if luminance >= clampedThreshold {
                outAlpha = 0
            } else if luminance > softLow {
                outAlpha = alphaF * (clampedThreshold - luminance) / softSpan
            } else {
                outAlpha = alphaF
            }

            let outA = UInt8(max(0, min(255, Int(round(outAlpha * 255)))))
            pixels[i] = UInt8((Int(targetR) * Int(outA)) / 255)
            pixels[i + 1] = UInt8((Int(targetG) * Int(outA)) / 255)
            pixels[i + 2] = UInt8((Int(targetB) * Int(outA)) / 255)
            pixels[i + 3] = outA
        }

        guard let outCG = ctx.makeImage() else { return source }
        let outImage = UIImage(cgImage: outCG, scale: source.scale, orientation: .up)
        tintedCache.setObject(outImage, forKey: key, cost: height * bytesPerRow)
        return outImage
    }
}
