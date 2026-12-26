//
//  SealArtStyle.swift
//  EasySeal
//

import CoreGraphics
import CoreText
import Foundation
import SwiftUI
import UIKit

enum SealCarvingStyle: String, Codable, CaseIterable {
    case yang // 朱文（阳文：红框红字透明底）
    case yin  // 白文（阴文：实心红底镂空字）

    var title: String {
        switch self {
        case .yang: return "Yang (Red text)".localized()
        case .yin: return "Yin (White text)".localized()
        }
    }
}

enum SealArtMotif: String, Codable, CaseIterable {
    case none
    case bamboo  // 竹叶
    case plum    // 梅花
    case cloud   // 祥云
    case wave    // 海浪

    var title: String {
        switch self {
        case .none: return "Art motif none".localized()
        case .bamboo: return "Art motif bamboo".localized()
        case .plum: return "Art motif plum".localized()
        case .cloud: return "Art motif cloud".localized()
        case .wave: return "Art motif wave".localized()
        }
    }
}

enum SealFrameStyle: String, Codable, CaseIterable {
    case single      // 标准
    case outerBorder // 细外框
    case grid        // 界格

    var title: String {
        switch self {
        case .single: return "Standard frame".localized()
        case .outerBorder: return "Outer border".localized()
        case .grid: return "Classical grid".localized()
        }
    }
}

// MARK: - Deterministic Distressed Ink Texture Mask

