//
//  RectSealView.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import CryptoKit
import ImageIO
import PhotosUI
import SwiftUI

struct RectSealView: View {
    var seal: RectSeal

    private static let logoImageCache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 32
        cache.totalCostLimit = 16 * 1024 * 1024
        return cache
    }()

    private static func logoCacheKey(for data: Data) -> NSString {
        let digest = SHA256.hash(data: data)
        let hex = digest.map { String(format: "%02x", $0) }.joined()
        return "\(data.count)-\(hex)" as NSString
    }

    private static func cachedLogoImage(for data: Data) -> UIImage? {
        let key = logoCacheKey(for: data)
        if let cached = logoImageCache.object(forKey: key) {
            return cached
        }
        guard let decoded = UIImage(data: data) else { return nil }
        let prepared = decoded.preparingForDisplay() ?? decoded
        let cost = prepared.cgImage.map { $0.bytesPerRow * $0.height }
            ?? Int(prepared.size.width * prepared.scale * prepared.size.height * prepared.scale * 4)
        logoImageCache.setObject(prepared, forKey: key, cost: cost)
        return prepared
    }

    private var idealSize: CGSize {
        seal.contentSizeIn(CGSize(width: 200, height: 200))
    }

    private var usesCarvedArtwork: Bool {
        guard seal.textContents[.subTitle] == nil,
              seal.textContents[.dateString] == nil,
              (seal.tableRows?.isEmpty ?? true),
              seal.leftLogoData == nil,
              seal.signatureLine != true,
              let title = seal.textContents[.mainTitle] else { return false }
        return seal.carvingStyle == .yin
            || seal.organicFrame == true
            || (seal.artMotif != nil && seal.artMotif != .none)
            || (seal.frameStyle != nil && seal.frameStyle != .single)
            || title.font == .sealScript
    }

    var body: some View {
        ZStack {
            if usesCarvedArtwork, let title = seal.textContents[.mainTitle] {
                CarvedSealArtworkView(
                    kind: .rect(aspectRatio: seal.widthAspectHeight),
                    size: idealSize,
                    color: seal.color.uiColor,
                    lineWidth: seal.lineWidth,
                    carvingStyle: seal.carvingStyle ?? .yang,
                    frameStyle: seal.frameStyle ?? .single,
                    distressed: seal.distressed == true,
                    distressedWear: seal.distressedWear ?? 0.6,
                    distressedScratch: seal.distressedScratch ?? 0.35,
                    distressedSmudge: seal.distressedSmudge ?? 0.4,
                    organicFrame: seal.organicFrame == true,
                    artMotif: seal.artMotif ?? .none,
                    title: title,
                    layout: title.layout ?? (seal.widthAspectHeight < 1 ? .vertical : .horizontal),
                    code: seal.textContents[.codeString]
                )
            } else {
                GeometryReader { proxy in
                    seal.boaderPathIn(proxy.frame(in: .local))
                        .strokedPath(.init(lineWidth: seal.lineWidth))

                    if let rows = seal.tableRows, !rows.isEmpty {
                        tableStampView(in: seal.contentRectIn(proxy.frame(in: .local)), rows: rows)
                    } else {
                        nonTableBody(in: proxy.frame(in: .local))
                    }
                }
                .foregroundColor(Color(seal.color.uiColor))
                .sealDistressed(
                    enabled: seal.distressed == true,
                    text: seal.textContents[.mainTitle]?.content,
                    fallback: "rect",
                    wear: seal.distressedWear,
                    scratch: seal.distressedScratch,
                    smudge: seal.distressedSmudge
                )
            }
        }
        .frame(idealWidth: idealSize.width, idealHeight: idealSize.height, alignment: .center)
        .fixedSize(horizontal: true, vertical: true)
        .environment(\.layoutDirection, .leftToRight)
    }

    @ViewBuilder
    private func nonTableBody(in fullRect: CGRect) -> some View {
        let box = seal.contentRectIn(fullRect)
        let logoImage = seal.leftLogoData.flatMap(Self.cachedLogoImage(for:))
        if let logoImage {
            let interior = box.insetBy(dx: seal.lineWidth + 5, dy: seal.lineWidth + 5)
            let ratio = min(0.42, max(0.14, seal.leftLogoWidthRatio ?? 0.26))
            let logoW = max(12, interior.width * ratio)
            let gap: CGFloat = 6
            let textMinX = interior.minX + logoW + gap
            let textBox = CGRect(
                x: textMinX,
                y: box.minY,
                width: max(20, box.maxX - textMinX),
                height: box.height
            )
            ZStack {
                Image(uiImage: logoImage)
                    .resizable()
                    .renderingMode(seal.leftLogoTint == true ? .template : .original)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: logoW, height: interior.height)
                    .position(x: interior.minX + logoW / 2, y: interior.midY)

                nonLogoRectContent(in: textBox, fullRect: fullRect)
            }
        } else {
            nonLogoRectContent(in: box, fullRect: fullRect)
        }
    }

    @ViewBuilder
    private func nonLogoRectContent(in box: CGRect, fullRect: CGRect) -> some View {
        if seal.signatureLine == true {
            signatureBarView(in: box)
        } else if (seal.textContents[.subTitle] != nil || seal.textContents[.dateString] != nil),
                  seal.textContents[.mainTitle]?.layout == .horizontal {
            plateRows(in: box)
        } else if seal.leftLogoData != nil, let title = seal.textContents[.mainTitle] {
            let insetBox = box.insetBy(dx: seal.lineWidth + 4, dy: seal.lineWidth + 4)
            SealLettering(title: title, layout: title.layout ?? .horizontal, box: insetBox)
        } else {
            contentViewInRect(fullRect)
        }
    }

    @ViewBuilder
    private func signatureBarView(in box: CGRect) -> some View {
        let interior = box.insetBy(dx: seal.lineWidth + 6, dy: seal.lineWidth + 5)
        let topHeight = max(12, interior.height * 0.44)
        let bottomHeight = max(10, interior.height * 0.22)
        let lineY = interior.maxY - bottomHeight - 6
        ZStack {
            if let top = seal.textContents[.mainTitle] {
                SealLettering(
                    title: top,
                    layout: .horizontal,
                    box: CGRect(x: interior.minX, y: interior.minY, width: interior.width, height: topHeight)
                )
                .foregroundColor(top.color?.color ?? seal.color.color)
            }
            Rectangle()
                .fill(seal.color.color)
                .frame(width: interior.width, height: max(1.2, seal.lineWidth * 0.42))
                .position(x: interior.midX, y: lineY)
            if let bottom = seal.textContents[.subTitle] ?? seal.textContents[.codeString] {
                SealLettering(
                    title: bottom,
                    layout: .horizontal,
                    box: CGRect(x: interior.minX, y: lineY + 3, width: interior.width, height: bottomHeight)
                )
                .foregroundColor(bottom.color?.color ?? seal.color.color)
            }
        }
    }

    @ViewBuilder
    private func tableStampView(in box: CGRect, rows: [SealTableRow]) -> some View {
        let interior = box.insetBy(dx: seal.lineWidth * 0.5, dy: seal.lineWidth * 0.5)
        let header = seal.textContents[.mainTitle]
        let hasHeader = header != nil && !(header?.content.isEmpty ?? true)
        let headerHeight = hasHeader ? interior.height * 0.23 : 0
        let ruleWidth = max(1, seal.lineWidth * 0.45)
        let headerDividerHeight = hasHeader ? max(1.2, seal.lineWidth * 0.65) : 0
        let totalDividerHeight = headerDividerHeight + CGFloat(max(0, rows.count - 1)) * ruleWidth
        let rowsHeight = max(1, interior.height - headerHeight - totalDividerHeight)
        let rowHeight = rowsHeight / CGFloat(max(1, rows.count))
        let labelFont = UIFont.systemFont(ofSize: max(8, min(14, rowHeight * 0.44)), weight: .semibold)
        let valueFont = UIFont.systemFont(ofSize: max(8, min(14, rowHeight * 0.44)), weight: .medium)

        let isArabicTable = (header?.containsArabic == true)
            || rows.contains(where: { $0.label.range(of: #"\p{Arabic}"#, options: .regularExpression) != nil })

        VStack(spacing: 0) {
            if let header, !header.content.isEmpty {
                let targetSize = max(10, min(headerHeight * 0.72, header.fontSize * 0.55))
                let headerFont: UIFont = header.font == .sealScript
                    ? SealScriptSupport.font(size: targetSize)
                    : header.font.uifont.withSize(targetSize)
                let attrHeader = SealScriptSupport.attributedString(
                    for: header.content,
                    pickedFont: header.font,
                    size: targetSize,
                    color: (header.color ?? seal.color).uiColor,
                    kern: header.wordSpace
                )
                Group {
                    if header.font == .sealScript {
                        AttributedLabel(attributedText: attrHeader, width: max(1, interior.width - 12), alignment: .center)
                    } else {
                        Text(verbatim: header.content)
                            .font(Font(headerFont).weight(.bold))
                            .tracking(header.wordSpace)
                            .foregroundColor(header.color?.color ?? seal.color.color)
                            .lineLimit(1)
                            .minimumScaleFactor(0.35)
                    }
                }
                .padding(.horizontal, 6)
                .frame(width: interior.width, height: headerHeight)
                .clipped()
                Rectangle()
                    .fill(seal.color.color)
                    .frame(width: interior.width, height: headerDividerHeight)
            }

            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                HStack(spacing: 0) {
                    Text(verbatim: row.label.bidiIsolatedForArabic())
                        .font(Font(labelFont))
                        .foregroundColor(seal.color.color)
                        .lineLimit(1)
                        .minimumScaleFactor(0.35)
                        .padding(.horizontal, 5)
                        .frame(width: interior.width * 0.42, height: rowHeight, alignment: .leading)

                    Rectangle()
                        .fill(seal.color.color)
                        .frame(width: ruleWidth, height: rowHeight)

                    Text(verbatim: row.value.bidiIsolatedForArabic())
                        .font(Font(valueFont))
                        .foregroundColor(rowValueColor(for: row))
                        .lineLimit(1)
                        .minimumScaleFactor(0.35)
                        .padding(.horizontal, 5)
                        .frame(width: max(1, interior.width * 0.58 - ruleWidth), height: rowHeight, alignment: .leading)
                }
                .frame(width: interior.width, height: rowHeight)

                if index < rows.count - 1 {
                    Rectangle()
                        .fill(seal.color.color)
                        .frame(width: interior.width, height: ruleWidth)
                }
            }
        }
        .frame(width: interior.width, height: interior.height)
        .clipped()
        .environment(\.layoutDirection, isArabicTable ? .rightToLeft : .leftToRight)
        .position(x: interior.midX, y: interior.midY)
    }

    private func rowValueColor(for row: SealTableRow) -> Color {
        let upper = row.label.uppercased()
        let isDateRow = upper.contains("DATE") || upper.contains("DATUM") || upper.contains("GEBUCHT") || upper.contains("SAISIE") || row.label.contains("تاريخ") || row.label.contains("التاريخ")
        if isDateRow,
           let dateColor = seal.tableDateColor ?? seal.textContents[.dateString]?.color {
            return dateColor.color
        }
        return seal.color.color
    }

    private func plateRows(in box: CGRect) -> some View {
        let keys = [SealContentType.mainTitle, .dateString, .subTitle, .detail, .codeString].filter { seal.textContents[$0] != nil }
        let interior = box.insetBy(dx: seal.lineWidth + 6, dy: seal.lineWidth + 4)
        let weights = keys.map { key -> CGFloat in
            CGFloat(max(1, seal.textContents[key]?.content.components(separatedBy: "\n").count ?? 1))
        }
        let totalWeight = max(1, weights.reduce(0, +))
        let offsets: [CGFloat] = keys.indices.reduce(into: []) { acc, idx in
            let prev = idx == 0 ? 0 : acc[idx - 1] + interior.height * (weights[idx - 1] / totalWeight)
            acc.append(prev)
        }
        return ZStack {
            ForEach(keys.indices, id: \.self) { row in
                if let field = seal.textContents[keys[row]] {
                    let rowHeight = interior.height * (weights[row] / totalWeight)
                    let rowTop = interior.minY + offsets[row]
                    SealLettering(title: field, layout: .horizontal,
                                  box: CGRect(x: interior.minX, y: rowTop,
                                              width: interior.width, height: rowHeight))
                        .foregroundColor(field.color?.color ?? seal.color.color)

                    if seal.dateBand == true, row > 0 {
                        let dividerWidth = seal.leftLogoData != nil ? interior.width : (box.width - seal.lineWidth)
                        let dividerMidX = seal.leftLogoData != nil ? interior.midX : box.midX
                        Rectangle()
                            .fill(seal.color.color)
                            .frame(width: max(1, dividerWidth), height: max(1, seal.lineWidth * 0.55))
                            .position(x: dividerMidX, y: rowTop)
                    }
                }
            }
        }
    }

    @ViewBuilder
    func contentViewInRect(_ rect: CGRect) -> some View {
        let mainRect = seal.textContents.count > 1 ? CGRect(x: rect.origin.x, y: rect.origin.y, width: rect.width, height: rect.height - 20) : rect
        if let title = seal.textContents[.mainTitle],
           title.layout != nil || title.prefersHorizontalFlow ||
           (title.content.range(of: #"[가-힣ぁ-ヿ]"#, options: .regularExpression) != nil && seal.widthAspectHeight > 1) {
            let box = seal.contentRectIn(mainRect).insetBy(dx: seal.lineWidth + 6, dy: seal.lineWidth + 4)
            SealLettering(title: title, layout: title.layout ?? .horizontal, box: box)
        } else if let main = seal.verticalTitleView(in: mainRect, type: .mainTitle) {
            main
        }

        let size = seal.contentSizeIn(rect.size)
        if let code = seal.normalTitleView(type: .codeString, width: size.width, offset: size.height / 2.0 - 20) {
            code
        }
    }
}

struct RectSealView_Previews: PreviewProvider {
    static var previews: some View {
        RectSealView(seal: RectSeal.createDemo())
    }
}

struct RectSealEditor: View {
    @Binding var seal: RectSeal
    @State private var pickedLogoItem: PhotosPickerItem? = nil

    private static let statusLabelKeywords = ["STATUS", "STATUT", "状态", "狀態", "ステータス", "상태", "الحالة", "حالة"]
    private static let dateLabelKeywords = ["DATE", "DATUM", "GEBUCHT", "SAISIE", "日期", "日付", "날짜", "التاريخ", "تاريخ"]

    private var localizedStatusPresets: [String] {
        switch SealLanguage.current {
        case .english: return ["APPROVED", "APPROVED AS NOTED", "REVISE & RESUBMIT", "REJECTED"]
        case .german: return ["GENEHMIGT", "GEPRÜFT", "ZURÜCKGESTELLT", "ABGELEHNT"]
        case .french: return ["APPROUVÉ", "VU", "À CORRIGER", "REFUSÉ"]
        case .arabic: return ["معتمد", "معتمد مع ملاحظات", "للمراجعة", "مرفوض"]
        case .simplified: return ["已批准", "审核通过", "退回修改", "已驳回"]
        case .traditional: return ["已核准", "審核通過", "退回修改", "已駁回"]
        case .japanese: return ["承認済", "確認済", "要修正", "却下"]
        case .korean: return ["승인", "검토완료", "수정요청", "반려"]
        }
    }

    private var hasStatusRow: Bool {
        seal.tableRows?.contains(where: { row in
            let upper = row.label.uppercased()
            return Self.statusLabelKeywords.contains { upper.contains($0) }
        }) == true
    }

    private var showSerialControls: Bool {
        seal.dateBand == true || seal.textContents[.codeString] != nil || seal.autoIncrementSerial != nil
    }

    var body: some View {
        let canCarve = seal.textContents[.subTitle] == nil
            && seal.textContents[.dateString] == nil
            && (seal.tableRows?.isEmpty ?? true)
            && seal.leftLogoData == nil
            && seal.signatureLine != true
            && seal.textContents[.mainTitle] != nil
        VStack(alignment: .leading, spacing: 12) {
            SealEditorContainer(textContents: $seal.textContents) {
                VStack(alignment: .leading, spacing: 10) {
                    GeneralConfigView(
                        pickedColor: $seal.color,
                        strokeWidth: $seal.lineWidth,
                        strokeWidthChoose: .init(min: 0, max: 20, theStep: 1),
                        centerImageSide: .constant(0),
                        carvingStyle: canCarve ? Binding($seal.carvingStyle, default: .yang) : nil,
                        frameStyle: canCarve ? Binding($seal.frameStyle, default: .single) : nil,
                        distressed: Binding($seal.distressed, default: false),
                        distressedWear: Binding($seal.distressedWear, default: 0.6),
                        distressedScratch: Binding($seal.distressedScratch, default: 0.35),
                        distressedSmudge: Binding($seal.distressedSmudge, default: 0.4),
                        physicalWidthMm: $seal.physicalWidthMm,
                        physicalHeightMm: $seal.physicalHeightMm,
                        defaultPhysicalSizeMm: seal.defaultPhysicalSizeMm,
                        physicalAspectRatio: seal.widthAspectHeight,
                        physicalSizePresetsMm: [30, 40, 50, 60, 70, 80]
                    )

                    if canCarve {
                        Toggle("Organic stone frame".localized(), isOn: Binding(
                            get: { seal.organicFrame == true },
                            set: { enabled in
                                seal.organicFrame = enabled ? true : nil
                                if enabled { seal.carvingStyle = .yin }
                            }
                        ))
                        .font(.subheadline)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Art motif".localizedWithColon())
                                .font(.subheadline)
                            Picker("", selection: Binding($seal.artMotif, default: .none)) {
                                ForEach(SealArtMotif.allCases, id: \.self) { motif in
                                    Text(motif.title).tag(motif)
                                }
                            }
                            .pickerStyle(SegmentedPickerStyle())
                        }
                    }

                    if seal.tableRows == nil {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                PhotosPicker(selection: $pickedLogoItem, matching: .images) {
                                    Label("Choose Logo".localized(), systemImage: "photo.badge.plus")
                                        .font(.caption.weight(.medium))
                                }
                                Spacer()
                                if seal.leftLogoData != nil {
                                    Button("Remove Logo".localized()) {
                                        pickedLogoItem = nil
                                        seal.leftLogoData = nil
                                    }
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                }
                            }
                            if seal.leftLogoData != nil {
                                Toggle("Match ink color".localized(), isOn: Binding($seal.leftLogoTint, default: false))
                                    .font(.caption)
                                HStack {
                                    Text("Logo width".localizedWithColon())
                                        .font(.caption)
                                    Slider(
                                        value: Binding($seal.leftLogoWidthRatio, default: 0.26),
                                        in: 0.14...0.42,
                                        step: 0.02
                                    )
                                }
                            }
                        }
                        .padding(.top, 4)
                    }

                    if showSerialControls {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Button("Serial number +1".localized()) {
                                    incrementSerialInPlace()
                                }
                                .font(.caption.weight(.medium))
                                Spacer()
                                Toggle(
                                    "Auto-increment on PDF".localized(),
                                    isOn: Binding(
                                        get: { seal.autoIncrementSerial ?? false },
                                        set: { enabled in
                                            seal.autoIncrementSerial = enabled
                                            if enabled, (seal.textContents[.codeString]?.content.isEmpty ?? true) {
                                                let num = seal.serialNumber ?? 1
                                                let code = SealSerialHelper.format(
                                                    prefix: seal.serialPrefix ?? "NO. ",
                                                    number: num,
                                                    digits: seal.serialDigits ?? 4
                                                )
                                                seal.serialNumber = num
                                                if seal.textContents[.codeString] != nil {
                                                    seal.textContents[.codeString]?.content = code
                                                } else {
                                                    seal.textContents[.codeString] = TextConfig(
                                                        content: code,
                                                        font: .arial,
                                                        fontSize: 18,
                                                        fontSizeRange: .init(min: 10, max: 36, theStep: 1),
                                                        offset: 0,
                                                        offsetRange: .init(min: -30, max: 30, theStep: 1)
                                                    )
                                                }
                                            }
                                        }
                                    )
                                )
                                .font(.caption)
                            }
                        }
                        .padding(.top, 4)
                    }
                }
            }
            .task(id: pickedLogoItem) {
                guard let selectedItem = pickedLogoItem else { return }
                let maxPixelSize = Int((480 * UIWindow.activeDisplayScale).rounded())
                guard let data = try? await selectedItem.loadTransferable(type: Data.self) else { return }
                guard !Task.isCancelled, pickedLogoItem == selectedItem else { return }
                let resized = await Task.detached(priority: .userInitiated) {
                    Self.downscaleLogoData(from: data, maxPixelSize: maxPixelSize)
                }.value
                guard !Task.isCancelled, pickedLogoItem == selectedItem, let resized else { return }
                seal.leftLogoData = resized
                if seal.leftLogoWidthRatio == nil {
                    seal.leftLogoWidthRatio = 0.26
                }
            }

            if SealLanguage.current == .arabic || seal.textContents.values.contains(where: { $0.containsArabic }) {
                MENAQuickEditorSection(
                    textContents: $seal.textContents,
                    tableRows: $seal.tableRows,
                    showDateControls: seal.textContents[.dateString] != nil,
                    showArcControls: false,
                    insertTarget: .mainTitle
                )
            }

            if seal.tableRows != nil {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Table fields".localized())
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Button("Today".localized()) {
                            fillTodayIntoDateRows()
                        }
                        .font(.caption.weight(.medium))
                        Button("Add row".localized()) {
                            var rows = seal.tableRows ?? []
                            rows.append(SealTableRow(label: "FIELD", value: ""))
                            seal.tableRows = rows
                        }
                        .font(.caption.weight(.medium))
                    }

                    if hasStatusRow {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(localizedStatusPresets, id: \.self) { preset in
                                    Button(preset) {
                                        applyStatusPreset(preset)
                                    }
                                    .font(.caption2.weight(.semibold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.secondary.opacity(0.14))
                                    .cornerRadius(6)
                                }
                            }
                        }
                    }

                    ForEach(seal.tableRows?.indices ?? 0..<0, id: \.self) { index in
                        HStack(spacing: 6) {
                            TextField("", text: Binding(
                                get: {
                                    guard let rows = seal.tableRows, rows.indices.contains(index) else { return "" }
                                    return rows[index].label
                                },
                                set: {
                                    guard var rows = seal.tableRows, rows.indices.contains(index) else { return }
                                    rows[index].label = $0
                                    seal.tableRows = rows
                                }
                            ))
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .frame(width: 132)

                            TextField("", text: Binding(
                                get: {
                                    guard let rows = seal.tableRows, rows.indices.contains(index) else { return "" }
                                    return rows[index].value
                                },
                                set: {
                                    guard var rows = seal.tableRows, rows.indices.contains(index) else { return }
                                    rows[index].value = $0
                                    seal.tableRows = rows
                                }
                            ))
                            .textFieldStyle(RoundedBorderTextFieldStyle())

                            if (seal.tableRows?.count ?? 0) > 1 {
                                Button(action: {
                                    guard var rows = seal.tableRows, rows.indices.contains(index) else { return }
                                    rows.remove(at: index)
                                    seal.tableRows = rows
                                }) {
                                    Image(systemName: "minus.circle.fill")
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
                .padding(.top, 4)
            }
        }
    }

    private func fillTodayIntoDateRows() {
        guard var rows = seal.tableRows else { return }
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.calendar = Calendar(identifier: .gregorian)
        let now = Date()
        for idx in rows.indices {
            let upper = rows[idx].label.uppercased()
            guard Self.dateLabelKeywords.contains(where: { upper.contains($0) }) else { continue }
            if upper.contains("DATUM") || (rows[idx].value.contains(".") && rows[idx].value.range(of: #"^\d{4}\."#, options: .regularExpression) == nil) {
                df.dateFormat = "dd.MM.yyyy"
                rows[idx].value = df.string(from: now)
            } else if rows[idx].value.contains(".") {
                df.dateFormat = "yyyy.MM.dd"
                rows[idx].value = df.string(from: now)
            } else if rows[idx].value.contains("/") {
                df.dateFormat = "dd/MM/yyyy"
                rows[idx].value = df.string(from: now)
            } else {
                switch SealLanguage.current {
                case .german:
                    rows[idx].value = SealDateHelper.deDate(now)
                case .french:
                    rows[idx].value = SealDateHelper.frDate(now)
                case .english:
                    rows[idx].value = SealDateHelper.enDate(now)
                case .arabic:
                    rows[idx].value = SealDateHelper.arDate(now)
                default:
                    df.dateFormat = "yyyy-MM-dd"
                    rows[idx].value = df.string(from: now)
                }
            }
        }
        seal.tableRows = rows
    }

    private func applyStatusPreset(_ preset: String) {
        guard var rows = seal.tableRows else { return }
        for idx in rows.indices {
            let upper = rows[idx].label.uppercased()
            if Self.statusLabelKeywords.contains(where: { upper.contains($0) }) {
                rows[idx].value = preset
            }
        }
        seal.tableRows = rows
    }

    private func incrementSerialInPlace() {
        let nextNum = (seal.serialNumber ?? 0) + 1
        let current = seal.textContents[.codeString]?.content ?? ""
        let nextCode: String
        if let prefix = seal.serialPrefix,
           current.isEmpty || current.range(of: #"^\D*\d+\D*$"#, options: .regularExpression) != nil {
            nextCode = SealSerialHelper.format(prefix: prefix, number: nextNum, digits: seal.serialDigits ?? 4)
        } else {
            let base = current.isEmpty
                ? SealSerialHelper.format(prefix: seal.serialPrefix ?? "NO. ", number: 0, digits: seal.serialDigits ?? 4)
                : current
            nextCode = SealSerialHelper.increment(base)
        }
        seal.serialNumber = nextNum
        if seal.textContents[.codeString] != nil {
            seal.textContents[.codeString]?.content = nextCode
        } else {
            seal.textContents[.codeString] = TextConfig(
                content: nextCode,
                font: .arial,
                fontSize: 18,
                fontSizeRange: .init(min: 10, max: 36, theStep: 1),
                offset: 0,
                offsetRange: .init(min: -30, max: 30, theStep: 1)
            )
        }
    }

    private nonisolated static func downscaleLogoData(from data: Data, maxPixelSize: Int) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: max(64, maxPixelSize)
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return nil
        }
        return UIImage(cgImage: cgImage).pngData()
    }
}

