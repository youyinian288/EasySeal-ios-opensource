import os
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

struct SealImportView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var manager: ESDataManager
    @State private var photo: PhotosPickerItem?
    @State private var fileLoadURL: URL?
    @State private var showFiles = false
    @State private var isLoading = false
    @State private var isSaving = false
    @State private var source: CGImage?
    @State private var result: CGImage?
    @State private var selection: CGRect?
    @State private var dragSelection: CGRect?
    @State private var isCropping = false
    @State private var removeBackground = true
    @State private var colorMode: SealImageExtraction.ColorMode = .original
    @State private var inkDensity: Double = 0.5
    @State private var mattingCache: SealImageExtraction.MattingCache?
    @State private var finishedMattingRequest: MattingRequest?
    @State private var finishedRenderRequest: RenderRequest?
    @State private var error: ImportError?

    private enum ImportError: String, Identifiable {
        case image = "The image could not be opened."
        case save = "The seal could not be saved."

        var id: String { rawValue }
    }

    private struct MattingRequest: Equatable {
        let source: CGImage
        let selection: CGRect?
        let removeBackground: Bool

        static func == (lhs: MattingRequest, rhs: MattingRequest) -> Bool {
            lhs.source === rhs.source && lhs.selection == rhs.selection &&
                lhs.removeBackground == rhs.removeBackground
        }
    }

    private struct RenderRequest: Equatable {
        let cacheID: UUID
        let colorMode: SealImageExtraction.ColorMode
        let alphaGamma: Float
    }

    private var mattingRequest: MattingRequest? {
        source.map { MattingRequest(source: $0, selection: selection, removeBackground: removeBackground) }
    }

    private var alphaGamma: Float {
        if inkDensity >= 0.5 {
            return Float(1.0 - (inkDensity - 0.5) * 1.1)
        }
        return Float(1.0 + (0.5 - inkDensity) * 1.3)
    }

    private var renderRequest: RenderRequest? {
        guard removeBackground,
              let mattingCache,
              mattingRequest == finishedMattingRequest else {
            return nil
        }
        return RenderRequest(cacheID: mattingCache.id, colorMode: colorMode, alphaGamma: alphaGamma)
    }

    private var isProcessing: Bool {
        if mattingRequest != finishedMattingRequest {
            return true
        }
        if let renderRequest, renderRequest != finishedRenderRequest {
            return true
        }
        return false
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    HStack(spacing: 16) {
                        PhotosPicker(selection: $photo, matching: .images) {
                            Label("Choose Photo".localized(), systemImage: "photo")
                        }
                        Button {
                            showFiles = true
                        } label: {
                            Label("Choose Image File".localized(), systemImage: "folder")
                        }
                    }
                    .disabled(isLoading || isSaving)

                    if isLoading {
                        ProgressView()
                    } else if let source {
                        Group {
                            Toggle("Remove background".localized(), isOn: $removeBackground)
                            HStack {
                                Button(isCropping ? "Done".commonLocalize() : "Crop".localized()) {
                                    isCropping.toggle()
                                }
                                Spacer()
                                if isCropping && selection != nil {
                                    Button("Reset".localized()) { selection = nil }
                                }
                            }

                            if isCropping {
                                Text("Drag a rectangle around the seal.".localized())
                                    .font(.footnote)
                                cropPreview(source)
                                    .frame(height: 275)
                            } else {
                                preview
                                    .frame(height: 275)
                                if removeBackground {
                                    extractionControls
                                }
                            }
                        }
                        .disabled(isSaving)
                        .allowsHitTesting(!isSaving)
                    }
                }
                .padding()
            }
            .navigationTitle("Import Seal".localized())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel".commonLocalize()) { dismiss() }
                        .disabled(isSaving)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save".localized(), action: save)
                        .disabled(result == nil || isLoading || isProcessing || isCropping || isSaving)
                }
            }
            .fileImporter(isPresented: $showFiles, allowedContentTypes: [.image]) { outcome in
                guard case let .success(url) = outcome else {
                    if case .failure = outcome { error = .image }
                    return
                }
                fileLoadURL = url
            }
            .task(id: fileLoadURL) {
                guard let url = fileLoadURL else { return }
                beginLoading()
                var completed = false
                defer {
                    if !completed, self.fileLoadURL == url {
                        isLoading = false
                        self.fileLoadURL = nil
                    }
                }
                let image = await Task.detached(priority: .userInitiated) {
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    return (try? Data(contentsOf: url, options: .mappedIfSafe))
                        .flatMap(SealImageExtraction.decode)
                }.value
                guard !Task.isCancelled, self.fileLoadURL == url else { return }
                completed = true
                finishLoading(image)
                self.fileLoadURL = nil
            }
            .task(id: photo) {
                guard let selectedPhoto = photo else { return }
                beginLoading()
                var completed = false
                defer {
                    if !completed, self.photo == selectedPhoto {
                        isLoading = false
                        self.photo = nil
                    }
                }
                let data = try? await selectedPhoto.loadTransferable(type: Data.self)
                let image = await Task.detached(priority: .userInitiated) {
                    data.flatMap(SealImageExtraction.decode)
                }.value
                guard !Task.isCancelled, self.photo == selectedPhoto else { return }
                completed = true
                finishLoading(image)
                self.photo = nil
            }
            .task(id: mattingRequest) {
                guard let request = mattingRequest else { return }
                if !request.removeBackground {
                    let directImage: CGImage?
                    if let selection = request.selection {
                        directImage = SealImageExtraction.crop(request.source, to: selection)
                    } else {
                        directImage = request.source
                    }
                    guard !Task.isCancelled, request == mattingRequest else { return }
                    mattingCache = nil
                    finishedRenderRequest = nil
                    result = directImage
                    finishedMattingRequest = request
                    return
                }

                let cancelState = OSAllocatedUnfairLock(initialState: false)
                let processing = Task.detached(priority: .userInitiated) { () -> SealImageExtraction.MattingCache? in
                    let image: CGImage
                    if let selection = request.selection {
                        guard let cropped = SealImageExtraction.crop(request.source, to: selection) else {
                            return nil
                        }
                        image = cropped
                    } else {
                        image = request.source
                    }
                    return SealImageExtraction.prepareMatting(
                        from: image,
                        automaticallyFrame: request.selection == nil,
                        isCancelled: { cancelState.withLock { $0 } }
                    )
                }
                let cache = await withTaskCancellationHandler {
                    await processing.value
                } onCancel: {
                    cancelState.withLock { $0 = true }
                    processing.cancel()
                }
                guard !Task.isCancelled, request == mattingRequest else { return }
                mattingCache = cache
                if cache == nil {
                    result = nil
                    finishedRenderRequest = nil
                }
                finishedMattingRequest = request
            }
            .task(id: renderRequest) {
                guard let request = renderRequest, let cache = mattingCache else { return }
                let options = SealImageExtraction.ExtractionOptions(
                    colorMode: request.colorMode,
                    alphaGamma: request.alphaGamma
                )
                let cancelState = OSAllocatedUnfairLock(initialState: false)
                let rendering = Task.detached(priority: .userInitiated) {
                    SealImageExtraction.render(
                        from: cache,
                        options: options,
                        isCancelled: { cancelState.withLock { $0 } }
                    )
                }
                let rendered = await withTaskCancellationHandler {
                    await rendering.value
                } onCancel: {
                    cancelState.withLock { $0 = true }
                    rendering.cancel()
                }
                guard !Task.isCancelled, request == renderRequest else { return }
                result = rendered
                finishedRenderRequest = request
            }
            .alert(item: $error) { error in
                Alert(title: Text("Import failed".localized()),
                      message: Text(error.rawValue.localized()),
                      dismissButton: .default(Text("OK".commonLocalize())))
            }
        }
        .interactiveDismissDisabled(isSaving)
    }

    private var extractionControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Ink color".localized())
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        colorChip(title: "Original".localized(), mode: .original, swatch: nil)
                        colorChip(
                            title: "Red".localized(),
                            mode: .sealRed,
                            swatch: Color(red: 205 / 255, green: 38 / 255, blue: 38 / 255)
                        )
                        colorChip(
                            title: "Blue".localized(),
                            mode: .sealBlue,
                            swatch: Color(red: 23 / 255, green: 61 / 255, blue: 143 / 255)
                        )
                        colorChip(
                            title: "Black".localized(),
                            mode: .sealBlack,
                            swatch: Color(red: 28 / 255, green: 28 / 255, blue: 32 / 255)
                        )
                    }
                }
            }

            HStack(spacing: 12) {
                Text("Ink density".localized())
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Slider(value: $inkDensity, in: 0.0...1.0, step: 0.05)
            }
        }
        .padding(12)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func colorChip(
        title: String,
        mode: SealImageExtraction.ColorMode,
        swatch: Color?
    ) -> some View {
        let isSelected = colorMode == mode
        return Button {
            colorMode = mode
        } label: {
            HStack(spacing: 6) {
                if let swatch {
                    Circle()
                        .fill(swatch)
                        .frame(width: 12, height: 12)
                } else {
                    Circle()
                        .fill(
                            AngularGradient(
                                colors: [.red, .orange, .blue, .purple, .red],
                                center: .center
                            )
                        )
                        .frame(width: 12, height: 12)
                }
                Text(title)
                    .font(.subheadline)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(isSelected ? Color.accentColor.opacity(0.15) : Color(.tertiarySystemBackground))
            .foregroundStyle(isSelected ? Color.accentColor : Color.primary)
            .overlay(
                Capsule()
                    .stroke(isSelected ? Color.accentColor : Color.secondary.opacity(0.25), lineWidth: 1)
            )
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private var preview: some View {
        ZStack {
            Canvas { context, size in
                let tile: CGFloat = 12
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(white: 0.94)))
                for row in 0..<Int(ceil(size.height / tile)) {
                    for column in 0..<Int(ceil(size.width / tile)) where (row + column).isMultiple(of: 2) {
                        let rect = CGRect(x: CGFloat(column) * tile, y: CGFloat(row) * tile, width: tile, height: tile)
                        context.fill(Path(rect), with: .color(Color(white: 0.84)))
                    }
                }
            }
            if isProcessing {
                ProgressView()
            } else if let result {
                Image(decorative: result, scale: 1)
                    .resizable()
                    .scaledToFit()
                    .accessibilityLabel("Seal Preview".localized())
            } else {
                Text("No seal or signature found. Try cropping or turn off background removal.".localized())
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.black)
                    .padding()
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func cropPreview(_ image: CGImage) -> some View {
        GeometryReader { proxy in
            let scale = min(proxy.size.width / CGFloat(image.width), proxy.size.height / CGFloat(image.height))
            let size = CGSize(width: CGFloat(image.width) * scale, height: CGFloat(image.height) * scale)
            Image(image, scale: 1, label: Text("Seal Preview".localized()))
                .resizable()
                .frame(width: size.width, height: size.height)
                .accessibilityIdentifier("SealCropImage")
                .overlay {
                    if let rect = dragSelection ?? selection {
                        Rectangle()
                            .strokeBorder(.white, style: StrokeStyle(lineWidth: 2, dash: [5, 3]))
                            .shadow(color: .black, radius: 1)
                            .frame(width: rect.width * size.width, height: rect.height * size.height)
                            .position(x: rect.midX * size.width, y: rect.midY * size.height)
                    }
                }
                .highPriorityGesture(DragGesture(minimumDistance: 6)
                    .onChanged { value in
                        dragSelection = normalizedRect(from: value, size: size)
                    }
                    .onEnded { value in
                        let rect = normalizedRect(from: value, size: size)
                        if rect.width * size.width >= 6 && rect.height * size.height >= 6 {
                            selection = rect
                        }
                        dragSelection = nil
                    })
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func normalizedRect(from value: DragGesture.Value, size: CGSize) -> CGRect {
        let imageBounds = CGRect(origin: .zero, size: size)
        let rect = CGRect(x: min(value.startLocation.x, value.location.x),
                          y: min(value.startLocation.y, value.location.y),
                          width: abs(value.translation.width), height: abs(value.translation.height))
            .intersection(imageBounds)
        guard !rect.isNull, size.width > 0, size.height > 0 else { return .zero }
        return CGRect(x: rect.minX / size.width, y: rect.minY / size.height,
                      width: rect.width / size.width, height: rect.height / size.height)
    }

    private func beginLoading() {
        isLoading = true
        source = nil
        result = nil
        mattingCache = nil
        finishedMattingRequest = nil
        finishedRenderRequest = nil
        selection = nil
        dragSelection = nil
        isCropping = false
        colorMode = .original
        inkDensity = 0.5
    }

    private func finishLoading(_ image: CGImage?) {
        isLoading = false
        source = image
        guard let image else {
            error = .image
            return
        }
        removeBackground = !SealImageExtraction.hasMeaningfulTransparency(image)
    }

    private func save() {
        guard !isProcessing, !isSaving, let result else { return }
        isSaving = true
        manager.saveImportedSeal(UIImage(cgImage: result)) { outcome in
            isSaving = false
            switch outcome {
            case .success:
                dismiss()
            case .failure:
                self.error = .save
            }
        }
    }
}