enum SealInkTexture {
    private static let cache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 48
        c.totalCostLimit = 16 * 1024 * 1024
        return c
    }()

    private struct SplitMix64 {
        var state: UInt64
        mutating func next() -> UInt64 {
            state &+= 0x9E3779B97F4A7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
            z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
            return z ^ (z >> 31)
        }
        mutating func nextUnit() -> CGFloat {
            CGFloat(next() & 0xFFFFFF) / CGFloat(0x1000000)
        }
    }

    static func seed(for text: String) -> UInt64 {
        var hash: UInt64 = 14695981039346656037
        for byte in text.utf8 {
            hash ^= UInt64(byte)
            hash &*= 1099511628211
        }
        return hash == 0 ? 0x5EA1CAFE : hash
    }

    /// Generates an alpha mask image with 3 independent aging channels:
    /// - `wear` (0...1): dry-ink fiber pinholes & hand-carved perimeter wear chips
    /// - `scratch` (0...1): crisp diagonal & linear surface scratches across ink
    /// - `smudge` (0...1): soft patchy ink-pad blotches & mottled fading clouds
    static func maskImage(
        size: CGSize,
        seed: UInt64,
        edgeWear: Bool = true,
        wear: CGFloat = 0.6,
        scratch: CGFloat = 0.35,
        smudge: CGFloat = 0.4
    ) -> UIImage {
        let cw = max(0.0, min(1.0, wear))
        let cs = max(0.0, min(1.0, scratch))
        let cm = max(0.0, min(1.0, smudge))
        let wBucket = Int(round(cw * 20))
        let sBucket = Int(round(cs * 20))
        let mBucket = Int(round(cm * 20))
        let w = max(64, Int(ceil(size.width * 2)))
        let h = max(64, Int(ceil(size.height * 2)))
        let key = "\(w)x\(h)-\(seed & 0xFFFF)-\(edgeWear ? 1 : 0)-\(wBucket)-\(sBucket)-\(mBucket)" as NSString
        if let cached = cache.object(forKey: key) {
            return cached
        }

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = false
        let bounds = CGRect(x: 0, y: 0, width: w, height: h)

        let image = UIGraphicsImageRenderer(size: bounds.size, format: format).image { ctx in
            let cg = ctx.cgContext
            cg.setFillColor(UIColor.white.cgColor)
            cg.fill(bounds)

            var rng = SplitMix64(state: seed ^ 0xA5A55A5A12345678)
            let area = CGFloat(w * h)
            let minSide = CGFloat(min(w, h))
            cg.setBlendMode(.destinationOut)

            // 1. Smudge / Ink-pad blotches (污渍: soft large & medium irregular clouds)
            if cm > 0.01 {
                let smudgeFactor = cm / 0.6
                let cloudCount = Int(min(18, max(3, round(8 * smudgeFactor))))
                for _ in 0..<cloudCount {
                    let cx = (0.08 + rng.nextUnit() * 0.84) * CGFloat(w)
                    let cy = (0.08 + rng.nextUnit() * 0.84) * CGFloat(h)
                    let rx = (0.06 + rng.nextUnit() * 0.14) * minSide
                    let ry = rx * (0.55 + rng.nextUnit() * 0.85)
                    let alpha = min(0.72, (0.14 + rng.nextUnit() * 0.28) * smudgeFactor)
                    cg.setFillColor(UIColor(white: 1, alpha: alpha).cgColor)
                    cg.fillEllipse(in: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
                }
                let mottles = Int(min(280, max(30, (area / 1400) * smudgeFactor)))
                for _ in 0..<mottles {
                    let cx = rng.nextUnit() * CGFloat(w)
                    let cy = rng.nextUnit() * CGFloat(h)
                    let rx = (0.01 + rng.nextUnit() * 0.028) * minSide
                    let ry = rx * (0.55 + rng.nextUnit() * 0.9)
                    let alpha = min(0.55, (0.08 + rng.nextUnit() * 0.18) * smudgeFactor)
                    cg.setFillColor(UIColor(white: 1, alpha: alpha).cgColor)
                    cg.fillEllipse(in: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
                }
            }

            // 2. Wear / Erosion (磨损/破损: dry-ink pinholes + pitted spots + perimeter stone chips)
            if cw > 0.01 {
                let wearFactor = cw / 0.6
                let specks = Int(min(1400, max(120, (area / 260) * wearFactor)))
                for _ in 0..<specks {
                    let cx = rng.nextUnit() * CGFloat(w)
                    let cy = rng.nextUnit() * CGFloat(h)
                    let r = (0.0024 + rng.nextUnit() * 0.0062) * minSide * (0.75 + 0.35 * cw)
                    let alpha = min(0.98, (0.48 + rng.nextUnit() * 0.52) * min(1.25, 0.65 + 0.35 * wearFactor))
                    cg.setFillColor(UIColor(white: 1, alpha: alpha).cgColor)
                    let aspect = 0.55 + rng.nextUnit() * 0.95
                    cg.fillEllipse(in: CGRect(x: cx - r, y: cy - r * aspect, width: r * 2, height: r * 2 * aspect))
                }
                if edgeWear {
                    let edgeChips = max(12, Int(round(36 * wearFactor)))
                    for i in 0..<edgeChips {
                        let side = i % 4
                        let t = 0.04 + rng.nextUnit() * 0.92
                        let px: CGFloat
                        let py: CGFloat
                        switch side {
                        case 0: px = t * CGFloat(w); py = rng.nextUnit() * minSide * 0.032
                        case 1: px = t * CGFloat(w); py = CGFloat(h) - rng.nextUnit() * minSide * 0.032
                        case 2: px = rng.nextUnit() * minSide * 0.032; py = t * CGFloat(h)
                        default: px = CGFloat(w) - rng.nextUnit() * minSide * 0.032; py = t * CGFloat(h)
                        }
                        let chipW = (0.01 + rng.nextUnit() * 0.024) * minSide * (0.7 + 0.45 * cw)
                        let chipH = (0.008 + rng.nextUnit() * 0.018) * minSide * (0.7 + 0.45 * cw)
                        cg.setFillColor(UIColor(white: 1, alpha: 0.78 + rng.nextUnit() * 0.22).cgColor)
                        cg.fillEllipse(in: CGRect(x: px - chipW / 2, y: py - chipH / 2, width: chipW, height: chipH))
                    }
                }
            }

            // 3. Scratches (划痕: crisp directional & cross-cut scratch lines across stamp ink)
            if cs > 0.01 {
                let scratchCount = Int(min(64, max(4, round(38 * cs))))
                cg.setLineCap(.round)
                for i in 0..<scratchCount {
                    let x1 = rng.nextUnit() * CGFloat(w)
                    let y1 = rng.nextUnit() * CGFloat(h)
                    // Mix long crisp scratches with shorter diagonal gouges
                    let isLong = (i % 3 == 0)
                    let angle = (rng.nextUnit() - 0.5) * .pi * 0.75 + (i % 2 == 0 ? 0.35 : -0.35)
                    let len = isLong
                        ? (0.14 + rng.nextUnit() * 0.34) * minSide * (0.6 + 0.5 * cs)
                        : (0.025 + rng.nextUnit() * 0.08) * minSide
                    let lw = max(1.0, minSide * (isLong ? (0.0024 + rng.nextUnit() * 0.0045) : (0.002 + rng.nextUnit() * 0.0032)))
                    cg.setLineWidth(lw)
                    cg.setStrokeColor(UIColor(white: 1, alpha: min(0.98, 0.65 + rng.nextUnit() * 0.35)).cgColor)
                    cg.beginPath()
                    cg.move(to: CGPoint(x: x1, y: y1))
                    cg.addLine(to: CGPoint(x: x1 + cos(angle) * len, y: y1 + sin(angle) * len))
                    cg.strokePath()
                }
            }
        }

        let cost = image.cgImage.map { $0.bytesPerRow * $0.height } ?? (w * h * 4)
        cache.setObject(image, forKey: key, cost: cost)
        return image
    }
}

struct DistressedInkModifier: ViewModifier {
    let enabled: Bool
    let seed: UInt64
    var wear: CGFloat = 0.6
    var scratch: CGFloat = 0.35
    var smudge: CGFloat = 0.4

    func body(content: Content) -> some View {
        if enabled {
            content
                .compositingGroup()
                .mask(
                    GeometryReader { proxy in
                        Image(uiImage: SealInkTexture.maskImage(
                            size: proxy.size,
                            seed: seed,
                            edgeWear: true,
                            wear: wear,
                            scratch: scratch,
                            smudge: smudge
                        ))
                            .resizable()
                            .interpolation(.medium)
                            .frame(width: proxy.size.width, height: proxy.size.height)
                    }
                )
        } else {
            content
        }
    }
}

// MARK: - Carved Seal CoreGraphics Renderer (True Transparent Yin Knockout + Classical Grids)

struct CarvedSealArtworkView: View {
    enum GeometryKind {
        case square
        case rect(aspectRatio: CGFloat)
        case round
        case ellipse
    }

    let kind: GeometryKind
    let size: CGSize
    let color: UIColor
    let lineWidth: CGFloat
    let carvingStyle: SealCarvingStyle
    let frameStyle: SealFrameStyle
    let distressed: Bool
    var distressedWear: CGFloat = 0.6
    var distressedScratch: CGFloat = 0.35
    var distressedSmudge: CGFloat = 0.4
    var organicFrame: Bool = false
    var artMotif: SealArtMotif = .none
    let title: TextConfig
    let layout: SealTextLayout
    let code: TextConfig?

    var body: some View {
        Image(uiImage: renderedImage)
            .resizable()
            .interpolation(.high)
            .frame(width: size.width, height: size.height)
    }

    private static let renderedArtworkCache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 96
        cache.totalCostLimit = 48 * 1024 * 1024
        return cache
    }()

    private var artworkCacheKey: NSString {
        let kindKey: String
        switch kind {
        case .square: kindKey = "sq"
        case .rect(let aspect): kindKey = String(format: "rc-%.3f", aspect)
        case .round: kindKey = "rd"
        case .ellipse: kindKey = "el"
        }
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        let colorKey = String(format: "%.2f-%.2f-%.2f-%.2f", r, g, b, a)
        let codeKey = code.map { "\($0.content)|\($0.font.rawValue)|\($0.fontSize)|\($0.wordSpace)|\($0.offset)|\($0.isBold ?? false)|\($0.color?.rawValue ?? "")" } ?? ""
        return "\(kindKey)|\(Int(size.width))x\(Int(size.height))|\(colorKey)|\(lineWidth)|\(carvingStyle.rawValue)|\(frameStyle.rawValue)|\(organicFrame)|\(artMotif.rawValue)|\(distressed)|\(Int(distressedWear*20))-\(Int(distressedScratch*20))-\(Int(distressedSmudge*20))|\(layout.rawValue)|\(title.content)|\(title.font.rawValue)|\(title.fontSize)|\(title.offset)|\(title.wordSpace)|\(title.lineSpace ?? 0)|\(title.isBold ?? false)|\(title.color?.rawValue ?? "")|\(codeKey)" as NSString
    }

    private var renderedImage: UIImage {
        let key = artworkCacheKey
        if let cached = Self.renderedArtworkCache.object(forKey: key) {
            return cached
        }

        let format = UIGraphicsImageRendererFormat()
        format.scale = UIWindow.activeDisplayScale
        format.opaque = false

        let bounds = CGRect(origin: .zero, size: size)
        let image = UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            let cg = ctx.cgContext
            cg.setAllowsAntialiasing(true)
            cg.setShouldAntialias(true)

            switch kind {
            case .square:
                drawBoxSeal(in: bounds, cg: cg, isSquare: true)
            case .rect(let aspect):
                let contentRect = SealShape.rect.contentRectInRect(bounds, widthAspectHeight: aspect)
                drawBoxSeal(in: contentRect, cg: cg, isSquare: false)
            case .round:
                drawOvalSeal(in: bounds, cg: cg)
            case .ellipse:
                drawOvalSeal(in: bounds, cg: cg)
            }

            if distressed {
                let seed = SealInkTexture.seed(for: title.content + (code?.content ?? ""))
                let mask = SealInkTexture.maskImage(
                    size: size,
                    seed: seed,
                    edgeWear: true,
                    wear: distressedWear,
                    scratch: distressedScratch,
                    smudge: distressedSmudge
                )
                if let maskCG = mask.cgImage {
                    cg.saveGState()
                    cg.setBlendMode(.destinationIn)
                    cg.translateBy(x: 0, y: size.height)
                    cg.scaleBy(x: 1, y: -1)
                    cg.draw(maskCG, in: bounds)
                    cg.restoreGState()
                }
            }
        }
        let cost = image.cgImage.map { $0.bytesPerRow * $0.height }
            ?? Int(size.width * format.scale * size.height * format.scale * 4)
        Self.renderedArtworkCache.setObject(image, forKey: key, cost: cost)
        return image
    }

    // MARK: - Square & Rectangular Carved Seal

    private func drawBoxSeal(in outerFrame: CGRect, cg: CGContext, isSquare: Bool) {
        let minSide = min(outerFrame.width, outerFrame.height)
        let cornerRadius = (carvingStyle == .yin || frameStyle != .single || distressed) ? minSide * 0.036 : 0
        let baseStroke = max(2.0, lineWidth)

        var textBox: CGRect
        var gridOuterRect: CGRect

        switch carvingStyle {
        case .yin:
            if organicFrame {
                let bodyRect = outerFrame.insetBy(dx: 4, dy: 4)
                cg.setFillColor(color.cgColor)
                cg.addPath(organicStonePath(in: bodyRect, isSquare: isSquare))
                cg.fillPath()
                let pad = max(14, minSide * 0.14)
                textBox = bodyRect.insetBy(dx: pad, dy: pad)
                gridOuterRect = bodyRect
            } else if frameStyle == .single {
                let bodyRect = outerFrame.insetBy(dx: 2, dy: 2)
                cg.setFillColor(color.cgColor)
                cg.addPath(UIBezierPath(roundedRect: bodyRect, cornerRadius: cornerRadius).cgPath)
                cg.fillPath()
                let pad = max(8, baseStroke * 0.9 + 4)
                textBox = bodyRect.insetBy(dx: pad, dy: pad)
                gridOuterRect = bodyRect
            } else {
                // Classic Han seal: delicate outer red frame + thin gap + solid red inner stone
                let thinOuter = max(2.4, min(baseStroke * 0.62, minSide * 0.026))
                let outerPathRect = outerFrame.insetBy(dx: thinOuter / 2 + 2, dy: thinOuter / 2 + 2)
                cg.setStrokeColor(color.cgColor)
                cg.setLineWidth(thinOuter)
                cg.addPath(UIBezierPath(roundedRect: outerPathRect, cornerRadius: cornerRadius * 1.15).cgPath)
                cg.strokePath()

                // Subtle organic breaks in the thin outer frame when distressed (like Han carved borders)
                if distressed {
                    drawOuterBorderBreaks(in: outerPathRect, strokeWidth: thinOuter, cg: cg)
                }

                let gap = max(2.6, thinOuter * 1.05)
                let bodyRect = outerPathRect.insetBy(dx: thinOuter / 2 + gap, dy: thinOuter / 2 + gap)
                cg.setFillColor(color.cgColor)
                cg.addPath(UIBezierPath(roundedRect: bodyRect, cornerRadius: max(1.5, cornerRadius * 0.6)).cgPath)
                cg.fillPath()

                let innerPad = max(5.5, minSide * 0.032)
                textBox = bodyRect.insetBy(dx: innerPad, dy: innerPad)
                gridOuterRect = bodyRect
            }

        case .yang:
            if organicFrame {
                let outerRect = outerFrame.insetBy(dx: baseStroke / 2 + 2, dy: baseStroke / 2 + 2)
                cg.setStrokeColor(color.cgColor)
                cg.setLineWidth(baseStroke)
                cg.addPath(organicStonePath(in: outerRect, isSquare: isSquare))
                cg.strokePath()
                let pad = max(14, baseStroke + minSide * 0.08)
                textBox = outerRect.insetBy(dx: pad, dy: pad)
                gridOuterRect = outerRect
            } else {
                let outerRect = outerFrame.insetBy(dx: baseStroke / 2 + 1, dy: baseStroke / 2 + 1)
                cg.setStrokeColor(color.cgColor)
                cg.setLineWidth(baseStroke)
                cg.addPath(UIBezierPath(roundedRect: outerRect, cornerRadius: cornerRadius).cgPath)
                cg.strokePath()

                if frameStyle == .outerBorder || frameStyle == .grid {
                    let innerStroke = max(1.6, baseStroke * 0.42)
                    let innerInset = baseStroke / 2 + max(3.0, innerStroke * 1.4)
                    let innerRect = outerRect.insetBy(dx: innerInset, dy: innerInset)
                    cg.setLineWidth(innerStroke)
                    cg.addPath(UIBezierPath(roundedRect: innerRect, cornerRadius: max(1, cornerRadius * 0.5)).cgPath)
                    cg.strokePath()
                    let pad = innerStroke + 4
                    textBox = innerRect.insetBy(dx: pad, dy: pad)
                    gridOuterRect = innerRect
                } else {
                    let pad = baseStroke / 2 + 5
                    textBox = outerRect.insetBy(dx: pad, dy: pad)
                    gridOuterRect = outerRect
                }
            }
        }

        // Reserve bottom space if codeString exists
        let codeHeight: CGFloat = (code != nil) ? 22 : 0
        if codeHeight > 0 {
            let codeReserve = codeHeight + max(2, baseStroke * 0.4)
            textBox = CGRect(
                x: textBox.minX,
                y: textBox.minY,
                width: textBox.width,
                height: max(20, textBox.height - codeReserve)
            )
            gridOuterRect = CGRect(
                x: gridOuterRect.minX,
                y: gridOuterRect.minY,
                width: gridOuterRect.width,
                height: max(20, gridOuterRect.height - codeReserve)
            )
        }

        // Apply user's vertical offset safely
        let clampedOffset = max(-textBox.height * 0.25, min(textBox.height * 0.25, title.offset))
        let adjustedTextBox = textBox.offsetBy(dx: 0, dy: clampedOffset)

        // Compute cell layout & grid lines
        let plan = computeLayoutPlan(
            for: title.content,
            layout: layout,
            in: adjustedTextBox,
            gridBounds: gridOuterRect,
            isSquare: isSquare
        )

        // Draw classical grid dividers if requested
        if frameStyle == .grid && !plan.dividers.isEmpty {
            cg.saveGState()
            let gridLineWidth = max(2.0, minSide * 0.013)
            if carvingStyle == .yin {
                cg.setBlendMode(.clear)
                cg.setStrokeColor(UIColor.black.cgColor)
            } else {
                cg.setStrokeColor(color.cgColor)
            }
            cg.setLineWidth(gridLineWidth)
            for (p1, p2) in plan.dividers {
                cg.beginPath()
                cg.move(to: p1)
                cg.addLine(to: p2)
                cg.strokePath()
            }
            cg.restoreGState()
        }

        // Draw characters (knocked-out transparent for Yin, colored ink for Yang)
        if title.containsArabic {
            drawArabicMultiline(title, in: adjustedTextBox, cg: cg)
        } else {
            drawPlannedGlyphs(plan.cells, cg: cg, textConfig: title)
        }

        // Draw delicate Guofeng art motifs (bamboo / plum / cloud / wave)
        if artMotif != .none {
            drawArtMotif(artMotif, in: gridOuterRect, cg: cg)
        }

        // Draw optional code string at bottom
        if let code {
            let codeRect = CGRect(
                x: textBox.minX,
                y: outerFrame.maxY - codeHeight - max(4, baseStroke * 0.6),
                width: textBox.width,
                height: codeHeight
            )
            drawSingleLine(code, in: codeRect, cg: cg)
        }
    }

    // MARK: - Round & Ellipse Carved Seal

    private func drawOvalSeal(in outerFrame: CGRect, cg: CGContext) {
        let minSide = min(outerFrame.width, outerFrame.height)
        let baseStroke = max(2.0, lineWidth)

        var textBox: CGRect
        switch carvingStyle {
        case .yin:
            if organicFrame {
                let bodyRect = outerFrame.insetBy(dx: 4, dy: 4)
                cg.setFillColor(color.cgColor)
                cg.addPath(organicStonePath(in: bodyRect, isSquare: abs(outerFrame.width - outerFrame.height) < 1))
                cg.fillPath()
                textBox = bodyRect.insetBy(dx: bodyRect.width * 0.16, dy: bodyRect.height * 0.14)
            } else if frameStyle == .single {
                let bodyRect = outerFrame.insetBy(dx: 2, dy: 2)
                cg.setFillColor(color.cgColor)
                cg.fillEllipse(in: bodyRect)
                textBox = bodyRect.insetBy(dx: bodyRect.width * 0.16, dy: bodyRect.height * 0.14)
            } else {
                let thinOuter = max(2.4, min(baseStroke * 0.55, minSide * 0.025))
                let outerRect = outerFrame.insetBy(dx: thinOuter / 2 + 2, dy: thinOuter / 2 + 2)
                cg.setStrokeColor(color.cgColor)
                cg.setLineWidth(thinOuter)
                cg.strokeEllipse(in: outerRect)

                let gap = max(2.8, thinOuter * 1.1)
                let bodyRect = outerRect.insetBy(dx: thinOuter / 2 + gap, dy: thinOuter / 2 + gap)
                cg.setFillColor(color.cgColor)
                cg.fillEllipse(in: bodyRect)
                textBox = bodyRect.insetBy(dx: bodyRect.width * 0.16, dy: bodyRect.height * 0.14)
            }
        case .yang:
            let outerRect = outerFrame.insetBy(dx: baseStroke / 2 + 1, dy: baseStroke / 2 + 1)
            cg.setStrokeColor(color.cgColor)
            cg.setLineWidth(baseStroke)
            cg.strokeEllipse(in: outerRect)
            textBox = outerRect.insetBy(dx: outerRect.width * 0.16, dy: outerRect.height * 0.14)
        }

        let clampedOffset = max(-textBox.height * 0.2, min(textBox.height * 0.2, title.offset))
        let adjustedBox = textBox.offsetBy(dx: 0, dy: clampedOffset)
        let plan = computeLayoutPlan(
            for: title.content,
            layout: layout,
            in: adjustedBox,
            gridBounds: adjustedBox,
            isSquare: abs(outerFrame.width - outerFrame.height) < 1
        )
        drawPlannedGlyphs(plan.cells, cg: cg, textConfig: title)
    }

    private func organicStonePath(in rect: CGRect, isSquare: Bool) -> CGPath {
        let path = CGMutablePath()
        let cx = rect.midX
        let cy = rect.midY
        let rx = rect.width / 2
        let ry = rect.height / 2
        let steps = 96
        let p: CGFloat = isSquare ? 4.2 : 3.4
        for i in 0..<steps {
            let theta = CGFloat(i) / CGFloat(steps) * .pi * 2
            let ct = cos(theta)
            let st = sin(theta)
            let base = pow(pow(abs(ct), p) + pow(abs(st), p), -1.0 / p)
            // Subtle hand-carved organic edge wobble (resembles natural stone leisure seal)
            let wobble = 1.0
                + 0.022 * sin(theta * 3 + 0.5)
                + 0.016 * cos(theta * 5 - 0.8)
                + 0.011 * sin(theta * 9 + 1.4)
                + 0.007 * cos(theta * 13)
            let x = cx + rx * base * ct * wobble * 0.96
            let y = cy + ry * base * st * wobble * 0.96
            if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
            else { path.addLine(to: CGPoint(x: x, y: y)) }
        }
        path.closeSubpath()
        return path
    }

    private func drawArtMotif(_ motif: SealArtMotif, in rect: CGRect, cg: CGContext) {
        cg.saveGState()
        if carvingStyle == .yin {
            cg.setBlendMode(.clear)
            cg.setStrokeColor(UIColor.black.cgColor)
            cg.setFillColor(UIColor.black.cgColor)
        } else {
            cg.setStrokeColor(color.cgColor)
            cg.setFillColor(color.cgColor)
        }
        let minSide = min(rect.width, rect.height)
        cg.setLineCap(.round)
        cg.setLineJoin(.round)

        switch motif {
        case .none:
            break
        case .bamboo:
            // Delicate bamboo stem & tapered leaves along top-left corner (like Screenshot #13 "竹")
            let ox = rect.minX + rect.width * 0.12
            let oy = rect.minY + rect.height * 0.14
            cg.setLineWidth(max(1.6, minSide * 0.014))
            cg.beginPath()
            cg.move(to: CGPoint(x: ox, y: oy + rect.height * 0.18))
            cg.addQuadCurve(
                to: CGPoint(x: ox + rect.width * 0.28, y: oy - rect.height * 0.02),
                control: CGPoint(x: ox + rect.width * 0.10, y: oy + rect.height * 0.04)
            )
            cg.strokePath()
            let leaves: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                (0.14, 0.10, -0.35, 0.16),
                (0.20, 0.07, 0.30, 0.18),
                (0.26, 0.05, 0.85, 0.15),
                (0.09, 0.17, 1.10, 0.13),
            ]
            for (rx, ry, ang, lenRatio) in leaves {
                let lx = rect.minX + rect.width * rx
                let ly = rect.minY + rect.height * ry
                let len = minSide * lenRatio
                cg.saveGState()
                cg.translateBy(x: lx, y: ly)
                cg.rotate(by: ang)
                cg.beginPath()
                cg.move(to: .zero)
                cg.addQuadCurve(to: CGPoint(x: len, y: 0), control: CGPoint(x: len * 0.45, y: -len * 0.24))
                cg.addQuadCurve(to: .zero, control: CGPoint(x: len * 0.45, y: len * 0.18))
                cg.fillPath()
                cg.restoreGState()
            }
        case .plum:
            // Plum blossom branch & 5-petal flowers along right-bottom corner (like Screenshot #13 "梅")
            let bx = rect.maxX - rect.width * 0.14
            let by = rect.maxY - rect.height * 0.16
            cg.setLineWidth(max(1.5, minSide * 0.013))
            cg.beginPath()
            cg.move(to: CGPoint(x: bx + rect.width * 0.06, y: by + rect.height * 0.08))
            cg.addQuadCurve(
                to: CGPoint(x: bx - rect.width * 0.16, y: by - rect.height * 0.20),
                control: CGPoint(x: bx - rect.width * 0.02, y: by - rect.height * 0.04)
            )
            cg.strokePath()
            for (dx, dy, r) in [(0.0, 0.0, minSide * 0.048), (-rect.width * 0.11, -rect.height * 0.14, minSide * 0.036)] {
                let fx = bx + dx
                let fy = by + dy
                for p in 0..<5 {
                    let a = CGFloat(p) * (.pi * 2 / 5) - .pi / 2
                    let px = fx + cos(a) * r * 0.72
                    let py = fy + sin(a) * r * 0.72
                    cg.fillEllipse(in: CGRect(x: px - r * 0.45, y: py - r * 0.45, width: r * 0.9, height: r * 0.9))
                }
            }
        case .cloud:
            // Auspicious cloud scroll along bottom edge (like Screenshot #13 "花好月圆")
            let y = rect.maxY - rect.height * 0.10
            let w = rect.width * 0.46
            let x0 = rect.midX - w / 2
            cg.setLineWidth(max(1.8, minSide * 0.016))
            cg.beginPath()
            cg.move(to: CGPoint(x: x0, y: y))
            cg.addCurve(
                to: CGPoint(x: rect.midX, y: y - minSide * 0.035),
                control1: CGPoint(x: x0 + w * 0.15, y: y - minSide * 0.07),
                control2: CGPoint(x: rect.midX - w * 0.12, y: y + minSide * 0.03)
            )
            cg.addCurve(
                to: CGPoint(x: x0 + w, y: y),
                control1: CGPoint(x: rect.midX + w * 0.12, y: y - minSide * 0.08),
                control2: CGPoint(x: x0 + w * 0.85, y: y + minSide * 0.03)
            )
            cg.strokePath()
        case .wave:
            // Stylized Chinese water waves at bottom edge (like Screenshot #13 "浪")
            let y = rect.maxY - rect.height * 0.11
            let count = 4
            let step = (rect.width * 0.68) / CGFloat(count)
            let startX = rect.midX - step * CGFloat(count) / 2
            cg.setLineWidth(max(1.8, minSide * 0.016))
            for i in 0..<count {
                let cx = startX + (CGFloat(i) + 0.5) * step
                cg.beginPath()
                cg.addArc(center: CGPoint(x: cx, y: y + step * 0.2), radius: step * 0.48, startAngle: .pi * 1.05, endAngle: .pi * 1.95, clockwise: false)
                cg.strokePath()
            }
        }
        cg.restoreGState()
    }

    private func drawOuterBorderBreaks(in rect: CGRect, strokeWidth: CGFloat, cg: CGContext) {
        cg.saveGState()
        cg.setBlendMode(.clear)
        cg.setFillColor(UIColor.black.cgColor)
        let breakW = max(3.0, strokeWidth * 1.8)
        let breakH = strokeWidth * 2.2
        // Natural top-center-right and bottom-right hairline breaks
        let breaks = [
            CGRect(x: rect.minX + rect.width * 0.54, y: rect.minY - breakH / 2, width: breakW, height: breakH),
            CGRect(x: rect.minX + rect.width * 0.72, y: rect.maxY - breakH / 2, width: breakW * 0.85, height: breakH),
            CGRect(x: rect.maxX - breakH / 2, y: rect.minY + rect.height * 0.36, width: breakH, height: breakW * 0.75),
        ]
        for b in breaks {
            cg.fill(b)
        }
        cg.restoreGState()
    }

    // MARK: - Classical CJK Cell Layout Engine

    private struct GlyphCell {
        let character: Character
        let rect: CGRect
        let stretchY: CGFloat
    }

    private struct LayoutPlan {
        let cells: [GlyphCell]
        let dividers: [(CGPoint, CGPoint)]
    }

    private func computeLayoutPlan(
        for content: String,
        layout: SealTextLayout,
        in box: CGRect,
        gridBounds: CGRect,
        isSquare: Bool
    ) -> LayoutPlan {
        let chars = Array(content)
        guard !chars.isEmpty else { return LayoutPlan(cells: [], dividers: []) }

        let gapX = max(0, title.wordSpace * 0.45)
        let gapY = max(0, (title.lineSpace ?? title.wordSpace) * 0.45)

        // Horizontal single-line (e.g., Latin, Arabic, or wide rect plate)
        if layout == .horizontal || title.prefersHorizontalFlow {
            let count = CGFloat(chars.count)
            let effectiveGapX = chars.count > 1 ? min(gapX, max(0, (box.width - count) / CGFloat(chars.count - 1))) : 0
            let cellW = max(1, (box.width - effectiveGapX * CGFloat(max(0, chars.count - 1))) / count)
            let cells = chars.enumerated().map { idx, ch in
                GlyphCell(
                    character: ch,
                    rect: CGRect(x: box.minX + CGFloat(idx) * (cellW + effectiveGapX), y: box.minY, width: cellW, height: max(1, box.height)),
                    stretchY: 1.0
                )
            }
            return LayoutPlan(cells: cells, dividers: [])
        }

        // Single vertical column (e.g., 竖版引首章 / 闲章 / 日韩竖排人名)
        if layout == .vertical {
            let count = CGFloat(chars.count)
            let effectiveGapY = chars.count > 1 ? min(gapY, max(0, (box.height - count) / CGFloat(chars.count - 1))) : 0
            let cellH = max(1, (box.height - effectiveGapY * CGFloat(max(0, chars.count - 1))) / count)
            let cells = chars.enumerated().map { idx, ch in
                GlyphCell(
                    character: ch,
                    rect: CGRect(x: box.minX, y: box.minY + CGFloat(idx) * (cellH + effectiveGapY), width: max(1, box.width), height: cellH),
                    stretchY: 1.0
                )
            }
            var dividers: [(CGPoint, CGPoint)] = []
            for row in 1..<chars.count {
                let y = box.minY + CGFloat(row) * cellH + (CGFloat(row) - 0.5) * effectiveGapY
                dividers.append((CGPoint(x: gridBounds.minX, y: y), CGPoint(x: gridBounds.maxX, y: y)))
            }
            return LayoutPlan(cells: cells, dividers: dividers)
        }

        // Row-major grid (Korean square seal convention)
        if layout == .rows {
            let cols = Int(ceil(sqrt(Double(chars.count))))
            let rows = Int(ceil(Double(chars.count) / Double(cols)))
            let effectiveGapX = cols > 1 ? min(gapX, max(0, (box.width - CGFloat(cols)) / CGFloat(cols - 1))) : 0
            let effectiveGapY = rows > 1 ? min(gapY, max(0, (box.height - CGFloat(rows)) / CGFloat(rows - 1))) : 0
            let cellW = max(1, (box.width - effectiveGapX * CGFloat(max(0, cols - 1))) / CGFloat(cols))
            let cellH = max(1, (box.height - effectiveGapY * CGFloat(max(0, rows - 1))) / CGFloat(rows))
            var cells: [GlyphCell] = []
            for (idx, ch) in chars.enumerated() {
                let r = idx / cols
                let c = idx % cols
                let rect = CGRect(
                    x: box.minX + CGFloat(c) * (cellW + effectiveGapX),
                    y: box.minY + CGFloat(r) * (cellH + effectiveGapY),
                    width: cellW,
                    height: cellH
                )
                cells.append(GlyphCell(character: ch, rect: rect, stretchY: 1.0))
            }
            var dividers: [(CGPoint, CGPoint)] = []
            for c in 1..<cols {
                let x = box.minX + CGFloat(c) * cellW + (CGFloat(c) - 0.5) * effectiveGapX
                dividers.append((CGPoint(x: x, y: gridBounds.minY), CGPoint(x: x, y: gridBounds.maxY)))
            }
            for r in 1..<rows {
                let y = box.minY + CGFloat(r) * cellH + (CGFloat(r) - 0.5) * effectiveGapY
                dividers.append((CGPoint(x: gridBounds.minX, y: y), CGPoint(x: gridBounds.maxX, y: y)))
            }
            return LayoutPlan(cells: cells, dividers: dividers)
        }

        // Traditional right-to-left vertical columns (.columns)
        // Distribute characters into columns from RIGHT to LEFT:
        //  - 1 char:  [1]
        //  - 2 chars: square -> [1, 1] (right-to-left); tall rect -> [2]
        //  - 3 chars: [2, 1] (right col 2 stacked, left col 1 tall stretched — classic Chinese/Japanese!)
        //  - 4 chars: [2, 2]
        //  - 5 chars: [2, 2, 1] (matches classic Han 5-character seal with tall left column!)
        //  - 6 chars: [2, 2, 2]
        //  - 7 chars: [3, 2, 2]
        //  - 8 chars: [3, 3, 2] (classic Japanese 8-char company seal 青葉株式會社之印!)
        //  - 9 chars: [3, 3, 3]
        let columnCounts: [Int]
        switch chars.count {
        case 1:
            columnCounts = [1]
        case 2:
            columnCounts = (isSquare || box.width >= box.height * 0.85) ? [1, 1] : [2]
        case 3:
            columnCounts = [2, 1]
        case 4:
            columnCounts = [2, 2]
        case 5:
            columnCounts = [2, 2, 1]
        case 6:
            columnCounts = [2, 2, 2]
        case 7:
            columnCounts = [3, 2, 2]
        case 8:
            columnCounts = [3, 3, 2]
        case 9:
            columnCounts = [3, 3, 3]
        default:
            let cols = Int(ceil(sqrt(Double(chars.count))))
            let baseRows = chars.count / cols
            let extra = chars.count % cols
            columnCounts = (0..<cols).map { $0 < extra ? baseRows + 1 : baseRows }
        }

        let numCols = columnCounts.count
        let maxRows = columnCounts.max() ?? 1
        let effectiveGapX = numCols > 1 ? min(gapX, max(0, (box.width - CGFloat(numCols)) / CGFloat(numCols - 1))) : 0
        let colW = max(1, (box.width - effectiveGapX * CGFloat(max(0, numCols - 1))) / CGFloat(numCols))

        var cells: [GlyphCell] = []
        var dividers: [(CGPoint, CGPoint)] = []

        // Vertical dividers between columns
        for visualCol in 1..<numCols {
            let x = box.minX + CGFloat(visualCol) * colW + (CGFloat(visualCol) - 0.5) * effectiveGapX
            dividers.append((CGPoint(x: x, y: gridBounds.minY), CGPoint(x: x, y: gridBounds.maxY)))
        }

        var cursor = 0
        // colIndex 0 is the RIGHTMOST column; visualCol = numCols - 1 - colIndex
        for colIndex in 0..<numCols {
            let visualCol = numCols - 1 - colIndex
            let countInCol = columnCounts[colIndex]
            let colX = box.minX + CGFloat(visualCol) * (colW + effectiveGapX)
            let effectiveGapY = countInCol > 1 ? min(gapY, max(0, (box.height - CGFloat(countInCol)) / CGFloat(countInCol - 1))) : 0
            let cellH = max(1, (box.height - effectiveGapY * CGFloat(max(0, countInCol - 1))) / CGFloat(countInCol))

            // Horizontal dividers strictly inside this column (respects stretched 1-char columns!)
            if countInCol > 1 {
                let colMinX = visualCol == 0 ? gridBounds.minX : (colX - effectiveGapX / 2)
                let colMaxX = visualCol == numCols - 1 ? gridBounds.maxX : (colX + colW + effectiveGapX / 2)
                for row in 1..<countInCol {
                    let y = box.minY + CGFloat(row) * cellH + (CGFloat(row) - 0.5) * effectiveGapY
                    dividers.append((CGPoint(x: colMinX, y: y), CGPoint(x: colMaxX, y: y)))
                }
            }

            // Elongate glyphs slightly when a column has fewer rows than neighbors (authentic Han seal look)
            let stretchY: CGFloat = (countInCol < maxRows && title.font == .sealScript) ? 1.48 :
                                    (countInCol < maxRows ? 1.25 : (numCols == 2 && countInCol == 1 ? 1.38 : 1.0))

            for row in 0..<countInCol where cursor < chars.count {
                let rect = CGRect(
                    x: colX,
                    y: box.minY + CGFloat(row) * (cellH + effectiveGapY),
                    width: colW,
                    height: cellH
                )
                cells.append(GlyphCell(character: chars[cursor], rect: rect, stretchY: stretchY))
                cursor += 1
            }
        }

        return LayoutPlan(cells: cells, dividers: dividers)
    }

    // MARK: - CoreText Glyph Drawing

    private func drawPlannedGlyphs(_ cells: [GlyphCell], cg: CGContext, textConfig: TextConfig) {
        let userScale = max(0.55, min(1.25, textConfig.fontSize / 72.0))

        for cell in cells {
            guard cell.rect.width > 1, cell.rect.height > 1 else { continue }
            let baseSize = min(cell.rect.width, cell.rect.height / cell.stretchY) * 0.92 * userScale
            let resolved = SealScriptSupport.resolve(cell.character, pickedFont: textConfig.font, size: max(10, baseSize))
            let ctFont = resolved.font as CTFont

            let attr: [NSAttributedString.Key: Any] = [
                .font: resolved.font,
                .foregroundColor: color,
            ]
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: resolved.display, attributes: attr))
            let glyphBounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
            guard glyphBounds.width > 0.1, glyphBounds.height > 0.1 else { continue }

            // Fit tightly within the cell with clean inner breathing room
            let targetW = cell.rect.width * 0.86
            let targetH = cell.rect.height * 0.88
            let fitScaleX = targetW / glyphBounds.width
            let fitScaleY = targetH / glyphBounds.height

            let scaleX: CGFloat
            let scaleY: CGFloat
            if cell.stretchY > 1.01 {
                let uniform = min(fitScaleX, fitScaleY)
                scaleX = min(fitScaleX, uniform * 1.05)
                scaleY = min(fitScaleY, uniform * cell.stretchY)
            } else if textConfig.font == .sealScript {
                // Seal script naturally fills rectangular/square cells harmoniously
                let uniform = min(fitScaleX, fitScaleY)
                scaleX = min(fitScaleX, uniform * 1.08)
                scaleY = min(fitScaleY, uniform * 1.14)
            } else {
                let uniform = min(fitScaleX, fitScaleY)
                scaleX = uniform
                scaleY = uniform
            }

            let finalScaleX = scaleX * min(1.0, userScale)
            let finalScaleY = scaleY * min(1.0, userScale)

            cg.saveGState()
            // Flip into CoreText's bottom-up coordinate system centered on the cell
            cg.translateBy(x: cell.rect.midX, y: cell.rect.midY)
            cg.scaleBy(x: finalScaleX, y: -finalScaleY)
            cg.translateBy(x: -glyphBounds.midX, y: -glyphBounds.midY)

            if carvingStyle == .yin {
                cg.setBlendMode(.clear)
                // Gently fatten Yin seal-script strokes so carved white strokes feel lush and authentic
                if textConfig.font == .sealScript && !resolved.usedFallback {
                    let expand = max(0.4, baseSize * 0.032)
                    cg.setLineWidth(expand)
                    cg.setLineJoin(.round)
                    cg.setStrokeColor(UIColor.black.cgColor)
                    cg.setFillColor(UIColor.black.cgColor)
                } else {
                    cg.setFillColor(UIColor.black.cgColor)
                }
            } else {
                cg.setFillColor(color.cgColor)
            }

            // Build glyph path directly for crisp vector fill+stroke under .clear blend mode
            let runs = CTLineGetGlyphRuns(line) as? [CTRun] ?? []
            for run in runs {
                let count = CTRunGetGlyphCount(run)
                var glyphs = [CGGlyph](repeating: 0, count: count)
                var positions = [CGPoint](repeating: .zero, count: count)
                CTRunGetGlyphs(run, CFRangeMake(0, count), &glyphs)
                CTRunGetPositions(run, CFRangeMake(0, count), &positions)
                let runDict = CTRunGetAttributes(run) as NSDictionary
                let runFont = (runDict[kCTFontAttributeName as String] as! CTFont?) ?? ctFont

                for i in 0..<count {
                    var transform = CGAffineTransform(translationX: positions[i].x, y: positions[i].y)
                    if let path = CTFontCreatePathForGlyph(runFont, glyphs[i], &transform) {
                        cg.addPath(path)
                    }
                }
            }

            if carvingStyle == .yin && textConfig.font == .sealScript && !resolved.usedFallback {
                cg.drawPath(using: .fillStroke)
            } else {
                cg.fillPath()
            }
            cg.restoreGState()
        }
    }

    private func drawArabicMultiline(_ config: TextConfig, in rect: CGRect, cg: CGContext) {
        let lines = config.content.components(separatedBy: "\n").filter { !$0.isEmpty }
        guard !lines.isEmpty else { return }
        let rowHeight = rect.height / CGFloat(lines.count)
        for (idx, lineText) in lines.enumerated() {
            var lineConfig = config
            lineConfig.content = lineText
            lineConfig.offset = 0
            let rowRect = CGRect(
                x: rect.minX,
                y: rect.minY + CGFloat(idx) * rowHeight,
                width: rect.width,
                height: rowHeight
            )
            drawSingleLine(lineConfig, in: rowRect, cg: cg)
        }
    }

    private func drawSingleLine(_ config: TextConfig, in rect: CGRect, cg: CGContext) {
        let attr = SealScriptSupport.attributedString(
            for: config.content,
            pickedFont: config.font,
            size: config.fontSize,
            color: color,
            kern: config.containsArabic ? 0 : config.wordSpace
        )
        let line = CTLineCreateWithAttributedString(attr)
        let bounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
        guard bounds.width > 0.1, bounds.height > 0.1 else { return }
        let scale = min(1.0, rect.width / bounds.width, rect.height / bounds.height)
        let clampedOffset = max(-rect.height * 0.6, min(rect.height * 0.6, config.offset * 0.25))

        cg.saveGState()
        cg.translateBy(x: rect.midX, y: rect.midY + clampedOffset)
        cg.scaleBy(x: scale, y: -scale)
        cg.translateBy(x: -bounds.midX, y: -bounds.midY)
        if carvingStyle == .yin {
            cg.setBlendMode(.clear)
        }
        cg.textPosition = .zero
        CTLineDraw(line, cg)
        cg.restoreGState()
    }
}