struct RectSealEditor_Previews: PreviewProvider {
    @State static var seal = RectSeal.createDemo()

    static var previews: some View {
        VStack {
            RectSealView(seal: seal)
            RectSealEditor(seal: $seal)
            Spacer()
        }
    }
}

// Measure and draw the same attributed strings so spacing, fitting and export agree.
struct SealLettering: View {
    let title: TextConfig
    let layout: SealTextLayout
    let box: CGRect

    var body: some View {
        GeometryReader { _ in
            let lines = arrangedLines
            let hasMixedBilingualLines = lines.count > 1 && lines.contains(where: { $0.hasArabicCharacters }) && lines.contains(where: { !$0.hasArabicCharacters })
            let baseFontSize = title.fontSize
            let lineFontSizes: [CGFloat] = lines.map { line in
                if hasMixedBilingualLines && line.hasArabicCharacters && line.range(of: #"\p{Latin}"#, options: .regularExpression) == nil {
                    return baseFontSize * 1.18
                }
                return baseFontSize
            }
            let lineFonts = lineFontSizes.map { title.font.uifont.withSize($0) }
            let spacing = layout == .vertical ? title.wordSpace : (title.lineSpace ?? 0)
            let tracking = (layout == .vertical || title.containsArabic) ? 0 : title.wordSpace
            let displayLines = lines.map { $0.bidiIsolatedForArabic() }
            let widths = displayLines.enumerated().map { idx, line -> CGFloat in
                let isLineBold = (title.isBold == true) && title.font != .sealScript && (lines.count == 1 || idx == 0)
                let attr = SealScriptSupport.attributedString(for: line, pickedFont: title.font, size: lineFontSizes[idx], color: .black, kern: tracking)
                return attr.size().width * (isLineBold ? 1.08 : 1.0)
            }
            let height = lineFonts.reduce(0) { $0 + $1.lineHeight } + CGFloat(max(0, lines.count - 1)) * spacing
            let scale = min(1, max(0, box.width) / max(1, widths.max() ?? 0),
                            max(0, box.height - 2 * abs(title.offset)) / max(1, height))
            VStack(spacing: spacing) {
                ForEach(displayLines.indices, id: \.self) { index in
                    let isLineBold = (title.isBold == true) && title.font != .sealScript && (lines.count == 1 || index == 0)
                    resolvedLineText(displayLines[index], font: lineFonts[index], tracking: tracking, isBold: isLineBold)
                        .frame(height: lineFonts[index].lineHeight)
                }
            }
            .fixedSize()
            .scaleEffect(scale)
            .position(x: box.midX, y: box.midY + title.offset)
        }
    }

