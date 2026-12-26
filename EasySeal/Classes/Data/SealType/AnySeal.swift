//
//  AnySeal.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import PathText
import SwiftUI
import XFVerticalLabel

struct AnySeal: Codable, Identifiable {
    let id: String = UUID().uuidString
    var shape: SealShape
    var seal: SealType

    init<S: SealType>(_ wrapped: S) {
        seal = wrapped
        shape = wrapped.shape
    }

    static func demoWithSealShape(_ shape: SealShape) -> AnySeal {
        switch shape {
        case .round: return .init(RoundSeal.createDemo())
        case .ellipse: return .init(EllipseSeal.createDemo())
        case .triangle: return .init(TriangleSeal.createDemo())
        case .square: return .init(SquareSeal.createDemo())
        case .rect: return .init(RectSeal.createDemo())
        case .custom: return .init(CustomSeal.createDemo())
        case .importSeal: return .init(ImportSeal.createDemo())
        }
    }

    enum CodingKeys: CodingKey {
        case shape
        case jsonValue
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.shape = try container.decode(SealShape.self, forKey: .shape)
        let aValue = try container.decode(String.self, forKey: .jsonValue)
        self.seal = try shape.sealConfigType.itemFromJsonString(aValue)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(shape, forKey: .shape)
        try container.encode(seal.jsonValue, forKey: .jsonValue)
    }

    var sealView: AnyView {
        seal.sealView
    }

    private func castBinding<T: SealType>(_ item: Binding<SealType>) -> Binding<T> {
        Binding(
            get: { item.wrappedValue as! T },
            set: { item.wrappedValue = $0 }
        )
    }

    func editViewWithItem(_ item: Binding<SealType>) -> AnyView {
        switch item.wrappedValue.shape {
        case .round: return AnyView(RoundSealEditor(seal: castBinding(item)))
        case .ellipse: return AnyView(EllipseSealEditor(seal: castBinding(item)))
        case .triangle: return AnyView(TriangleSealEditor(seal: castBinding(item)))
        case .square: return AnyView(SquareSealEditor(seal: castBinding(item)))
        case .rect: return AnyView(RectSealEditor(seal: castBinding(item)))
        case .custom: return AnyView(CustomSealEditor(seal: castBinding(item)))
        case .importSeal: return AnyView(ImportSealEditor(seal: castBinding(item)))
        }
    }
}

// MARK: - Shared Seal View & Editor Helpers

extension Binding {
    init(_ source: Binding<Value?>, default defaultValue: Value) {
        self.init(
            get: { source.wrappedValue ?? defaultValue },
            set: { source.wrappedValue = $0 }
        )
    }
}

struct SealEditorContainer<GeneralContent: View>: View {
    @Binding var textContents: [SealContentType: TextConfig]
    @State private var selectConfig: SealContentType
    private let titleProvider: (SealContentType) -> String
    private let generalContent: () -> GeneralContent

    init(
        textContents: Binding<[SealContentType: TextConfig]>,
        initialTab: SealContentType = .general,
        titleProvider: @escaping (SealContentType) -> String = { $0.title },
        @ViewBuilder generalContent: @escaping () -> GeneralContent
    ) {
        self._textContents = textContents
        self._selectConfig = State(initialValue: initialTab)
        self.titleProvider = titleProvider
        self.generalContent = generalContent
    }

    private var contentTypes: [SealContentType] {
        [.general] + textContents.keys.sorted()
    }

    var body: some View {
        VStack {
            Picker("", selection: $selectConfig) {
                ForEach(contentTypes, id: \.self) {
                    Text(titleProvider($0))
                }
            }
            .pickerStyle(SegmentedPickerStyle())

            if selectConfig == .general {
                generalContent()
            } else if textContents[selectConfig] != nil {
                TextEditView(textConfig: Binding(
                    get: { textContents[selectConfig] ?? .none },
                    set: { textContents[selectConfig] = $0 }
                ))
            }
        }
    }
}

