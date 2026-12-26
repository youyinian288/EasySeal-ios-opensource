//
//  GeneralConfigView.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import SwiftUI
import UniformTypeIdentifiers

struct GeneralConfigView: View {
    @Binding var pickedColor: PickedColor
    @Binding var strokeWidth: CGFloat
    let strokeWidthChoose: ClosedRangeChoose<CGFloat>
    
    @Binding var centerImageSide: CGFloat
    var centerImageSideChoose: (ClosedRangeChoose<CGFloat>)? = nil
    var centerImage: Binding<ImageConfig>? = nil
    var carvingStyle: Binding<SealCarvingStyle>? = nil
    var frameStyle: Binding<SealFrameStyle>? = nil
    var distressed: Binding<Bool>? = nil
    var distressedIntensity: Binding<CGFloat>? = nil
    var distressedWear: Binding<CGFloat>? = nil
    var distressedScratch: Binding<CGFloat>? = nil
    var distressedSmudge: Binding<CGFloat>? = nil
    var tiltAngle: Binding<CGFloat>? = nil
    var outlineText: Binding<Bool>? = nil
    var physicalWidthMm: Binding<CGFloat?>? = nil
    var physicalHeightMm: Binding<CGFloat?>? = nil
    var defaultPhysicalSizeMm: (width: CGFloat, height: CGFloat) = (42, 42)
    var physicalAspectRatio: CGFloat = 1.0
    var physicalSizePresetsMm: [CGFloat] = [18, 20, 30, 38, 40, 42, 45, 50]

    @State private var showLogoPicker = false
    @State private var showLogoFilePicker = false
    @State private var pickedLogoUIImage: UIImage? = nil

