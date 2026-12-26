//
//  XFComponent.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import UIKit

struct ClosedRangeChoose<T: Codable & Strideable>: Codable {
    var min: T
    var max: T
    var theStep: T

    var range: ClosedRange<T> {
        .init(uncheckedBounds: (lower: min, upper: max))
    }

    var step: T.Stride {
        theStep as! T.Stride
    }
}

enum SealTextLayout: String, Codable {
    case horizontal, vertical, rows, columns
}

struct TextConfig: Codable {
    var layout: SealTextLayout? = nil

    // Latin words remain together when a name or company template is edited.
    var containsLatin: Bool {
        content.range(of: #"\p{Latin}"#, options: .regularExpression) != nil
    }

    // Arabic is a cursive RTL script that must stay connected on horizontal runs.
    var containsArabic: Bool {
        content.range(of: #"\p{Arabic}"#, options: .regularExpression) != nil
    }

    var prefersHorizontalFlow: Bool {
        containsLatin || containsArabic
    }

    var content: String
    var font: PickedFont
    var fontSize: CGFloat
    var fontSizeRange: ClosedRangeChoose<CGFloat>
    var offset: CGFloat
    var offsetRange: ClosedRangeChoose<CGFloat>
    var wordSpace: CGFloat = 0
    var wordSpaceRange: ClosedRangeChoose<CGFloat> = .init(min: 0, max: 20, theStep: 1)
    var lineSpace: CGFloat?
    var lineSpaceRange: ClosedRangeChoose<CGFloat> = .init(min: 0, max: 20, theStep: 1)
    var color: PickedColor? = nil
    var isBold: Bool? = nil

    static var none = TextConfig(
        content: "",
        font: .songtiSC,
        fontSize: 12,
        fontSizeRange: .init(min: 10, max: 20, theStep: 1),
        offset: 0,
        offsetRange: .init(min: 0, max: 0, theStep: 1),
        wordSpace: 0
    )
}

struct ImageConfig: Codable {
    var image: PickedImage
    var side: CGFloat
    var offset: CGFloat
    var customImageData: Data? = nil
    var tintWithSealColor: Bool? = nil
    var whiteThreshold: CGFloat? = nil
    var circularCrop: Bool? = nil

    static var none = ImageConfig(image: .none, side: 0, offset: 0)

    var hasVisibleImage: Bool {
        switch image {
        case .none:
            return false
        case .star, .crown, .shieldCheck, .globe, .gear, .scale:
            return true
        case .custom:
            return customImageData != nil
        }
    }

    func renderedCustomUIImage(tintedWith color: UIColor) -> UIImage? {
        guard let data = customImageData else { return nil }
        if tintWithSealColor ?? true {
            return SealLogoProcessor.monochromeInkImage(
                from: data,
                color: color,
                whiteThreshold: whiteThreshold ?? 0.85
            )
        }
        return UIImage(data: data)
    }
}

enum SealDateHelper {
    static func format(_ pattern: String, date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }

    static func westernDot(_ date: Date = Date()) -> String {
        format("yyyy.MM.dd", date: date)
    }

    static func deDate(_ date: Date = Date()) -> String {
        format("dd.MM.yyyy", date: date)
    }

    static func frDate(_ date: Date = Date()) -> String {
        format("dd/MM/yyyy", date: date)
    }

    static func enDate(_ date: Date = Date()) -> String {
        format("MMM dd yyyy", date: date).uppercased()
    }

    static func arDate(_ date: Date = Date()) -> String {
        format("dd/MM/yyyy", date: date)
    }

    static func hijriDate(_ date: Date = Date(), easternDigits: Bool = false) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .islamicUmmAlQura)
        formatter.dateFormat = "yyyy/MM/dd"
        let raw = "\(formatter.string(from: date)) هـ"
        return easternDigits ? raw.toEasternArabicDigits() : raw
    }

    static func dualGregorianHijri(_ date: Date = Date(), easternDigits: Bool = false) -> String {
        let g = arDate(date)
        let h = hijriDate(date, easternDigits: false)
        let combined = "\(g) | \(h)"
        return easternDigits ? combined.toEasternArabicDigits() : combined
    }

    static func reiwaYearLabel(for date: Date = Date()) -> String? {
        let cal = Calendar(identifier: .gregorian)
        let comps = cal.dateComponents([.year, .month], from: date)
        guard let year = comps.year, let month = comps.month else { return nil }
        if year < 2019 || (year == 2019 && month < 5) { return nil }
        let ry = year - 2018
        return ry == 1 ? "元" : "\(ry)"
    }

    static func reiwaShort(_ date: Date = Date()) -> String {
        guard let ry = reiwaYearLabel(for: date) else { return westernDot(date) }
        let cal = Calendar(identifier: .gregorian)
        let month = cal.component(.month, from: date)
        let day = cal.component(.day, from: date)
        return "令\(ry).\(month).\(day)"
    }

    static func reiwaFull(_ date: Date = Date()) -> String {
        let cal = Calendar(identifier: .gregorian)
        let year = cal.component(.year, from: date)
        let month = cal.component(.month, from: date)
        let day = cal.component(.day, from: date)
        guard let ry = reiwaYearLabel(for: date) else {
            return "\(year)年\(month)月\(day)日"
        }
        return "令和\(ry)年\(month)月\(day)日"
    }
}

