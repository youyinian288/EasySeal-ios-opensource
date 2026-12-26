//
//  XFFontPicker.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import SwiftUI

enum SealLanguage: String, CaseIterable {
    case simplified = "zh-Hans"
    case traditional = "zh-Hant"
    case japanese = "ja"
    case korean = "ko"
    case english = "en"
    case german = "de"
    case french = "fr"
    case arabic = "ar"

    var isRTL: Bool {
        self == .arabic
    }

    #if DEBUG
    static let previewKey = "DebugSealPreviewLanguage"

    static var preview: Self? {
        UserDefaults.standard.string(forKey: previewKey).flatMap(Self.init(rawValue:))
    }

    var nativeName: String {
        switch self {
        case .simplified: return "简体中文"
        case .traditional: return "繁體中文"
        case .japanese: return "日本語"
        case .korean: return "한국어"
        case .english: return "English"
        case .german: return "Deutsch"
        case .french: return "Français"
        case .arabic: return "العربية"
        }
    }
    #endif

    static var current: Self {
        #if DEBUG
        if let preview { return preview }
        #endif
        return Self(rawValue: Bundle.main.preferredLocalizations.first ?? "") ?? .english
    }

    /// Default text and font for a freshly created seal, so a new seal matches the user's language.
    var defaultSample: (company: String, subtitle: String, font: PickedFont) {
        switch self {
        case .simplified: return ("超级酷炫科技有限公司", "合同专用章", .songtiSC)
        case .traditional: return ("晨光科技股份有限公司", "合約專用章", .songtiTC)
        case .japanese: return ("青葉株式会社", "契約印", .mincho)
        case .korean: return ("한빛테크 주식회사", "계약인", .koreanMyeongjo)
        case .english: return ("ACME GLOBAL INC.", "APPROVED", .arial)
        case .german: return ("Muster GmbH", "EINGEGANGEN", .arial)
        case .french: return ("Société Exemple SAS", "BON POUR ACCORD", .arial)
        case .arabic: return ("شركة الأفق للتجارة المحدودة", "معتمد", .geezaPro)
        }
    }

    var fonts: [PickedFont] {
        switch self {
        case .simplified: return [.songtiSC, .sealScript, .kaitiSC, .heitiSC, .libianSC, .yapiSC, .yuantiSC, .arial]
        case .traditional: return [.songtiTC, .sealScript, .pingfangTC, .arial]
        case .japanese: return [.mincho, .sealScript, .hiraginoSans, .maruGothic, .arial]
        case .korean: return [.koreanGothic, .koreanMyeongjo, .sealScript, .arial]
        case .english, .german, .french: return [.arial, .helveticaNeue, .georgia, .timesNewRoman, .copperplate, .sealScript, .songtiSC, .mincho, .koreanGothic]
        case .arabic: return [.geezaPro, .damascus, .alNile, .diwanMishafi, .arial, .helveticaNeue, .georgia, .timesNewRoman]
        }
    }
}

enum PickedFont:String,Codable {
    case kaitiSC, songtiSC, heitiSC, libianSC, yuantiSC, yapiSC,arial
    case helveticaNeue, georgia, timesNewRoman, copperplate
    case songtiTC, pingfangTC, mincho, hiraginoSans, maruGothic, koreanGothic, koreanMyeongjo
    case geezaPro, damascus, alNile, diwanMishafi
    case sealScript
     
    var fontName: String {
        switch self {
        case .kaitiSC: return "STKaiti"
        case .songtiSC: return "STSongti-SC-Bold"
        case .heitiSC: return "STHeitiSC-Medium"
        case .libianSC: return "STLibianSC-Regular"
        case .yuantiSC: return "STYuanti-SC-Regular"
        case .yapiSC: return "YuppySC-Regular"
        case .songtiTC: return "STSongti-TC-Bold"
        case .pingfangTC: return "PingFangTC-Medium"
        case .mincho: return "HiraMinProN-W6"
        case .hiraginoSans: return "HiraginoSans-W6"
        case .maruGothic: return "HiraMaruProN-W4"
        case .koreanGothic: return "AppleSDGothicNeo-Bold"
        case .koreanMyeongjo: return "AppleMyungjo"
        case .geezaPro: return "GeezaPro-Bold"
        case .damascus: return "DamascusBold"
        case .alNile: return "AlNile-Bold"
        case .diwanMishafi: return "DiwanMishafi"
        case .sealScript: return SealScriptSupport.postScriptName
        case .arial: return "ArialMT"
        case .helveticaNeue: return "HelveticaNeue-Bold"
        case .georgia: return "Georgia-Bold"
        case .timesNewRoman: return "TimesNewRomanPS-BoldMT"
        case .copperplate: return "Copperplate-Bold"
        }
    }
    