    private var effectiveCenterImageSideChoose: ClosedRangeChoose<CGFloat>? {
        if let centerImage = centerImage {
            return centerImage.wrappedValue.image == .none ? nil : .init(min: 20, max: 120, theStep: 1)
        }
        return centerImageSideChoose
    }
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Color".localizedWithColon())
                Spacer()
                ColorPicker(pickedColor: $pickedColor)
            }

            if let physicalWidthMm = physicalWidthMm, let physicalHeightMm = physicalHeightMm {
                let safeAspect = max(0.2, min(5.0, physicalAspectRatio))
                let currentW: CGFloat = {
                    if let w = physicalWidthMm.wrappedValue, w > 0 { return w }
                    return defaultPhysicalSizeMm.width
                }()
                let currentH: CGFloat = {
                    if let h = physicalHeightMm.wrappedValue, h > 0 { return h }
                    return max(5, (currentW / safeAspect * 10).rounded() / 10)
                }()
                let updatePhysicalWidth: (CGFloat) -> Void = { newW in
                    let clampedW = max(10, min(120, (newW * 10).rounded() / 10))
                    let computedH = max(5, min(120, (clampedW / safeAspect * 10).rounded() / 10))
                    physicalWidthMm.wrappedValue = clampedW
                    physicalHeightMm.wrappedValue = computedH
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Text("Seal size".localizedWithColon())
                        Spacer()
                        Text("\(RoundSeal.formatMmValue(currentW)) × \(RoundSeal.formatMmValue(currentH)) mm")
                            .font(.caption.monospacedDigit().weight(.semibold))
                            .foregroundColor(.accentColor)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.accentColor.opacity(0.12))
                            .cornerRadius(6)
                        Button(action: { updatePhysicalWidth(currentW - 1) }) {
                            Image(systemName: "minus.circle")
                                .font(.body)
                        }
                        .disabled(currentW <= 10)
                        Button(action: { updatePhysicalWidth(currentW + 1) }) {
                            Image(systemName: "plus.circle")
                                .font(.body)
                        }
                        .disabled(currentW >= 120)
                    }

                    Slider(
                        value: Binding(
                            get: { max(10, min(120, currentW)) },
                            set: { updatePhysicalWidth($0) }
                        ),
                        in: 10...120,
                        step: 0.5,
                        minimumValueLabel: Text("10").font(.caption2).foregroundColor(.secondary),
                        maximumValueLabel: Text("120").font(.caption2).foregroundColor(.secondary)
                    ) {
                        EmptyView()
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(physicalSizePresetsMm, id: \.self) { presetMm in
                                let isSelected = abs(currentW - presetMm) < 0.25
                                Button(action: { updatePhysicalWidth(presetMm) }) {
                                    Text("\(RoundSeal.formatMmValue(presetMm)) mm")
                                        .font(.caption.monospacedDigit().weight(.medium))
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 5)
                                        .background(isSelected ? Color.accentColor : Color.secondary.opacity(0.14))
                                        .foregroundColor(isSelected ? Color(UIColor.systemBackground) : .primary)
                                        .cornerRadius(7)
                                }
                            }
                        }
                    }
                }
            }
            
            HStack {
                Text("Border Width".localizedWithColon())
                Spacer()
                Slider(value: $strokeWidth,in: strokeWidthChoose.range,step: strokeWidthChoose.step,minimumValueLabel: Text("\( strokeWidthChoose.range.lowerBound,specifier:"%g")"),maximumValueLabel: Text("\(strokeWidthChoose.range.upperBound,specifier:"%g")")) {
                    EmptyView()
                }
            }

            if let centerImage = centerImage {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Center icon".localizedWithColon())
                        .font(.subheadline)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(PickedImage.editorChoices, id: \.self) { choice in
                                let selected = centerImage.wrappedValue.image == choice
                                Button(action: {
                                    var cfg = centerImage.wrappedValue
                                    cfg.image = choice
                                    if choice != .none && cfg.side < 20 {
                                        cfg.side = 50
                                    }
                                    centerImage.wrappedValue = cfg
                                    if choice == .custom && cfg.customImageData == nil {
                                        showLogoPicker = true
                                    }
                                }) {
                                    HStack(spacing: 4) {
                                        if let sym = choice.image {
                                            sym.font(.caption2)
                                        }
                                        Text(verbatim: choice.title)
                                            .font(.caption.weight(.medium))
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(selected ? Color.accentColor : Color.secondary.opacity(0.14))
                                    .foregroundColor(selected ? Color(UIColor.systemBackground) : .primary)
                                    .cornerRadius(8)
                                }
                            }
                        }
                    }

                    if centerImage.wrappedValue.image == .custom {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 8) {
                                if let preview = centerImage.wrappedValue.renderedCustomUIImage(tintedWith: pickedColor.uiColor) {
                                    Image(uiImage: preview)
                                        .resizable()
                                        .renderingMode(.original)
                                        .scaledToFit()
                                        .frame(width: 32, height: 32)
                                        .clipShape(centerImage.wrappedValue.circularCrop == true ? AnyShape(Circle()) : AnyShape(Rectangle()))
                                        .padding(2)
                                        .background(Color.secondary.opacity(0.1))
                                        .cornerRadius(6)
                                }

                                Button(action: { showLogoPicker = true }) {
                                    Label(
                                        centerImage.wrappedValue.customImageData == nil
                                            ? "Choose Logo".localized()
                                            : "Change Logo".localized(),
                                        systemImage: "photo.on.rectangle"
                                    )
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 6)
                                    .background(Color.accentColor.opacity(0.14))
                                    .foregroundColor(.accentColor)
                                    .cornerRadius(8)
                                }

                                Button(action: { showLogoFilePicker = true }) {
                                    Label("Import Logo File".localized(), systemImage: "folder")
                                        .font(.caption.weight(.medium))
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 6)
                                        .background(Color.secondary.opacity(0.14))
                                        .foregroundColor(.primary)
                                        .cornerRadius(8)
                                }
                            }

                            HStack(spacing: 12) {
                                Toggle(
                                    "Match seal color".localized(),
                                    isOn: Binding(
                                        get: { centerImage.wrappedValue.tintWithSealColor ?? true },
                                        set: { newValue in
                                            var cfg = centerImage.wrappedValue
                                            cfg.tintWithSealColor = newValue
                                            centerImage.wrappedValue = cfg
                                        }
                                    )
                                )
                                .font(.caption)

                                Toggle(
                                    "Circular crop".localized(),
                                    isOn: Binding(
                                        get: { centerImage.wrappedValue.circularCrop ?? false },
                                        set: { newValue in
                                            var cfg = centerImage.wrappedValue
                                            cfg.circularCrop = newValue
                                            centerImage.wrappedValue = cfg
                                        }
                                    )
                                )
                                .font(.caption)
                            }

                            if (centerImage.wrappedValue.tintWithSealColor ?? true) && centerImage.wrappedValue.customImageData != nil {
                                HStack {
                                    Text("Logo threshold".localizedWithColon())
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Slider(
                                        value: Binding(
                                            get: { centerImage.wrappedValue.whiteThreshold ?? 0.85 },
                                            set: { newValue in
                                                var cfg = centerImage.wrappedValue
                                                cfg.whiteThreshold = newValue
                                                centerImage.wrappedValue = cfg
                                            }
                                        ),
                                        in: 0.48...0.96,
                                        step: 0.02
                                    )
                                }
                            }
                        }
                        .padding(8)
                        .background(Color.secondary.opacity(0.08))
                        .cornerRadius(8)
                    }
                }
                .sheet(isPresented: $showLogoPicker) {
                    ImagePicker(image: $pickedLogoUIImage)
                }
                .sheet(isPresented: $showLogoFilePicker) {
                    DocumentPicker(
                        contentTypes: [.image, .png, .jpeg],
                        callback: { url in
                            guard let url, let img = SealLogoProcessor.loadUIImage(from: url) else { return }
                            pickedLogoUIImage = img
                        },
                        onDismiss: { showLogoFilePicker = false }
                    )
                }
                .onChange(of: pickedLogoUIImage) { _, newImage in
                    guard let newImage,
                          let data = SealLogoProcessor.normalizedPNGData(from: newImage) else {
                        return
                    }
                    var cfg = centerImage.wrappedValue
                    cfg.image = .custom
                    cfg.customImageData = data
                    if cfg.side < 20 {
                        cfg.side = 56
                    }
                    if cfg.tintWithSealColor == nil {
                        cfg.tintWithSealColor = true
                    }
                    centerImage.wrappedValue = cfg
                    pickedLogoUIImage = nil
                }
            }
            
            if let sideChoose = effectiveCenterImageSideChoose {
                HStack {
                    Text("Icon size".localizedWithColon())
                    Spacer()
                    Slider(value: $centerImageSide,in: sideChoose.range,step: sideChoose.step,minimumValueLabel: Text("\( sideChoose.range.lowerBound,specifier:"%g")"),maximumValueLabel: Text("\(sideChoose.range.upperBound,specifier:"%g")")) {
                        EmptyView()
                    }
                }
            }

            if let carvingStyle = carvingStyle {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Carving style".localizedWithColon())
                    Picker("", selection: carvingStyle) {
                        ForEach(SealCarvingStyle.allCases, id: \.self) { style in
                            Text(style.title).tag(style)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }
            }

            if let frameStyle = frameStyle {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Frame style".localizedWithColon())
                    Picker("", selection: frameStyle) {
                        ForEach(SealFrameStyle.allCases, id: \.self) { style in
                            Text(style.title).tag(style)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }
            }

            if let outlineText = outlineText {
                Toggle("Outline text".localized(), isOn: outlineText)
            }

            if let distressed = distressed {
                Toggle("Distressed ink".localized(), isOn: distressed)
                if distressed.wrappedValue {
                    if let wear = distressedWear, let scratch = distressedScratch, let smudge = distressedSmudge {
                        VStack(spacing: 6) {
                            HStack {
                                Text("Distressed wear".localizedWithColon())
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .frame(width: 58, alignment: .leading)
                                Slider(value: wear, in: 0.0...1.0, step: 0.05)
                                Text("\(Int(round(wear.wrappedValue * 100)))%")
                                    .font(.caption.monospacedDigit())
                                    .foregroundColor(.secondary)
                                    .frame(width: 36, alignment: .trailing)
                            }
                            HStack {
                                Text("Distressed scratch".localizedWithColon())
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .frame(width: 58, alignment: .leading)
                                Slider(value: scratch, in: 0.0...1.0, step: 0.05)
                                Text("\(Int(round(scratch.wrappedValue * 100)))%")
                                    .font(.caption.monospacedDigit())
                                    .foregroundColor(.secondary)
                                    .frame(width: 36, alignment: .trailing)
                            }
                            HStack {
                                Text("Distressed smudge".localizedWithColon())
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .frame(width: 58, alignment: .leading)
                                Slider(value: smudge, in: 0.0...1.0, step: 0.05)
                                Text("\(Int(round(smudge.wrappedValue * 100)))%")
                                    .font(.caption.monospacedDigit())
                                    .foregroundColor(.secondary)
                                    .frame(width: 36, alignment: .trailing)
                            }
                        }
                        .padding(8)
                        .background(Color.secondary.opacity(0.06))
                        .cornerRadius(8)
                    } else if let intensity = distressedIntensity {
                        HStack {
                            Text("Distressed intensity".localizedWithColon())
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Slider(value: intensity, in: 0.15...1.0, step: 0.05)
                            Text("\(Int(round(intensity.wrappedValue * 100)))%")
                                .font(.caption.monospacedDigit())
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }

            if let tiltAngle = tiltAngle {
                HStack {
                    Text("Stamp tilt".localizedWithColon())
                    Slider(value: tiltAngle, in: -25...25, step: 1)
                    Text("\(Int(round(tiltAngle.wrappedValue)))°")
                        .font(.caption.monospacedDigit())
                        .frame(width: 34, alignment: .trailing)
                    if abs(tiltAngle.wrappedValue) > 0.5 {
                        Button("0°") {
                            tiltAngle.wrappedValue = 0
                        }
                        .font(.caption2.weight(.medium))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Color.secondary.opacity(0.15))
                        .cornerRadius(4)
                    }
                }
            }
            
        }
    }
}

struct GeneralConfigView_Previews: PreviewProvider {
    @State static var pickedColor: PickedColor = .red
    @State static var strokeWidth: CGFloat = 2
    @State static var centerImageSide: CGFloat = 50
    static var previews: some View {
        GeneralConfigView(pickedColor: $pickedColor,strokeWidth: $strokeWidth,strokeWidthChoose: .init(min: 0, max: 20, theStep: 1),centerImageSide: $centerImageSide,centerImageSideChoose: .init(min: 0, max: 50, theStep: 1))
    }
}
