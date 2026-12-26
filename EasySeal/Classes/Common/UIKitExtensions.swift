//
//  UIKitExtensions.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import UIKit

extension UIWindow {
    static var activeKeyWindow: UIWindow? {
        let windows = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
        return windows.first { $0.isKeyWindow } ?? windows.first
    }

    static var activeDisplayScale: CGFloat {
        if let scale = activeKeyWindow?.traitCollection.displayScale, scale > 0 {
            return scale
        }
        if let scale = activeKeyWindow?.windowScene?.screen.scale, scale > 0 {
            return scale
        }
        return UITraitCollection.current.displayScale > 0 ? UITraitCollection.current.displayScale : 2.0
    }
}

extension UIColor {
    open class var appTintColor: UIColor {
        return UIColor(named: "AppTintColor") ?? UIColor.label
    }
}

extension String {
    func localized(bundle: Bundle = .main, tableName: String = "Localizable") -> String {
        #if DEBUG
        if bundle == .main, let language = SealLanguage.preview,
           let url = bundle.url(forResource: language.rawValue, withExtension: "lproj"),
           let previewBundle = Bundle(url: url) {
            return previewBundle.localizedString(forKey: self, value: self, table: tableName)
        }
        #endif
        return bundle.localizedString(forKey: self, value: self, table: tableName)
    }

    func localizedWithColon(bundle: Bundle = .main, tableName: String = "Localizable") -> String {
        String(
            format: "Label colon format".localized(bundle: bundle, tableName: tableName),
            self.localized(bundle: bundle, tableName: tableName)
        )
    }
}

// MARK: - Haptic Feedback

/// 统一的触觉反馈入口，避免各页面重复创建反馈生成器。
enum HapticFeedback {
    /// 轻冲击反馈，用于内购套餐切换等轻量选择场景。
    static func lightImpact() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred()
    }
}

extension UIImage {
    /// 裁剪图片四周透明留白（用于将旧版 1:1 方形快照中的矩形/三角印章还原为真实比例）。
    func trimmedTransparentBorder(alphaThreshold: UInt8 = 8) -> UIImage {
        guard let cgImage else { return self }
        let width = cgImage.width
        let height = cgImage.height
        guard width > 4, height > 4 else { return self }

        var pixels = [UInt8](repeating: 0, count: width * height)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let baseAddress = buffer.baseAddress,
                  let alphaContext = CGContext(
                    data: baseAddress,
                    width: width,
                    height: height,
                    bitsPerComponent: 8,
                    bytesPerRow: width,
                    space: CGColorSpaceCreateDeviceGray(),
                    bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue
                  ) else {
                return false
            }
            alphaContext.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { return self }

        var minX = width
        var minY = height
        var maxX = -1
        var maxY = -1
        pixels.withUnsafeBufferPointer { buffer in
            guard let ptr = buffer.baseAddress else { return }

            // 从顶部向内扫描，找到第一个非透明行
            topLoop: for y in 0..<height {
                let rowOffset = y * width
                for x in 0..<width {
                    if ptr[rowOffset + x] > alphaThreshold {
                        minY = y
                        break topLoop
                    }
                }
            }
            guard minY < height else { return }

            // 从底部向内扫描，找到最后一个非透明行
            bottomLoop: for y in stride(from: height - 1, through: minY, by: -1) {
                let rowOffset = y * width
                for x in 0..<width {
                    if ptr[rowOffset + x] > alphaThreshold {
                        maxY = y
                        break bottomLoop
                    }
                }
            }
            guard maxY >= minY else { return }

            // 从左侧向内扫描，仅遍历 [minY...maxY]
            leftLoop: for x in 0..<width {
                var offset = minY * width + x
                for _ in minY...maxY {
                    if ptr[offset] > alphaThreshold {
                        minX = x
                        break leftLoop
                    }
                    offset += width
                }
            }
            guard minX < width else { return }

            // 从右侧向内扫描，仅遍历 [minY...maxY]
            rightLoop: for x in stride(from: width - 1, through: minX, by: -1) {
                var offset = minY * width + x
                for _ in minY...maxY {
                    if ptr[offset] > alphaThreshold {
                        maxX = x
                        break rightLoop
                    }
                    offset += width
                }
            }
        }

        guard maxX >= minX, maxY >= minY else { return self }
        let cropRect = CGRect(
            x: minX,
            y: minY,
            width: maxX - minX + 1,
            height: maxY - minY + 1
        )
        if Int(cropRect.width) == width && Int(cropRect.height) == height {
            return self
        }
        guard let cropped = cgImage.cropping(to: cropRect) else { return self }
        return UIImage(cgImage: cropped, scale: scale, orientation: imageOrientation)
    }

    // MARK: - PNG pHYs Physical Size Metadata

    private static let pngSignatureBytes: [UInt8] = [137, 80, 78, 71, 13, 10, 26, 10]

    private static let pngCrcTable: [UInt32] = {
        (0..<256).map { n -> UInt32 in
            var c = UInt32(n)
            for _ in 0..<8 {
                c = (c & 1) != 0 ? (0xEDB88320 ^ (c >> 1)) : (c >> 1)
            }
            return c
        }
    }()

    private static func pngCrc32(_ bytes: [UInt8]) -> UInt32 {
        var c: UInt32 = 0xFFFFFFFF
        for byte in bytes {
            let idx = Int((c ^ UInt32(byte)) & 0xFF)
            c = pngCrcTable[idx] ^ (c >> 8)
        }
        return c ^ 0xFFFFFFFF
    }

    private static func appendBigEndianUInt32(_ value: UInt32, to data: inout Data) {
        var be = value.bigEndian
        withUnsafeBytes(of: &be) { data.append(contentsOf: $0) }
    }