extension SealType {
    func verticalTitleView(in rect: CGRect, type: SealContentType) -> AnyView? {
        guard let title = textContents[type] else { return nil }
        let contentRect = contentRectIn(rect.insetBy(dx: lineWidth, dy: lineWidth))
        let label = VerticalLabel(
            text: title.content,
            font: title.font.uifont.withSize(title.fontSize),
            textColor: color.uiColor,
            lineSpace: title.lineSpace ?? 0,
            wordSpace: title.wordSpace
        )
        .frame(width: contentRect.size.width, height: contentRect.size.height)
        .offset(.init(width: contentRect.origin.x, height: contentRect.origin.y + title.offset))
        return AnyView(label)
    }

    func normalTitleView(type: SealContentType, width: CGFloat, offset: CGFloat) -> AnyView? {
        guard let title = textContents[type] else { return nil }
        let text = NSAttributedString(
            string: title.content,
            attributes: [
                .font: title.font.uifont.withSize(title.fontSize),
                .foregroundColor: color.uiColor,
                .kern: title.wordSpace
            ]
        )
        let textView = AttributedLabel(attributedText: text, width: width, alignment: .center)
            .offset(.init(width: 0, height: title.offset + offset))
        return AnyView(textView)
    }

    func horizontalPathText(for config: TextConfig, in rect: CGRect, yOffset: CGFloat = 0) -> PathText {
        let shifted = rect.offsetBy(dx: 0, dy: yOffset + config.offset)
        let attrText = SealScriptSupport.attributedString(
            for: config.content.bidiIsolatedForArabic(),
            pickedFont: config.font,
            size: config.fontSize,
            color: color.uiColor,
            kern: config.containsArabic ? 0 : config.wordSpace
        )
        let textSize = attrText.size()
        let lineRect = CGRect(
            x: shifted.midX - textSize.width / 2 - 2,
            y: shifted.midY - textSize.height / 2,
            width: textSize.width + 4,
            height: textSize.height + 4
        )
        return PathText(text: attrText, path: HorizontalLine().path(in: lineRect))
    }
}

extension View {
    func sealDistressed(
        enabled: Bool,
        text: String?,
        fallback: String,
        intensity: CGFloat = 0.6,
        wear: CGFloat? = nil,
        scratch: CGFloat? = nil,
        smudge: CGFloat? = nil
    ) -> some View {
        modifier(DistressedInkModifier(
            enabled: enabled,
            seed: SealInkTexture.seed(for: text ?? fallback),
            wear: wear ?? intensity,
            scratch: scratch ?? (intensity * 0.55),
            smudge: smudge ?? (intensity * 0.65)
        ))
    }

    @ViewBuilder
    func sealTilted(angle: CGFloat?) -> some View {
        if let deg = angle, abs(deg) > 0.1 {
            let rad = abs(deg) * .pi / 180
            let shrink = 1.0 / (cos(rad) + sin(rad))
            self
                .scaleEffect(shrink)
                .rotationEffect(.degrees(Double(deg)))
        } else {
            self
        }
    }
}

// MARK: - MENA / Arabic Editor Helpers

struct MENAQuickEditorSection: View {
    @Binding var textContents: [SealContentType: TextConfig]
    var tableRows: Binding<[SealTableRow]?>? = nil
    var showDateControls: Bool = false
    var showArcControls: Bool = false
    var sideSeparator: Binding<String?>? = nil
    var insertTarget: SealContentType = .subTitle

    private var hasEasternDigits: Bool {
        if textContents.values.contains(where: { $0.content.hasEasternArabicDigits }) {
            return true
        }
        if let rows = tableRows?.wrappedValue,
           rows.contains(where: { $0.label.hasEasternArabicDigits || $0.value.hasEasternArabicDigits }) {
            return true
        }
        return false
    }