// MARK: - CoreText Polar-Warped Curved Text (Arabic Cursive-Safe Arc Renderer)

/// Renders shaped CoreText glyph outlines (`CTFontCreatePathForGlyph`) warped smoothly onto a
/// circular or elliptical arc via polar coordinate mapping. Preserves Arabic cursive connections,
/// mandatory ligatures (e.g. lam-alef), diacritics, and RTL ordering with zero character breakage.
struct PolarWarpedArcText: View {
    enum GeometryKind {
        case circle(center: CGPoint, radius: CGFloat)
        case ellipse(center: CGPoint, rx: CGFloat, ry: CGFloat)
    }

    let text: String
    let font: PickedFont
    let fontSize: CGFloat
    let color: UIColor
    let geometry: GeometryKind
    let isBottom: Bool
    let maxSpanDegrees: CGFloat
    let opticalArabicBoost: Bool

    init(
        text: String,
        font: PickedFont,
        fontSize: CGFloat,
        color: UIColor,
        geometry: GeometryKind,
        isBottom: Bool,
        maxSpanDegrees: CGFloat = 175,
        opticalArabicBoost: Bool = true
    ) {
        self.text = text
        self.font = font
        self.fontSize = fontSize
        self.color = color
        self.geometry = geometry
        self.isBottom = isBottom
        self.maxSpanDegrees = maxSpanDegrees
        self.opticalArabicBoost = opticalArabicBoost
    }

