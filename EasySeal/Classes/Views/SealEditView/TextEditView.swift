//
//  TextEditView.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import SwiftUI


struct TextEditView: View {
    
    @Binding var textConfig: TextConfig
    @State var showFontPicker = false
    
    var body: some View {
        VStack {
            if textConfig.content.contains("\n") {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Content".localizedWithColon())
                    TextEditor(text: $textConfig.content)
                        .frame(height: 88)
                        .padding(4)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(Color.secondary.opacity(0.35), lineWidth: 1)
                        )
                        .foregroundColor(.red)
                }
            } else {
                HStack {
                    Text("Content".localizedWithColon())
                    Spacer()
                    TextField("Please input some content".localized(),text: $textConfig.content)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .foregroundColor(.red)
                }
            }
            
            
            HStack {
                Text("Font size".localizedWithColon())
                Spacer()
                Slider(value: $textConfig.fontSize,in: textConfig.fontSizeRange.range,step: textConfig.fontSizeRange.step,minimumValueLabel: Text("\( textConfig.fontSizeRange.range.lowerBound,specifier:"%g")"),maximumValueLabel: Text("\(textConfig.fontSizeRange.range.upperBound,specifier:"%g")")) {
                    EmptyView()
                }
            }
            
            HStack {
                Text("Word space".localizedWithColon())
                Spacer()
                Slider(value: $textConfig.wordSpace,in: textConfig.wordSpaceRange.range,step: textConfig.wordSpaceRange.step,minimumValueLabel: Text("\( textConfig.wordSpaceRange.range.lowerBound,specifier:"%g")"),maximumValueLabel: Text("\(textConfig.wordSpaceRange.range.upperBound,specifier:"%g")")) {
                    EmptyView()
                }
            }
            
            if textConfig.lineSpace != nil {
                HStack {
                    Text("Line space".localizedWithColon())
                    Spacer()
                    Slider(value:.init(get: { () -> CGFloat in
                        return self.textConfig.lineSpace!
                    }, set: { value in
                        self.textConfig.lineSpace = value
                    }) ,in: textConfig.lineSpaceRange.range,step: textConfig.lineSpaceRange.step,minimumValueLabel: Text("\( textConfig.lineSpaceRange.range.lowerBound,specifier:"%g")"),maximumValueLabel: Text("\(textConfig.lineSpaceRange.range.upperBound,specifier:"%g")")) {
                        EmptyView()
                    }
                }
            }
            
            HStack {
                Text("Position".localizedWithColon())
                Spacer()
                Slider(value: $textConfig.offset,in: textConfig.offsetRange.range,step: textConfig.offsetRange.step,minimumValueLabel: Text("\( textConfig.offsetRange.range.lowerBound,specifier:"%g")"),maximumValueLabel: Text("\(textConfig.offsetRange.range.upperBound,specifier:"%g")")) {
                    EmptyView()
                }
            }
            
            XFFontPicker(pickedFont: $textConfig.font)
                .frame(height:44)

            if textConfig.font == .sealScript {
                let missing = SealScriptSupport.missingCharacters(in: textConfig.content)
                if !missing.isEmpty {
                    let chars: String = {
                        let listFormatter = ListFormatter()
                        listFormatter.locale = Locale(identifier: SealLanguage.current.rawValue)
                        let items = missing.map(String.init)
                        return listFormatter.string(from: items) ?? items.joined(separator: ", ")
                    }()
                    Text(String(format: "Seal script fallback notice".localized(), chars))
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}

struct TextEditView_Previews: PreviewProvider {
    @State static var textConfig: TextConfig = .none
    static var previews: some View {
        TextEditView(textConfig: $textConfig)
    }
}