    var uifont: UIFont {
        if self == .sealScript {
            return SealScriptSupport.font(size: UIFont.systemFontSize)
        }
        guard let font = UIFont(name: fontName, size: UIFont.systemFontSize) else {
            return .systemFont(ofSize: UIFont.systemFontSize)
        }
        return font
    }
    
    var fontTitle: String {
        switch self {
        case .heitiSC: return "Font.heitiSC".localized()
        case .kaitiSC: return "Font.kaitiSC".localized()
        case .songtiSC: return "Font.songtiSC".localized()
        case .libianSC: return "Font.libianSC".localized()
        case .yuantiSC: return "Font.yuantiSC".localized()
        case .yapiSC: return "Font.yapiSC".localized()
        case .songtiTC: return "Font.songtiTC".localized()
        case .pingfangTC: return "Font.pingfangTC".localized()
        case .mincho: return "Font.mincho".localized()
        case .hiraginoSans: return "Font.hiraginoSans".localized()
        case .maruGothic: return "Font.maruGothic".localized()
        case .koreanGothic: return "Font.koreanGothic".localized()
        case .koreanMyeongjo: return "Font.koreanMyeongjo".localized()
        case .geezaPro: return "Font.geezaPro".localized()
        case .damascus: return "Font.damascus".localized()
        case .alNile: return "Font.alNile".localized()
        case .diwanMishafi: return "Font.diwanMishafi".localized()
        case .sealScript: return "Font.sealScript".localized()
        case .arial: return "Arial"
        case .helveticaNeue: return "Helvetica Neue"
        case .georgia: return "Georgia"
        case .timesNewRoman: return "Times New Roman"
        case .copperplate: return "Copperplate"
        }
    }
}

struct XFFontPicker: View {
//    @Binding var font: UIFontDescriptor?
    let fonts: [PickedFont] = ESDataManager.shared.fonts

    @Binding var pickedFont: PickedFont
    
    @State var showActionSheet = false
    
    private var actionButtons: [ActionSheet.Button] {
        var buttons = fonts.compactMap({ font -> ActionSheet.Button? in
            return  .default(Text(font.fontTitle)) {
                self.pickedFont =  font
            }
        })
        buttons.append(.cancel())
        return buttons
    }
    
    var body: some View {
        HStack {
            Text("Font".localizedWithColon())
            
            Spacer(minLength: 60)
            
            Button(action: {
                self.showActionSheet = true
            }) {
                Text(verbatim: pickedFont.fontTitle)
                    .font(Font(pickedFont.uifont))
            }
            .accessibilityIdentifier("SealFont")
            .actionSheet(isPresented: $showActionSheet) {
                ActionSheet.init(title: Text("Choose Font".localizedWithColon()), message: nil, buttons:self.actionButtons)
            }
        }
        /*
        Picker(selection: $selectFontName, label:Text("选择字体")) {
            ForEach(fonts,id: \.key) { key, value in
                AttributedLabel(attributedText: .init(string: key, attributes: [.font:UIFont(name: value, size: 12) ?? UIFont.systemFont(ofSize: 12),.foregroundColor:UIColor.black]), width: 250)
            }
        }
        .pickerStyle(WheelPickerStyle())
         */
    }
}

struct XFFontPicker_Previews: PreviewProvider {
    @State static var font: PickedFont  = .kaitiSC
    static var previews: some View {
        XFFontPicker(pickedFont: $font)
    }
}