    var body: some View {
        Canvas { context, _ in
            guard let warped = buildWarpedPath() else { return }
            context.fill(Path(warped), with: .color(Color(color)))
        }
        .allowsHitTesting(false)
    }

    private func buildWarpedPath() -> CGPath? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let displayText = trimmed.bidiIsolatedForArabic()
        let isPureArabic = trimmed.hasArabicCharacters && (trimmed.range(of: #"\p{Latin}"#, options: .regularExpression) == nil)
        let boostedSize = (opticalArabicBoost && isPureArabic) ? fontSize * 1.18 : fontSize

        let maxArcLength: CGFloat
        switch geometry {
        case let .circle(_, radius):
            guard radius > 4 else { return nil }
            maxArcLength = radius * maxSpanDegrees * .pi / 180.0
        case let .ellipse(_, rx, ry):
            guard rx > 4, ry > 4 else { return nil }
            let perimeter = CGFloat.pi * (3 * (rx + ry) - sqrt((3 * rx + ry) * (rx + 3 * ry)))
            maxArcLength = perimeter * (maxSpanDegrees / 360.0)
        }

        func makeCTLine(size: CGFloat) -> (line: CTLine, width: CGFloat, ascent: CGFloat, descent: CGFloat) {
            let uiFont = font == .sealScript ? SealScriptSupport.font(size: size) : font.uifont.withSize(size)
            let attr = NSAttributedString(string: displayText, attributes: [.font: uiFont])
            let line = CTLineCreateWithAttributedString(attr)
            var ascent: CGFloat = 0
            var descent: CGFloat = 0
            let width = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, nil))
            return (line, width, ascent, descent)
        }