    private func resolvedLineText(_ line: String, font: UIFont, tracking: CGFloat, isBold: Bool = false) -> Text {
        guard title.font == .sealScript else {
            return Text(verbatim: line)
                .font(Font(font))
                .fontWeight(isBold ? .bold : .regular)
                .tracking(tracking)
        }
        var combined = Text(verbatim: "")
        for ch in line {
            let resolved = SealScriptSupport.resolve(ch, size: title.fontSize)
            combined = combined + Text(verbatim: resolved.display)
                .font(Font(resolved.font))
                .tracking(tracking)
        }
        return combined
    }

    private var arrangedLines: [String] {
        if title.content.contains("\n") {
            return title.content.components(separatedBy: "\n")
        }
        if title.prefersHorizontalFlow || layout == .horizontal { return [title.content] }
        let letters = Array(title.content)
        if layout == .vertical { return letters.map(String.init) }
        guard !letters.isEmpty else { return [] }
        let side = Int(ceil(sqrt(Double(letters.count))))
        if layout == .rows {
            return stride(from: 0, to: letters.count, by: side).map {
                String(letters[$0..<min($0 + side, letters.count)])
            }
        }
        // Japanese square seals read down each column, starting at the right.
        return (0..<side).map { row in
            String((0..<side).reversed().map { column in
                let index = column * side + row
                return index < letters.count ? letters[index] : Character("　")
            })
        }
    }
}
