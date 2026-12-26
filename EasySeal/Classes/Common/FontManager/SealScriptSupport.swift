//
//  SealScriptSupport.swift
//  EasySeal
//

import CoreText
import Foundation
import UIKit

enum SealScriptSupport {
    static let bundledFontFileName = "ebas927.ttf"
    static let postScriptName = "EBAS"

    private static let registrationLock = NSLock()
    private static var registered = false
    private static let glyphCacheLock = NSLock()
    private static var cachedBaseCTFont: CTFont?
    private static var resolvedGlyphCache: [Character: (display: String, usedFallback: Bool)] = [:]

    static func ensureRegistered() {
        registrationLock.lock()
        defer { registrationLock.unlock() }
        guard !registered else { return }
        registered = true
        if UIFont(name: postScriptName, size: 12) != nil {
            return
        }
        if let url = Bundle.main.url(forResource: "ebas927", withExtension: "ttf")
            ?? Bundle.main.url(forResource: "ebas927", withExtension: "ttf", subdirectory: "Fonts") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    static func preloadInBackground() {
        DispatchQueue.global(qos: .utility).async {
            ensureRegistered()
        }
    }

    static func font(size: CGFloat) -> UIFont {
        ensureRegistered()
        return UIFont(name: postScriptName, size: size) ?? fallbackFont(size: size)
    }

    static func fallbackFont(size: CGFloat, for character: Character? = nil) -> UIFont {
        switch SealLanguage.current {
        case .simplified:
            return UIFont(name: PickedFont.kaitiSC.fontName, size: size)
                ?? UIFont(name: PickedFont.songtiSC.fontName, size: size)
                ?? UIFont(name: "PingFangSC-Semibold", size: size)
                ?? .systemFont(ofSize: size, weight: .semibold)
        case .traditional:
            return UIFont(name: PickedFont.songtiTC.fontName, size: size)
                ?? UIFont(name: "PingFangTC-Semibold", size: size)
                ?? .systemFont(ofSize: size, weight: .semibold)
        case .japanese:
            return UIFont(name: PickedFont.mincho.fontName, size: size)
                ?? .systemFont(ofSize: size, weight: .semibold)
        case .korean:
            return UIFont(name: PickedFont.koreanMyeongjo.fontName, size: size)
                ?? UIFont(name: PickedFont.koreanGothic.fontName, size: size)
                ?? .systemFont(ofSize: size, weight: .semibold)
        case .english, .german, .french:
            if let character, !isCJKCharacter(character) {
                return UIFont(name: PickedFont.georgia.fontName, size: size)
                    ?? .systemFont(ofSize: size, weight: .semibold)
            }
            return UIFont(name: PickedFont.kaitiSC.fontName, size: size)
                ?? .systemFont(ofSize: size, weight: .semibold)
        case .arabic:
            if let character, !isCJKCharacter(character) {
                return UIFont(name: PickedFont.geezaPro.fontName, size: size)
                    ?? .systemFont(ofSize: size, weight: .semibold)
            }
            return UIFont(name: PickedFont.kaitiSC.fontName, size: size)
                ?? .systemFont(ofSize: size, weight: .semibold)
        }
    }

    private static func isCJKCharacter(_ character: Character) -> Bool {
        character.unicodeScalars.contains { scalar in
            let v = scalar.value
            return (0x4E00...0x9FFF).contains(v)
                || (0x3400...0x4DBF).contains(v)
                || (0x20000...0x2A6DF).contains(v)
                || (0xF900...0xFAFF).contains(v)
        }
    }

    /// Verified variant & orthography map where every target glyph is confirmed present in `ebas927.ttf`
    /// (CNS11643 Shuowen Jiezi). Covers Japanese Shinjitai -> Kyujitai and classic Shuowen equivalents.
    private static let variantMap: [Character: Character] = [
        // Classic Shuowen orthography / traditional equivalents
        // Removed misleading surname/meaning-altering mappings (佐->左, 太->大, 花->華, 藤->滕, 韵/韻->均, 办/辦->辨, 櫻/桜->嬰)
        "藏": "臧", "蔵": "臧", "昂": "卬",
        "廳": "聽", "厅": "聽", "庁": "聽",
        "網": "网", "藝": "蓺", "艺": "蓺", "讚": "贊", "賛": "贊",
        "裡": "裏", "眞": "真", "悳": "德", "温": "溫", "舘": "館", "馆": "館",
        "嶋": "島", "崗": "岡", "岩": "巖", "岳": "嶽",
        // Japanese Shinjitai -> Kyujitai & CJK variants
        "国": "國", "学": "學", "会": "會", "沢": "澤", "辺": "邊", "邉": "邊",
        "広": "廣", "万": "萬", "寿": "壽", "栄": "榮", "黒": "黑", "竜": "龍",
        "斉": "齊", "斎": "齋", "点": "點", "鉄": "鐵", "体": "體", "実": "實",
        "宝": "寶", "旧": "舊", "帰": "歸", "双": "雙", "転": "轉", "伝": "傳",
        "図": "圖", "円": "圓", "団": "團", "圧": "壓", "県": "縣", "経": "經",
        "絵": "繪", "続": "續", "総": "總", "声": "聲", "聴": "聽", "医": "醫",
        "釈": "釋", "銭": "錢", "録": "錄", "発": "發", "関": "關", "気": "氣",
        "来": "來", "楽": "樂", "薬": "藥", "駅": "驛", "当": "當", "党": "黨",
        "礼": "禮", "号": "號", "独": "獨", "読": "讀", "応": "應", "静": "靜",
        "条": "條", "変": "變", "塩": "鹽", "献": "獻", "獣": "獸", "画": "畫",
        "畳": "疊", "尽": "盡", "数": "數", "断": "斷", "権": "權", "観": "觀",
        "覚": "覺", "覧": "覽", "訳": "譯", "誉": "譽", "逓": "遞", "遅": "遲",
        "辞": "辭", "弁": "辯", "随": "隨", "険": "險", "隠": "隱", "雑": "雜",
        "霊": "靈", "顔": "顏", "顕": "顯", "験": "驗", "駆": "驅", "騒": "騷",
        "歯": "齒", "亀": "龜", "浅": "淺", "満": "滿", "済": "濟", "滝": "瀧",
        "瀬": "瀨", "恵": "惠", "穂": "穗", "稲": "稻", "寛": "寬", "将": "將",
        "専": "專", "対": "對", "届": "屆", "属": "屬",
    ]

    struct ResolvedCharacter {
        let display: String
        let font: UIFont
        let usedFallback: Bool
    }

    private static let hansToHant = StringTransform(rawValue: "Hans-Hant")

    static func hasGlyph(_ character: Character, in ctFont: CTFont) -> Bool {
        let utf16 = Array(String(character).utf16)
        guard !utf16.isEmpty else { return false }
        var glyphs = [CGGlyph](repeating: 0, count: utf16.count)
        let ok = CTFontGetGlyphsForCharacters(ctFont, utf16, &glyphs, utf16.count)
        guard ok, glyphs[0] != 0 else { return false }
        // Guard against empty-outline placeholder glyphs in ebas927.ttf (e.g. 0, A, b, c, d, z)
        if !character.isWhitespace {
            return CTFontCreatePathForGlyph(ctFont, glyphs[0], nil) != nil
        }
        return true
    }

    static func resolve(_ character: Character, size: CGFloat) -> ResolvedCharacter {
        if character.isWhitespace {
            return ResolvedCharacter(display: String(character), font: font(size: size), usedFallback: false)
        }
        glyphCacheLock.lock()
        let cached = resolvedGlyphCache[character]
        let baseCT = cachedBaseCTFont
        glyphCacheLock.unlock()

        if let cached {
            let resolvedFont = cached.usedFallback ? fallbackFont(size: size, for: character) : font(size: size)
            return ResolvedCharacter(display: cached.display, font: resolvedFont, usedFallback: cached.usedFallback)
        }

        let sealFont = font(size: size)
        let ctFont = baseCT ?? (sealFont as CTFont)

        var resolvedDisplay = String(character)
        var usedFallback = true

        // 1. Direct glyph match
        if hasGlyph(character, in: ctFont) {
            usedFallback = false
        } else if let mapped = variantMap[character], hasGlyph(mapped, in: ctFont) {
            // 2. Curated Shinjitai / Shuowen orthography mapping
            resolvedDisplay = String(mapped)
            usedFallback = false
        } else {
            // 3. Simplified -> Traditional conversion via system ICU transform
            let traditional = String(character).applyingTransform(hansToHant, reverse: false) ?? String(character)
            if let tradChar = traditional.first, tradChar != character {
                if hasGlyph(tradChar, in: ctFont) {
                    resolvedDisplay = String(tradChar)
                    usedFallback = false
                } else if let mapped = variantMap[tradChar], hasGlyph(mapped, in: ctFont) {
                    resolvedDisplay = String(mapped)
                    usedFallback = false
                }
            }
        }

        glyphCacheLock.lock()
        if cachedBaseCTFont == nil { cachedBaseCTFont = ctFont }
        resolvedGlyphCache[character] = (display: resolvedDisplay, usedFallback: usedFallback)
        glyphCacheLock.unlock()

        return ResolvedCharacter(
            display: resolvedDisplay,
            font: usedFallback ? fallbackFont(size: size, for: character) : sealFont,
            usedFallback: usedFallback
        )
    }

    static func resolve(_ character: Character, pickedFont: PickedFont, size: CGFloat) -> ResolvedCharacter {
        if pickedFont == .sealScript {
            return resolve(character, size: size)
        }
        return ResolvedCharacter(display: String(character), font: pickedFont.uifont.withSize(size), usedFallback: false)
    }

    static func attributedString(
        for text: String,
        pickedFont: PickedFont,
        size: CGFloat,
        color: UIColor,
        kern: CGFloat = 0
    ) -> NSAttributedString {
        guard pickedFont == .sealScript else {
            return NSAttributedString(
                string: text,
                attributes: [.font: pickedFont.uifont.withSize(size), .foregroundColor: color, .kern: kern]
            )
        }
        let result = NSMutableAttributedString()
        for ch in text {
            let resolved = resolve(ch, size: size)
            result.append(NSAttributedString(
                string: resolved.display,
                attributes: [.font: resolved.font, .foregroundColor: color, .kern: kern]
            ))
        }
        return result
    }

    static func missingCharacters(in text: String) -> [Character] {
        var missing: [Character] = []
        var seen: Set<Character> = []
        for ch in text where !ch.isWhitespace && !seen.contains(ch) {
            seen.insert(ch)
            if resolve(ch, size: 24).usedFallback {
                missing.append(ch)
            }
        }
        return missing
    }
}