    private static func readBigEndianUInt32(from bytes: [UInt8], at offset: Int) -> UInt32 {
        (UInt32(bytes[offset]) << 24)
            | (UInt32(bytes[offset + 1]) << 16)
            | (UInt32(bytes[offset + 2]) << 8)
            | UInt32(bytes[offset + 3])
    }

    /// 构造标准 PNG `pHYs` 块（像素/米），使 Word/WPS/Photoshop/打印驱动按精确毫米尺寸渲染。
    private static func buildPngPhysChunk(ppmX: UInt32, ppmY: UInt32) -> Data {
        var body: [UInt8] = [0x70, 0x48, 0x59, 0x73] // "pHYs"
        body.append(contentsOf: [
            UInt8((ppmX >> 24) & 0xFF), UInt8((ppmX >> 16) & 0xFF),
            UInt8((ppmX >> 8) & 0xFF), UInt8(ppmX & 0xFF),
            UInt8((ppmY >> 24) & 0xFF), UInt8((ppmY >> 16) & 0xFF),
            UInt8((ppmY >> 8) & 0xFF), UInt8(ppmY & 0xFF),
            1 // unit = meter
        ])
        let crc = pngCrc32(body)
        var chunk = Data(capacity: 21)
        appendBigEndianUInt32(9, to: &chunk)
        chunk.append(contentsOf: body)
        appendBigEndianUInt32(crc, to: &chunk)
        return chunk
    }

    /// 在 PNG 二进制数据中注入或替换 `pHYs` 块，记录精确的物理毫米尺寸。
    static func injectPngPhysicalSizeMm(
        _ pngData: Data,
        pixelWidth: Int,
        pixelHeight: Int,
        physicalSizeMm: (width: CGFloat, height: CGFloat)
    ) -> Data {
        guard pngData.count >= 33,
              pixelWidth > 0, pixelHeight > 0,
              physicalSizeMm.width > 0, physicalSizeMm.height > 0 else {
            return pngData
        }
        let bytes = [UInt8](pngData)
        guard Array(bytes[0..<8]) == pngSignatureBytes else { return pngData }

        let ppmX = UInt32(max(1, min(Int(UInt32.max), Int((Double(pixelWidth) / (Double(physicalSizeMm.width) / 1000.0)).rounded()))))
        let ppmY = UInt32(max(1, min(Int(UInt32.max), Int((Double(pixelHeight) / (Double(physicalSizeMm.height) / 1000.0)).rounded()))))
        let physChunk = buildPngPhysChunk(ppmX: ppmX, ppmY: ppmY)

        var output = Data(capacity: pngData.count + physChunk.count)
        output.append(contentsOf: bytes[0..<8])

        var offset = 8
        var inserted = false
        while offset + 12 <= bytes.count {
            let length = Int(readBigEndianUInt32(from: bytes, at: offset))
            let chunkEnd = offset + 12 + length
            guard length >= 0, chunkEnd <= bytes.count else { return pngData }

            let isIHDR = bytes[offset + 4] == 0x49 && bytes[offset + 5] == 0x48
                && bytes[offset + 6] == 0x44 && bytes[offset + 7] == 0x52
            let isPHYs = bytes[offset + 4] == 0x70 && bytes[offset + 5] == 0x48
                && bytes[offset + 6] == 0x59 && bytes[offset + 7] == 0x73

            if isPHYs {
                offset = chunkEnd
                continue
            }

            output.append(contentsOf: bytes[offset..<chunkEnd])
            if isIHDR && !inserted {
                output.append(physChunk)
                inserted = true
            }
            offset = chunkEnd
        }

        return inserted ? output : pngData
    }

    /// 导出携带精确 `pHYs` 物理尺寸元数据的 PNG 数据。
    func pngDataWithPhysicalSizeMm(_ physicalSizeMm: (width: CGFloat, height: CGFloat)) -> Data? {
        guard let raw = self.pngData() else { return nil }
        let pixelW = cgImage?.width ?? Int((size.width * scale).rounded())
        let pixelH = cgImage?.height ?? Int((size.height * scale).rounded())
        return Self.injectPngPhysicalSizeMm(raw, pixelWidth: pixelW, pixelHeight: pixelH, physicalSizeMm: physicalSizeMm)
    }

    /// 为磁盘上已有但缺少 `pHYs` 物理尺寸信息的旧版 PNG 补写精确 DPI 元数据（便于直接分享到 Word/WPS）。
    static func ensurePngFileHasPhysicalSizeMm(at url: URL, physicalSizeMm: (width: CGFloat, height: CGFloat)) {
        guard physicalSizeMm.width > 0, physicalSizeMm.height > 0,
              let data = try? Data(contentsOf: url),
              data.count >= 33 else { return }
        let bytes = [UInt8](data)
        guard Array(bytes[0..<8]) == pngSignatureBytes else { return }
        // IHDR 紧跟在 8 字节签名之后：offset 16..19 为 width，20..23 为 height
        let ihdrLen = Int(readBigEndianUInt32(from: bytes, at: 8))
        guard ihdrLen >= 8,
              bytes[12] == 0x49, bytes[13] == 0x48, bytes[14] == 0x44, bytes[15] == 0x52 else { return }
        let pixelW = Int(readBigEndianUInt32(from: bytes, at: 16))
        let pixelH = Int(readBigEndianUInt32(from: bytes, at: 20))
        let updated = injectPngPhysicalSizeMm(data, pixelWidth: pixelW, pixelHeight: pixelH, physicalSizeMm: physicalSizeMm)
        if updated != data {
            try? updated.write(to: url, options: .atomic)
        }
    }
}