        var currentSize = boostedSize
        var metrics = makeCTLine(size: currentSize)
        if metrics.width > maxArcLength && metrics.width > 1 {
            currentSize = max(8, currentSize * (maxArcLength / metrics.width))
            metrics = makeCTLine(size: currentSize)
        }

        let runs = CTLineGetGlyphRuns(metrics.line) as? [CTRun] ?? []
        guard !runs.isEmpty, metrics.width > 0.1 else { return nil }

        let midY = (metrics.ascent - metrics.descent) * 0.5
        let halfW = metrics.width * 0.5
        let mapper = makePointMapper()

        let output = CGMutablePath()
        for run in runs {
            let count = CTRunGetGlyphCount(run)
            guard count > 0 else { continue }
            var glyphs = [CGGlyph](repeating: 0, count: count)
            var positions = [CGPoint](repeating: .zero, count: count)
            CTRunGetGlyphs(run, CFRangeMake(0, count), &glyphs)
            CTRunGetPositions(run, CFRangeMake(0, count), &positions)

            let dict = CTRunGetAttributes(run) as NSDictionary
            guard let runFontAny = dict[kCTFontAttributeName as String] else { continue }
            let runFont = runFontAny as! CTFont

            for i in 0..<count {
                guard let glyphPath = CTFontCreatePathForGlyph(runFont, glyphs[i], nil) else { continue }
                let gx = positions[i].x
                let gy = positions[i].y
                appendWarped(glyphPath, offsetX: gx - halfW, offsetY: gy - midY, to: output, mapper: mapper)
            }
        }
        return output
    }

    private func makePointMapper() -> (CGFloat, CGFloat) -> CGPoint {
        switch geometry {
        case let .circle(center, radius):
            let bottom = isBottom
            return { u, v in
                let theta = u / radius
                if bottom {
                    let r = max(1, radius - v)
                    return CGPoint(x: center.x + r * sin(theta), y: center.y + r * cos(theta))
                } else {
                    let r = max(1, radius + v)
                    return CGPoint(x: center.x + r * sin(theta), y: center.y - r * cos(theta))
                }
            }

        case let .ellipse(center, rx, ry):
            // Precompute arc-length table for half-ellipse centered at top (-pi/2) or bottom (+pi/2)
            let steps = 180
            let maxParam: CGFloat = .pi * 0.48
            var params = [CGFloat](repeating: 0, count: steps + 1)
            var lengths = [CGFloat](repeating: 0, count: steps + 1)
            var prev = CGPoint(x: 0, y: -ry)
            for i in 0...steps {
                let t = -maxParam + (2 * maxParam) * CGFloat(i) / CGFloat(steps)
                params[i] = t
                let pt = CGPoint(x: rx * sin(t), y: -ry * cos(t))
                if i > 0 {
                    lengths[i] = lengths[i - 1] + hypot(pt.x - prev.x, pt.y - prev.y)
                }
                prev = pt
            }
            let midLength = lengths[steps] * 0.5
            let bottom = isBottom

            return { u, v in
                let target = max(0, min(lengths[steps], midLength + u))
                // Binary search arc-length table
                var lo = 0
                var hi = steps
                while lo < hi {
                    let mid = (lo + hi) / 2
                    if lengths[mid] < target { lo = mid + 1 } else { hi = mid }
                }
                let t: CGFloat
                if lo == 0 {
                    t = params[0]
                } else {
                    let span = max(0.0001, lengths[lo] - lengths[lo - 1])
                    let frac = (target - lengths[lo - 1]) / span
                    t = params[lo - 1] + frac * (params[lo] - params[lo - 1])
                }

                // Outward normal on top half-ellipse: tangent = (rx cos t, ry sin t), outward normal = (ry sin t, -rx cos t)
                let ex = rx * sin(t)
                let ey = -ry * cos(t)
                let nxRaw = ry * sin(t)
                let nyRaw = -rx * cos(t)
                let nLen = max(0.0001, hypot(nxRaw, nyRaw))
                let nx = nxRaw / nLen
                let ny = nyRaw / nLen

                if bottom {
                    // Mirror vertically for bottom arc: point (ex, -ey), inward normal (upward) = (-nx, +ny)
                    return CGPoint(
                        x: center.x + ex - v * nx,
                        y: center.y - ey + v * ny
                    )
                } else {
                    return CGPoint(
                        x: center.x + ex + v * nx,
                        y: center.y + ey + v * ny
                    )
                }
            }
        }
    }

    private func appendWarped(
        _ path: CGPath,
        offsetX: CGFloat,
        offsetY: CGFloat,
        to output: CGMutablePath,
        mapper: @escaping (CGFloat, CGFloat) -> CGPoint
    ) {
        var currentLocal = CGPoint.zero
        let maxSegLen: CGFloat = 2.5

        func warp(_ p: CGPoint) -> CGPoint {
            mapper(p.x + offsetX, p.y + offsetY)
        }

        path.applyWithBlock { elementPtr in
            let elem = elementPtr.pointee
            switch elem.type {
            case .moveToPoint:
                let p = elem.points[0]
                currentLocal = p
                output.move(to: warp(p))

            case .addLineToPoint:
                let p = elem.points[0]
                let dist = hypot(p.x - currentLocal.x, p.y - currentLocal.y)
                if dist > maxSegLen {
                    let count = Int(ceil(dist / maxSegLen))
                    for step in 1...count {
                        let frac = CGFloat(step) / CGFloat(count)
                        let interp = CGPoint(
                            x: currentLocal.x + (p.x - currentLocal.x) * frac,
                            y: currentLocal.y + (p.y - currentLocal.y) * frac
                        )
                        output.addLine(to: warp(interp))
                    }
                } else {
                    output.addLine(to: warp(p))
                }
                currentLocal = p

            case .addQuadCurveToPoint:
                let c = elem.points[0]
                let p = elem.points[1]
                output.addQuadCurve(to: warp(p), control: warp(c))
                currentLocal = p

            case .addCurveToPoint:
                let c1 = elem.points[0]
                let c2 = elem.points[1]
                let p = elem.points[2]
                output.addCurve(to: warp(p), control1: warp(c1), control2: warp(c2))
                currentLocal = p

            case .closeSubpath:
                output.closeSubpath()

            @unknown default:
                break
            }
        }
    }
}