extension String {
    private static let westernToEasternMap: [Character: Character] = [
        "0": "٠", "1": "١", "2": "٢", "3": "٣", "4": "٤",
        "5": "٥", "6": "٦", "7": "٧", "8": "٨", "9": "٩"
    ]
    private static let easternToWesternMap: [Character: Character] = [
        "٠": "0", "١": "1", "٢": "2", "٣": "3", "٤": "4",
        "٥": "5", "٦": "6", "٧": "7", "٨": "8", "٩": "9"
    ]

    var hasEasternArabicDigits: Bool {
        contains { Self.easternToWesternMap[$0] != nil }
    }

    var hasArabicCharacters: Bool {
        range(of: #"\p{Arabic}"#, options: .regularExpression) != nil
    }

    func toEasternArabicDigits() -> String {
        String(map { Self.westernToEasternMap[$0] ?? $0 })
    }

    func toWesternArabicDigits() -> String {
        String(map { Self.easternToWesternMap[$0] ?? $0 })
    }

    /// Wraps embedded Latin/digit identifier spans (e.g. "C.R. 1010482910", "TRN: 100234567800003",
    /// "12-R-45678", "20/12/2026") with Unicode First-Strong Isolate (FSI U+2068 ... PDI U+2069)
    /// when mixed with Arabic so punctuation and numbers never jump to the wrong end of a line.
    func bidiIsolatedForArabic() -> String {
        guard hasArabicCharacters, !contains("\u{2068}") else { return self }
        guard let regex = try? NSRegularExpression(
            pattern: #"[A-Za-z0-9][A-Za-z0-9./:,\- ]*[A-Za-z0-9]|[0-9]+"#
        ) else {
            return self
        }
        let ns = self as NSString
        let matches = regex.matches(in: self, range: NSRange(location: 0, length: ns.length))
        guard !matches.isEmpty else { return self }
        var result = self
        for match in matches.reversed() {
            guard let swiftRange = Range(match.range, in: result) else { continue }
            let full = String(result[swiftRange])
            let trimmed = full.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }
            let leadingWS = full.prefix { $0 == " " }
            let trailingWS = full.reversed().prefix { $0 == " " }
            result.replaceSubrange(swiftRange, with: "\(leadingWS)\u{2068}\(trimmed)\u{2069}\(trailingWS)")
        }
        return result
    }
}

enum SealSerialHelper {
    static func format(prefix: String = "NO. ", number: Int = 1, digits: Int = 4) -> String {
        let num = max(0, number)
        let width = max(1, min(12, digits))
        let padded = String(format: "%0\(width)d", num)
        return "\(prefix)\(padded)"
    }

    static func increment(_ text: String) -> String {
        let nsText = text as NSString
        guard let regex = try? NSRegularExpression(pattern: "^(.*?)(\\d+)([^\\d]*)$"),
              let match = regex.firstMatch(in: text, range: NSRange(location: 0, length: nsText.length)),
              match.numberOfRanges >= 4 else {
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? "NO. 0001" : "\(trimmed) 0001"
        }
        let head = nsText.substring(with: match.range(at: 1))
        let digitsStr = nsText.substring(with: match.range(at: 2))
        let tail = nsText.substring(with: match.range(at: 3))
        let nextVal = (Int(digitsStr) ?? 0) + 1
        let padded = String(format: "%0\(digitsStr.count)d", nextVal)
        return "\(head)\(padded)\(tail)"
    }

    /// 根据目标流水号生成更新后的 `RectSeal` 配置及其渲染快照，供盖章与持久化复用。
    static func advancedSeal(_ config: AnySeal, toNumber targetNumber: Int) -> (config: AnySeal, image: UIImage)? {
        guard var rect = config.seal as? RectSeal, rect.autoIncrementSerial == true else { return nil }
        let currentNumber = rect.serialNumber ?? 1
        let delta = max(0, targetNumber - currentNumber)
        let currentCode = rect.textContents[.codeString]?.content ?? ""
        let nextCode: String
        if let prefix = rect.serialPrefix,
           currentCode.isEmpty || currentCode.range(of: #"^\D*\d+\D*$"#, options: .regularExpression) != nil {
            nextCode = format(prefix: prefix, number: targetNumber, digits: rect.serialDigits ?? 4)
        } else {
            var code = currentCode.isEmpty
                ? format(prefix: rect.serialPrefix ?? "NO. ", number: 1, digits: rect.serialDigits ?? 4)
                : currentCode
            for _ in 0..<delta {
                code = increment(code)
            }
            nextCode = code
        }
        rect.serialNumber = targetNumber
        if rect.textContents[.codeString] != nil {
            rect.textContents[.codeString]?.content = nextCode
        } else {
            rect.textContents[.codeString] = TextConfig(
                content: nextCode,
                font: .arial,
                fontSize: 18,
                fontSizeRange: .init(min: 10, max: 36, theStep: 1),
                offset: 0,
                offsetRange: .init(min: -30, max: 30, theStep: 1)
            )
        }
        let updatedAny = AnySeal(rect)
        return (updatedAny, updatedAny.sealView.asImage())
    }
}