    private static let metadataSnippets: [(label: String, snippet: String)] = [
        ("س.ت", "س.ت: 1010482910"),
        ("الرقم الضريبي", "الرقم الضريبي: 300123456700003"),
        ("ص.ب", "ص.ب 12345"),
        ("Lic. No.", "Lic. No. 894210"),
        ("TRN", "TRN: 100234567800003"),
        ("ش.ذ.م.م", "ش.ذ.م.م"),
        ("مؤسسة", "مؤسسة "),
        ("DMCC", "DMCC · DUBAI")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if showDateControls {
                HStack(spacing: 8) {
                    Button("Western date".localized()) {
                        applyDate(SealDateHelper.arDate())
                    }
                    .font(.caption.weight(.medium))
                    Button("Hijri date".localized()) {
                        applyDate(SealDateHelper.hijriDate(easternDigits: hasEasternDigits))
                    }
                    .font(.caption.weight(.medium))
                    Button("Dual calendar".localized()) {
                        applyDate(SealDateHelper.dualGregorianHijri(easternDigits: hasEasternDigits))
                    }
                    .font(.caption.weight(.medium))
                }
            }

            HStack(spacing: 10) {
                Button(hasEasternDigits ? "Western numerals".localized() : "Eastern numerals".localized()) {
                    toggleArabicNumerals()
                }
                .font(.caption.weight(.medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.secondary.opacity(0.14))
                .cornerRadius(6)

                if showArcControls, textContents[.mainTitle] != nil {
                    Button("Swap arcs".localized()) {
                        swapTopAndBottomArcs()
                    }
                    .font(.caption.weight(.medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.secondary.opacity(0.14))
                    .cornerRadius(6)

                    if let sepBinding = sideSeparator {
                        Button(separatorButtonTitle(sepBinding.wrappedValue)) {
                            cycleSideSeparator(sepBinding)
                        }
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.secondary.opacity(0.14))
                        .cornerRadius(6)
                    }
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Self.metadataSnippets, id: \.label) { item in
                        Button(item.label) {
                            insertMetadataSnippet(item.snippet)
                        }
                        .font(.caption2.weight(.medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.secondary.opacity(0.12))
                        .cornerRadius(6)
                    }
                }
            }
        }
    }

    private func applyDate(_ value: String) {
        let formatted = hasEasternDigits ? value.toEasternArabicDigits() : value
        if textContents[.dateString] != nil {
            textContents[.dateString]?.content = formatted
        }
    }

    private func toggleArabicNumerals() {
        let toWestern = hasEasternDigits
        for key in textContents.keys {
            guard var cfg = textContents[key] else { continue }
            cfg.content = toWestern ? cfg.content.toWesternArabicDigits() : cfg.content.toEasternArabicDigits()
            textContents[key] = cfg
        }
        if let rowsBinding = tableRows, var rows = rowsBinding.wrappedValue {
            for idx in rows.indices {
                rows[idx].label = toWestern ? rows[idx].label.toWesternArabicDigits() : rows[idx].label.toEasternArabicDigits()
                rows[idx].value = toWestern ? rows[idx].value.toWesternArabicDigits() : rows[idx].value.toEasternArabicDigits()
            }
            rowsBinding.wrappedValue = rows
        }
    }

    private func swapTopAndBottomArcs() {
        guard var top = textContents[.mainTitle] else { return }
        if var bottom = textContents[.codeString] {
            let tmpContent = top.content
            let tmpFont = top.font
            top.content = bottom.content
            top.font = bottom.font
            bottom.content = tmpContent
            bottom.font = tmpFont
            textContents[.mainTitle] = top
            textContents[.codeString] = bottom
        }
    }

    private func separatorButtonTitle(_ current: String?) -> String {
        switch current {
        case "★": return "Separator".localized() + ": ★"
        case "•": return "Separator".localized() + ": •"
        default: return "Separator".localized() + ": —"
        }
    }

    private func cycleSideSeparator(_ binding: Binding<String?>) {
        switch binding.wrappedValue {
        case nil: binding.wrappedValue = "★"
        case "★": binding.wrappedValue = "•"
        default: binding.wrappedValue = nil
        }
    }

    private func insertMetadataSnippet(_ snippet: String) {
        let targetKey: SealContentType = textContents[insertTarget] != nil ? insertTarget : .mainTitle
        guard var cfg = textContents[targetKey] else { return }
        let formatted = hasEasternDigits ? snippet.toEasternArabicDigits() : snippet
        if cfg.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            cfg.content = formatted
        } else if cfg.content.contains("\n") || targetKey == .subTitle {
            cfg.content += "\n" + formatted
        } else {
            cfg.content += " " + formatted
        }
        textContents[targetKey] = cfg
    }
}
