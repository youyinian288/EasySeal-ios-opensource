import CoreGraphics
import Foundation
import ImageIO

enum SealImageExtraction {
    enum ColorMode: Equatable, Hashable, Sendable {
        case original
        case pure(r: UInt8, g: UInt8, b: UInt8)

        static let sealRed = ColorMode.pure(r: 205, g: 38, b: 38)
        static let sealBlue = ColorMode.pure(r: 23, g: 61, b: 143)
        static let sealBlack = ColorMode.pure(r: 28, g: 28, b: 32)
    }

    struct ExtractionOptions: Equatable, Sendable {
        var colorMode: ColorMode = .original
        var alphaGamma: Float = 1.0
    }

    final class MattingCache: @unchecked Sendable {
        let id = UUID()
        let width: Int
        let height: Int
        let sourceRGB: [UInt8]
        let backgroundRGB: [UInt8]
        let rawAlpha: [Float]

        fileprivate init(
            width: Int,
            height: Int,
            sourceRGB: [UInt8],
            backgroundRGB: [UInt8],
            rawAlpha: [Float]
        ) {
            self.width = width
            self.height = height
            self.sourceRGB = sourceRGB
            self.backgroundRGB = backgroundRGB
            self.rawAlpha = rawAlpha
        }
    }

    private static let maxWorkingDimension = 2048

    static func hasMeaningfulTransparency(_ image: CGImage) -> Bool {
        switch image.alphaInfo {
        case .none, .noneSkipFirst, .noneSkipLast:
            return false
        default:
            break
        }
        let sampleSide = 64
        let w = min(sampleSide, max(1, image.width))
        let h = min(sampleSide, max(1, image.height))
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(
                  data: &pixels,
                  width: w,
                  height: h,
                  bitsPerComponent: 8,
                  bytesPerRow: w * 4,
                  space: colorSpace,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else {
            return true
        }
        ctx.interpolationQuality = .low
        ctx.setBlendMode(.copy)
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        for i in stride(from: 3, to: pixels.count, by: 4) {
            if pixels[i] < 250 {
                return true
            }
        }
        return false
    }

    static func decode(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: 4096
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    // The selection is normalized to the displayed image, with its origin at the top left.
    static func crop(_ image: CGImage, to selection: CGRect) -> CGImage? {
        let width = CGFloat(image.width)
        let height = CGFloat(image.height)
        let rect = CGRect(x: selection.minX * width, y: selection.minY * height,
                          width: selection.width * width, height: selection.height * height)
        return image.cropping(to: rect.integral)
    }

    static func prepareMatting(
        from image: CGImage,
        automaticallyFrame: Bool,
        isCancelled: @Sendable () -> Bool = { false }
    ) -> MattingCache? {
        guard !Task.isCancelled, !isCancelled(), image.width > 0, image.height > 0 else { return nil }
        guard let workingImage = downscaleIfNeeded(image, maxDimension: maxWorkingDimension) else {
            return nil
        }
        let width = workingImage.width
        let height = workingImage.height
        guard let sourceRGB = extractTopDownRGB(from: workingImage) else {
            return nil
        }
        if Task.isCancelled || isCancelled() { return nil }

        let backgroundRGB = estimateBackgroundIllumination(from: workingImage, width: width, height: height)
            ?? sourceRGB
        if Task.isCancelled || isCancelled() { return nil }

        guard let rawAlpha = computeClassicalAlpha(
            sourceRGB: sourceRGB,
            backgroundRGB: backgroundRGB,
            width: width,
            height: height,
            automaticallyFrame: automaticallyFrame,
            isCancelled: isCancelled
        ) else {
            return nil
        }
        if Task.isCancelled || isCancelled() { return nil }

        return MattingCache(
            width: width,
            height: height,
            sourceRGB: sourceRGB,
            backgroundRGB: backgroundRGB,
            rawAlpha: rawAlpha
        )
    }

    static func render(
        from cache: MattingCache,
        options: ExtractionOptions,
        isCancelled: @Sendable () -> Bool = { false }
    ) -> CGImage? {
        let width = cache.width
        let height = cache.height
        let pixelCount = width * height
        guard pixelCount > 0 else { return nil }

        let stride = width * 4
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let bitmapInfo = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: stride,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ), let outputBytes = context.data?.assumingMemoryBound(to: UInt8.self) else {
            return nil
        }

        let gamma = max(0.2, options.alphaGamma)
        let applyGamma = abs(gamma - 1.0) > 1e-3
        let lutResolution = 1024
        let lutScale = Float(lutResolution)
        var gammaLUT = [Float](repeating: 0, count: lutResolution + 1)
        if applyGamma {
            for i in 1...lutResolution {
                gammaLUT[i] = powf(Float(i) / lutScale, gamma)
            }
        }

        if Task.isCancelled || isCancelled() { return nil }

        let bandCount = height >= 64
            ? max(1, min(ProcessInfo.processInfo.activeProcessorCount, height / 32))
            : 1
        var bandMinX = [Int](repeating: width, count: bandCount)
        var bandMinY = [Int](repeating: height, count: bandCount)
        var bandMaxX = [Int](repeating: -1, count: bandCount)
        var bandMaxY = [Int](repeating: -1, count: bandCount)

        let colorMode = options.colorMode
        let invNormRange: Float = 1.0 / 0.92

        cache.rawAlpha.withUnsafeBufferPointer { rawAlphaBuf in
            cache.sourceRGB.withUnsafeBufferPointer { srcBuf in
                cache.backgroundRGB.withUnsafeBufferPointer { bgBuf in
                    gammaLUT.withUnsafeBufferPointer { lutBuf in
                        bandMinX.withUnsafeMutableBufferPointer { minXBuf in
                            bandMinY.withUnsafeMutableBufferPointer { minYBuf in
                                bandMaxX.withUnsafeMutableBufferPointer { maxXBuf in
                                    bandMaxY.withUnsafeMutableBufferPointer { maxYBuf in
                                        guard let rawAlphaPtr = rawAlphaBuf.baseAddress,
                                              let srcPtr = srcBuf.baseAddress,
                                              let bgPtr = bgBuf.baseAddress,
                                              let lutPtr = lutBuf.baseAddress,
                                              let minXPtr = minXBuf.baseAddress,
                                              let minYPtr = minYBuf.baseAddress,
                                              let maxXPtr = maxXBuf.baseAddress,
                                              let maxYPtr = maxYBuf.baseAddress else {
                                            return
                                        }

                                        DispatchQueue.concurrentPerform(iterations: bandCount) { band in
                                            let yStart = band * height / bandCount
                                            let yEnd = (band + 1) * height / bandCount
                                            var localMinX = width
                                            var localMinY = height
                                            var localMaxX = -1
                                            var localMaxY = -1

                                            switch colorMode {
                                            case .original:
                                                for y in yStart..<yEnd {
                                                    if (y & 7) == 0 && isCancelled() { return }
                                                    let rowStart = y * width
                                                    for x in 0..<width {
                                                        let idx = rowStart + x
                                                        var alpha = rawAlphaPtr[idx]
                                                        if alpha < 0.05 {
                                                            alpha = 0
                                                        } else {
                                                            alpha = min(1.0, max(0.0, (alpha - 0.04) * invNormRange))
                                                            if applyGamma && alpha > 0 {
                                                                alpha = lutPtr[Int(alpha * lutScale + 0.5)]
                                                            }
                                                        }

                                                        let dstOffset = idx * 4
                                                        if alpha <= 0 {
                                                            outputBytes[dstOffset] = 0
                                                            outputBytes[dstOffset + 1] = 0
                                                            outputBytes[dstOffset + 2] = 0
                                                            outputBytes[dstOffset + 3] = 0
                                                            continue
                                                        }

                                                        let srcOffset = idx * 3
                                                        let denom = max(alpha, 0.25)
                                                        let invAlpha = 1.0 - alpha
                                                        let sr = Float(srcPtr[srcOffset])
                                                        let sg = Float(srcPtr[srcOffset + 1])
                                                        let sb = Float(srcPtr[srcOffset + 2])
                                                        let br = Float(bgPtr[srcOffset])
                                                        let bg = Float(bgPtr[srcOffset + 1])
                                                        let bb = Float(bgPtr[srcOffset + 2])
                                                        let fgR = min(255.0, max(0.0, (sr - invAlpha * br) / denom))
                                                        let fgG = min(255.0, max(0.0, (sg - invAlpha * bg) / denom))
                                                        let fgB = min(255.0, max(0.0, (sb - invAlpha * bb) / denom))

                                                        outputBytes[dstOffset] = UInt8(min(255.0, max(0.0, (fgR * alpha).rounded())))
                                                        outputBytes[dstOffset + 1] = UInt8(min(255.0, max(0.0, (fgG * alpha).rounded())))
                                                        outputBytes[dstOffset + 2] = UInt8(min(255.0, max(0.0, (fgB * alpha).rounded())))
                                                        outputBytes[dstOffset + 3] = UInt8(min(255.0, max(0.0, (alpha * 255.0).rounded())))

                                                        if alpha > 0.08 {
                                                            if x < localMinX { localMinX = x }
                                                            if x > localMaxX { localMaxX = x }
                                                            if y < localMinY { localMinY = y }
                                                            if y > localMaxY { localMaxY = y }
                                                        }
                                                    }
                                                }
                                            case let .pure(r, g, b):
                                                let fgR = Float(r)
                                                let fgG = Float(g)
                                                let fgB = Float(b)
                                                for y in yStart..<yEnd {
                                                    if (y & 7) == 0 && isCancelled() { return }
                                                    let rowStart = y * width
                                                    for x in 0..<width {
                                                        let idx = rowStart + x
                                                        var alpha = rawAlphaPtr[idx]
                                                        if alpha < 0.05 {
                                                            alpha = 0
                                                        } else {
                                                            alpha = min(1.0, max(0.0, (alpha - 0.04) * invNormRange))
                                                            if applyGamma && alpha > 0 {
                                                                alpha = lutPtr[Int(alpha * lutScale + 0.5)]
                                                            }
                                                        }

                                                        let dstOffset = idx * 4
                                                        if alpha <= 0 {
                                                            outputBytes[dstOffset] = 0
                                                            outputBytes[dstOffset + 1] = 0
                                                            outputBytes[dstOffset + 2] = 0
                                                            outputBytes[dstOffset + 3] = 0
                                                            continue
                                                        }

                                                        outputBytes[dstOffset] = UInt8(min(255.0, max(0.0, (fgR * alpha).rounded())))
                                                        outputBytes[dstOffset + 1] = UInt8(min(255.0, max(0.0, (fgG * alpha).rounded())))
                                                        outputBytes[dstOffset + 2] = UInt8(min(255.0, max(0.0, (fgB * alpha).rounded())))
                                                        outputBytes[dstOffset + 3] = UInt8(min(255.0, max(0.0, (alpha * 255.0).rounded())))

                                                        if alpha > 0.08 {
                                                            if x < localMinX { localMinX = x }
                                                            if x > localMaxX { localMaxX = x }
                                                            if y < localMinY { localMinY = y }
                                                            if y > localMaxY { localMaxY = y }
                                                        }
                                                    }
                                                }
                                            }

                                            minXPtr[band] = localMinX
                                            minYPtr[band] = localMinY
                                            maxXPtr[band] = localMaxX
                                            maxYPtr[band] = localMaxY
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        var minX = width
        var minY = height
        var maxX = -1
        var maxY = -1
        for band in 0..<bandCount {
            if bandMinX[band] < minX { minX = bandMinX[band] }
            if bandMinY[band] < minY { minY = bandMinY[band] }
            if bandMaxX[band] > maxX { maxX = bandMaxX[band] }
            if bandMaxY[band] > maxY { maxY = bandMaxY[band] }
        }

        guard !Task.isCancelled, !isCancelled(), minX <= maxX, minY <= maxY, let fullCutout = context.makeImage() else {
            return nil
        }

        let pad = max(6, min(width, height) / 60)
        let cropX = max(0, minX - pad)
        let cropY = max(0, minY - pad)
        let cropRight = min(width, maxX + 1 + pad)
        let cropBottom = min(height, maxY + 1 + pad)
        let cropRect = CGRect(x: cropX, y: cropY, width: cropRight - cropX, height: cropBottom - cropY)
        return fullCutout.cropping(to: cropRect)
    }

    static func extractSeal(
        from image: CGImage,
        automaticallyFrame: Bool,
        options: ExtractionOptions = .init()
    ) -> CGImage? {
        guard let cache = prepareMatting(from: image, automaticallyFrame: automaticallyFrame) else {
            return nil
        }
        return render(from: cache, options: options)
    }

    // MARK: - Classical Background-Difference Ink Extraction

    private static func computeClassicalAlpha(
        sourceRGB: [UInt8],
        backgroundRGB: [UInt8],
        width: Int,
        height: Int,
        automaticallyFrame: Bool,
        isCancelled: @Sendable () -> Bool
    ) -> [Float]? {
        let pixelCount = width * height
        guard pixelCount > 0 else { return nil }

        var rawAlpha = [Float](repeating: 0, count: pixelCount)
        var rowInkCounts = [Int](repeating: 0, count: height)
        var columnInkCounts = [Int](repeating: 0, count: width)
        var fgCount = 0

        let noiseFloor: Float = 0.08
        let invRange: Float = 1.0 / (0.42 - noiseFloor)

        for y in 0..<height {
            if (y & 15) == 0 && (Task.isCancelled || isCancelled()) { return nil }
            let rowStart = y * width
            for x in 0..<width {
                let idx = rowStart + x
                let offset = idx * 3
                let sr = Int(sourceRGB[offset])
                let sg = Int(sourceRGB[offset + 1])
                let sb = Int(sourceRGB[offset + 2])
                let br = Int(backgroundRGB[offset])
                let bg = Int(backgroundRGB[offset + 1])
                let bb = Int(backgroundRGB[offset + 2])

                // Ink absorbs light relative to the local estimated paper illumination.
                let dr = max(0, br - sr)
                let dg = max(0, bg - sg)
                let db = max(0, bb - sb)
                let maxDrop = Float(max(dr, max(dg, db))) / 255.0

                // Preserve saturated colored ink (e.g. red/blue stamps) even on dim paper.
                let ar = abs(sr - br)
                let ag = abs(sg - bg)
                let ab = abs(sb - bb)
                let chromaDiff = Float(max(ar, max(ag, ab)) - min(ar, min(ag, ab))) / 255.0

                let signal = max(maxDrop, chromaDiff)
                if signal > noiseFloor {
                    let alpha = min(1.0, (signal - noiseFloor) * invRange)
                    rawAlpha[idx] = alpha
                    if alpha > 0.12 {
                        fgCount += 1
                        rowInkCounts[y] += 1
                        columnInkCounts[x] += 1
                    }
                }
            }
        }

        guard fgCount >= 16 else { return nil }

        if automaticallyFrame {
            let gap = max(12, min(width, height) / 14)
            let minimumInk = max(2, min(width, height) / 160)
            let rowRange = dominantSpan(in: rowInkCounts, gap: gap, minimumInk: minimumInk)
            let colRange = dominantSpan(in: columnInkCounts, gap: gap, minimumInk: minimumInk)
            if rowRange != nil || colRange != nil {
                let keepRows = rowRange ?? 0..<height
                let keepCols = colRange ?? 0..<width
                var keptCount = 0
                for y in 0..<height {
                    let rowStart = y * width
                    let rowInside = keepRows.contains(y)
                    for x in 0..<width {
                        let idx = rowStart + x
                        if !rowInside || !keepCols.contains(x) {
                            rawAlpha[idx] = 0
                        } else if rawAlpha[idx] > 0.12 {
                            keptCount += 1
                        }
                    }
                }
                guard keptCount >= 16 else { return nil }
            }
        }

        return rawAlpha
    }

    // Separate distant objects only when a single band clearly spans more of the image.
    private static func dominantSpan(in counts: [Int], gap: Int, minimumInk: Int) -> Range<Int>? {
        var spans: [Range<Int>] = []
        for index in counts.indices where counts[index] >= minimumInk {
            if let last = spans.last, index - last.upperBound < gap {
                spans[spans.count - 1] = last.lowerBound..<(index + 1)
            } else {
                spans.append(index..<(index + 1))
            }
        }
        spans.sort { $0.count > $1.count }
        guard spans.count > 1, spans[0].count >= spans[1].count + gap else { return nil }
        let main = spans[0]
        let margin = gap / 3
        return max(0, main.lowerBound - margin)..<min(counts.count, main.upperBound + margin)
    }

    // MARK: - Working Image & Background Illumination Estimation

    private static func downscaleIfNeeded(_ image: CGImage, maxDimension: Int) -> CGImage? {
        let w = image.width
        let h = image.height
        guard max(w, h) > maxDimension else { return image }

        let scale = Double(maxDimension) / Double(max(w, h))
        let dstW = max(1, Int((Double(w) * scale).rounded()))
        let dstH = max(1, Int((Double(h) * scale).rounded()))
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let bitmapInfo = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
        guard let ctx = CGContext(
            data: nil,
            width: dstW,
            height: dstH,
            bitsPerComponent: 8,
            bytesPerRow: dstW * 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else {
            return nil
        }
        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: dstW, height: dstH))
        return ctx.makeImage()
    }

    private static func extractTopDownRGB(from image: CGImage) -> [UInt8]? {
        let w = image.width
        let h = image.height
        let stride = w * 4
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let bitmapInfo = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
        guard let ctx = CGContext(
            data: nil,
            width: w,
            height: h,
            bitsPerComponent: 8,
            bytesPerRow: stride,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ), let ptr = ctx.data?.assumingMemoryBound(to: UInt8.self) else {
            return nil
        }
        ctx.setFillColor(red: 1, green: 1, blue: 1, alpha: 1)
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))

        var rgb = [UInt8](repeating: 0, count: w * h * 3)
        for i in 0..<(w * h) {
            let src = i * 4
            let dst = i * 3
            rgb[dst] = ptr[src]
            rgb[dst + 1] = ptr[src + 1]
            rgb[dst + 2] = ptr[src + 2]
        }
        return rgb
    }

    private static func estimateBackgroundIllumination(
        from image: CGImage,
        width: Int,
        height: Int
    ) -> [UInt8]? {
        let maxSide = 256
        let scale = min(1.0, Double(maxSide) / Double(max(width, height)))
        let smallW = max(1, Int((Double(width) * scale).rounded()))
        let smallH = max(1, Int((Double(height) * scale).rounded()))
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let bitmapInfo = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue

        guard let smallCtx = CGContext(
            data: nil,
            width: smallW,
            height: smallH,
            bitsPerComponent: 8,
            bytesPerRow: smallW * 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ), let smallPtr = smallCtx.data?.assumingMemoryBound(to: UInt8.self) else {
            return nil
        }
        smallCtx.setFillColor(red: 1, green: 1, blue: 1, alpha: 1)
        smallCtx.fill(CGRect(x: 0, y: 0, width: smallW, height: smallH))
        smallCtx.interpolationQuality = .high
        smallCtx.draw(image, in: CGRect(x: 0, y: 0, width: smallW, height: smallH))

        let smallCount = smallW * smallH
        var channelR = [UInt8](repeating: 0, count: smallCount)
        var channelG = [UInt8](repeating: 0, count: smallCount)
        var channelB = [UInt8](repeating: 0, count: smallCount)
        for i in 0..<smallCount {
            let offset = i * 4
            channelR[i] = smallPtr[offset]
            channelG[i] = smallPtr[offset + 1]
            channelB[i] = smallPtr[offset + 2]
        }

        let k = max(11, (min(smallW, smallH) / 18) | 1)
        let radius = k / 2
        let closedR = morphologicalClose(channelR, width: smallW, height: smallH, radius: radius)
        let closedG = morphologicalClose(channelG, width: smallW, height: smallH, radius: radius)
        let closedB = morphologicalClose(channelB, width: smallW, height: smallH, radius: radius)

        for i in 0..<smallCount {
            let offset = i * 4
            smallPtr[offset] = closedR[i]
            smallPtr[offset + 1] = closedG[i]
            smallPtr[offset + 2] = closedB[i]
            smallPtr[offset + 3] = 255
        }

        guard let closedSmall = smallCtx.makeImage() else { return nil }
        if smallW == width && smallH == height {
            return extractTopDownRGB(from: closedSmall)
        }

        guard let fullCtx = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ), let fullPtr = fullCtx.data?.assumingMemoryBound(to: UInt8.self) else {
            return nil
        }
        fullCtx.interpolationQuality = .high
        fullCtx.draw(closedSmall, in: CGRect(x: 0, y: 0, width: width, height: height))

        var bg = [UInt8](repeating: 0, count: width * height * 3)
        for i in 0..<(width * height) {
            let src = i * 4
            let dst = i * 3
            bg[dst] = fullPtr[src]
            bg[dst + 1] = fullPtr[src + 1]
            bg[dst + 2] = fullPtr[src + 2]
        }
        return bg
    }

    private static func morphologicalClose(
        _ input: [UInt8],
        width: Int,
        height: Int,
        radius: Int
    ) -> [UInt8] {
        // Dilation (max) followed by erosion (min), separable 1D monotonic deque.
        let dilated = slidingExtrema2D(input, width: width, height: height, radius: radius, isMax: true)
        return slidingExtrema2D(dilated, width: width, height: height, radius: radius, isMax: false)
    }

    private static func slidingExtrema2D(
        _ input: [UInt8],
        width: Int,
        height: Int,
        radius: Int,
        isMax: Bool
    ) -> [UInt8] {
        var horiz = [UInt8](repeating: 0, count: width * height)
        var out = [UInt8](repeating: 0, count: width * height)
        var deque = [Int](repeating: 0, count: max(width, height))

        // Horizontal pass
        for y in 0..<height {
            let rowBase = y * width
            var head = 0
            var tail = 0
            var added = 0
            for x in 0..<width {
                let windowEnd = min(width - 1, x + radius)
                while added <= windowEnd {
                    let v = input[rowBase + added]
                    while tail > head {
                        let backVal = input[rowBase + deque[tail - 1]]
                        if isMax ? (backVal <= v) : (backVal >= v) {
                            tail -= 1
                        } else {
                            break
                        }
                    }
                    deque[tail] = added
                    tail += 1
                    added += 1
                }
                let windowStart = x - radius
                while head < tail && deque[head] < windowStart {
                    head += 1
                }
                horiz[rowBase + x] = input[rowBase + deque[head]]
            }
        }

        // Vertical pass
        for x in 0..<width {
            var head = 0
            var tail = 0
            var added = 0
            for y in 0..<height {
                let windowEnd = min(height - 1, y + radius)
                while added <= windowEnd {
                    let v = horiz[added * width + x]
                    while tail > head {
                        let backVal = horiz[deque[tail - 1] * width + x]
                        if isMax ? (backVal <= v) : (backVal >= v) {
                            tail -= 1
                        } else {
                            break
                        }
                    }
                    deque[tail] = added
                    tail += 1
                    added += 1
                }
                let windowStart = y - radius
                while head < tail && deque[head] < windowStart {
                    head += 1
                }
                out[y * width + x] = horiz[deque[head] * width + x]
            }
        }

        return out
    }
}
