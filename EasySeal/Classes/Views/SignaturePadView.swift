//
//  SignaturePadView.swift
//  EasySeal
//
//  手写签名：PencilKit 画板，手指或 Apple Pencil 均可书写，
//  完成后导出透明底的签名图片，交给调用方作为印章贴到 PDF 上。
//

import SwiftUI
import PencilKit
import PhotosUI

struct SignaturePadView: View {
    /// 返回透明底签名图片；取消时返回 nil
    var onFinish: (UIImage?) -> Void
    /// 可选：显示“保存到签名库”开关，勾选时自动持久化到 SignatureStore
    var offerSaveToLibrary: Bool = false

    private struct InkColor: Identifiable {
        let id: String
        let color: UIColor
    }

    // 使用固定色值（非动态色），避免深色模式下 PencilKit 自动反色
    private let inkColors: [InkColor] = [
        InkColor(id: "black", color: UIColor(red: 0.08, green: 0.08, blue: 0.08, alpha: 1)),
        InkColor(id: "blue", color: UIColor(red: 0.05, green: 0.22, blue: 0.62, alpha: 1)),
        InkColor(id: "red", color: UIColor(red: 0.74, green: 0.13, blue: 0.11, alpha: 1)),
    ]

    @StateObject private var model = SignaturePadModel()
    @State private var selectedColorID = "black"
    @State private var lineWidth: CGFloat = 4
    @State private var saveToLibrary = true

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                Text("Sign inside the box with your finger or Apple Pencil.".localized())
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ZStack(alignment: .bottomLeading) {
                    PencilCanvas(model: model, tool: currentTool)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary.opacity(0.35)))
                    // 签名基线，仅作书写参考，不会导出
                    Rectangle()
                        .fill(Color.secondary.opacity(0.25))
                        .frame(height: 1)
                        .padding(.horizontal, 24)
                        .padding(.bottom, 48)
                        .allowsHitTesting(false)
                }
                .frame(maxWidth: .infinity)
                .aspectRatio(2, contentMode: .fit)
                .environment(\.colorScheme, .light)

                HStack(spacing: 14) {
                    ForEach(inkColors) { ink in
                        Button(action: { selectedColorID = ink.id }) {
                            Circle()
                                .fill(Color(ink.color))
                                .frame(width: 28, height: 28)
                                .overlay(Circle().stroke(Color.accentColor, lineWidth: selectedColorID == ink.id ? 3 : 0).padding(-4))
                        }
                        .accessibility(label: Text(ink.id.capitalized.localized()))
                    }
                    Spacer()
                    Button(action: { lineWidth = lineWidth == 4 ? 7 : 4 }) {
                        Image(systemName: lineWidth == 4 ? "scribble" : "scribble.variable")
                            .frame(width: 44, height: 44)
                    }
                    .accessibility(label: Text("Stroke width".localized()))
                    Button(action: { model.canvas.undoManager?.undo() }) {
                        Image(systemName: "arrow.uturn.backward").frame(width: 44, height: 44)
                    }
                    .disabled(!model.hasStrokes)
                    .accessibility(label: Text("Undo".localized()))
                    Button(action: model.clear) {
                        Image(systemName: "trash").frame(width: 44, height: 44)
                    }
                    .disabled(!model.hasStrokes)
                    .accessibility(label: Text("Clear".localized()))
                }

                if offerSaveToLibrary {
                    Toggle("Save to library".localized(), isOn: $saveToLibrary)
                        .padding(.top, 4)
                }

                Spacer()
            }
            .padding()
            .navigationBarTitle(Text("SignaturePad.title".localized()), displayMode: .inline)
            .navigationBarItems(
                leading: Button("Cancel".commonLocalize()) { onFinish(nil) },
                trailing: Button("Done".localized()) {
                    let img = model.exportImage()
                    if offerSaveToLibrary && saveToLibrary, let img {
                        _ = SignatureStore.shared.save(image: img)
                    }
                    onFinish(img)
                }
                    .font(.body.weight(.semibold))
                    .disabled(!model.hasStrokes)
                    .accessibility(identifier: "SignatureDone")
            )
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var currentTool: PKInkingTool {
        let color = inkColors.first { $0.id == selectedColorID }?.color ?? inkColors[0].color
        return PKInkingTool(.pen, color: color, width: lineWidth)
    }
}

final class SignaturePadModel: NSObject, ObservableObject, PKCanvasViewDelegate {
    let canvas = PKCanvasView()
    @Published private(set) var hasStrokes = false

    override init() {
        super.init()
        canvas.delegate = self
        canvas.drawingPolicy = .anyInput
        canvas.backgroundColor = .white
        canvas.isOpaque = true
        canvas.overrideUserInterfaceStyle = .light
    }

    func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
        hasStrokes = !canvasView.drawing.strokes.isEmpty
    }

    func clear() {
        canvas.drawing = PKDrawing()
        hasStrokes = false
    }

    /// 导出透明底、紧贴笔迹的签名图片
    func exportImage() -> UIImage? {
        let drawing = canvas.drawing
        guard !drawing.strokes.isEmpty, !drawing.bounds.isEmpty else { return nil }
        let rect = drawing.bounds.insetBy(dx: -6, dy: -6)
        var image: UIImage?
        // 以浅色外观渲染，确保深色模式下导出的笔迹颜色不被反转
        UITraitCollection(userInterfaceStyle: .light).performAsCurrent {
            image = drawing.image(from: rect, scale: 3)
        }
        return image
    }
}

private struct PencilCanvas: UIViewRepresentable {
    @ObservedObject var model: SignaturePadModel
    var tool: PKInkingTool

    func makeUIView(context: Context) -> PKCanvasView {
        model.canvas.tool = tool
        return model.canvas
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        uiView.tool = tool
    }
}

// MARK: - Saved Signature Library Store & Views

struct SignatureItem: Identifiable, Codable, Equatable {
    let id: String
    var name: String
    let fileName: String
    let createdAt: Date

    var fileURL: URL {
        SignatureStore.folder.appendingPathComponent(fileName)
    }

    var uiImage: UIImage? {
        UIImage(contentsOfFile: fileURL.path)
    }
}

final class SignatureStore: ObservableObject {
    static let shared = SignatureStore()

    @Published private(set) var items: [SignatureItem] = []

    static var folder: URL {
        let dir = ESDataManager.Config.dataFolder.appendingPathComponent("Signatures")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private static var indexURL: URL {
        folder.appendingPathComponent("signatures.json")
    }

    private init() {
        load()
    }

    func load() {
        guard let data = try? Data(contentsOf: Self.indexURL),
              let decoded = try? JSONDecoder().decode([SignatureItem].self, from: data) else {
            items = []
            return
        }
        items = decoded.filter { FileManager.default.fileExists(atPath: $0.fileURL.path) }
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(items) {
            try? data.write(to: Self.indexURL, options: .atomic)
        }
    }

    @discardableResult
    func save(image: UIImage, name: String? = nil) -> SignatureItem? {
        let trimmed = image.trimmedTransparentBorder()
        guard let data = trimmed.pngData() else { return nil }
        let id = UUID().uuidString
        let fileName = "sig-\(id).png"
        let dest = Self.folder.appendingPathComponent(fileName)
        do {
            try data.write(to: dest, options: .atomic)
        } catch {
            return nil
        }
        let defaultName = "\(DateFormatter.localizedString(from: Date(), dateStyle: .short, timeStyle: .short))"
        let finalName = (name?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 } ?? defaultName
        let item = SignatureItem(id: id, name: finalName, fileName: fileName, createdAt: Date())
        DispatchQueue.main.async {
            self.items.insert(item, at: 0)
            self.persist()
        }
        return item
    }

    func rename(_ item: SignatureItem, to newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let idx = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[idx].name = trimmed
        persist()
    }

    func delete(_ item: SignatureItem) {
        try? FileManager.default.removeItem(at: item.fileURL)
        items.removeAll { $0.id == item.id }
        persist()
    }
}

struct SignatureListView: View {
    @ObservedObject private var store = SignatureStore.shared
    @EnvironmentObject var manager: ESDataManager

    private enum ActiveSheet: Identifiable {
        case drawNew
        case detail(SignatureItem)
        case selectFileForSignature(SignatureItem)
        case signFile(PDFFileItem, UIImage)

        var id: String {
            switch self {
            case .drawNew: return "drawNew"
            case .detail(let item): return "detail-\(item.id)"
            case .selectFileForSignature(let item): return "select-\(item.id)"
            case .signFile(let file, _): return "sign-\(file.id)"
            }
        }
    }

    @State private var activeSheet: ActiveSheet?
    @State private var searchText = ""
    @State private var importPhotoItem: PhotosPickerItem?

    private let columns = [GridItem(.adaptive(minimum: 155, maximum: 240), spacing: 10)]

    private var filteredItems: [SignatureItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return store.items }
        return store.items.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    Button(action: { activeSheet = .drawNew }) {
                        HStack {
                            Image(systemName: "pencil.and.scribble")
                            Text("Create signature".localized())
                        }
                    }
                    .buttonStyle(RoundRectButtonStyle())

                    PhotosPicker(selection: $importPhotoItem, matching: .images) {
                        HStack {
                            Image(systemName: "photo.badge.plus")
                            Text("Import signature".localized())
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .padding(.horizontal, 12)
                        .foregroundColor(.white)
                        .background(Color(UIColor.appTintColor))
                        .cornerRadius(8)
                    }
                    .onChange(of: importPhotoItem) { _, picked in
                        guard let picked else { return }
                        Task {
                            if let data = try? await picked.loadTransferable(type: Data.self) {
                                let inkColor = UIColor(red: 0.08, green: 0.08, blue: 0.08, alpha: 1)
                                let processed = SealLogoProcessor.monochromeInkImage(
                                    from: data,
                                    color: inkColor,
                                    whiteThreshold: 0.80
                                ) ?? UIImage(data: data)
                                if let processed {
                                    _ = SignatureStore.shared.save(image: processed)
                                }
                            }
                            await MainActor.run { importPhotoItem = nil }
                        }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 10)
                .padding(.top, 10)

                if !store.items.isEmpty {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.secondary)
                        TextField("Search signatures".localized(), text: $searchText)
                            .textFieldStyle(.plain)
                        if !searchText.isEmpty {
                            Button(action: { searchText = "" }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(10)
                    .padding(.horizontal, 10)
                }

                if filteredItems.isEmpty {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "signature")
                            .font(.system(size: 44))
                            .foregroundColor(.secondary.opacity(0.6))
                        Text("No saved signatures".localized())
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(filteredItems) { item in
                                VStack(spacing: 6) {
                                    Button(action: { activeSheet = .detail(item) }) {
                                        VStack(spacing: 6) {
                                            ZStack {
                                                RoundedRectangle(cornerRadius: 10)
                                                    .fill(Color.white)
                                                if let img = item.uiImage {
                                                    Image(uiImage: img)
                                                        .resizable()
                                                        .scaledToFit()
                                                        .padding(14)
                                                }
                                            }
                                            .aspectRatio(1.45, contentMode: .fit)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 10)
                                                    .stroke(Color.secondary.opacity(0.18), lineWidth: 1)
                                            )

                                            Text(item.name)
                                                .font(.caption)
                                                .foregroundColor(.primary)
                                                .lineLimit(1)
                                        }
                                    }
                                    .buttonStyle(.plain)

                                    Button(action: {
                                        activeSheet = .selectFileForSignature(item)
                                    }) {
                                        Label("Quick stamp".localized(), systemImage: "doc.badge.plus")
                                            .font(.caption.weight(.semibold))
                                            .foregroundColor(.white)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 6)
                                            .background(Color(UIColor.appTintColor))
                                            .cornerRadius(7)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.bottom, 16)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color("PaperBackground").ignoresSafeArea())
            .navigationBarTitle(Text("Signatures".localized()), displayMode: .inline)
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .drawNew:
                    SignaturePadView { img in
                        activeSheet = nil
                        if let img {
                            _ = SignatureStore.shared.save(image: img)
                        }
                    }
                case .detail(let item):
                    SignatureDetailSheet(item: item) {
                        activeSheet = nil
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            activeSheet = .selectFileForSignature(item)
                        }
                    }
                case .selectFileForSignature(let item):
                    DocumentListView(forSelect: true) { file in
                        activeSheet = nil
                        if let file, let img = item.uiImage {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                activeSheet = .signFile(file, img)
                            }
                        }
                    }
                    .environmentObject(manager)
                    .accentColor(Color(UIColor.appTintColor))
                case .signFile(let file, let img):
                    FileSignView(
                        item: file,
                        seal: nil,
                        signatureImage: img,
                        onDismiss: { activeSheet = nil },
                        onSave: {
                            activeSheet = nil
                            NotificationCenter.default.post(name: .showDocumentsAfterSigning, object: nil)
                        }
                    )
                    .accentColor(Color(UIColor.appTintColor))
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

private struct SignatureDetailSheet: View {
    let item: SignatureItem
    let onStampPDF: () -> Void

    @Environment(\.presentationMode) private var presentationMode
    @State private var name: String
    @State private var showShare = false

    init(item: SignatureItem, onStampPDF: @escaping () -> Void) {
        self.item = item
        self.onStampPDF = onStampPDF
        _name = State(initialValue: item.name)
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color.white)
                    if let img = item.uiImage {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .padding(24)
                    }
                }
                .frame(maxWidth: .infinity)
                .aspectRatio(1.8, contentMode: .fit)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.secondary.opacity(0.2), lineWidth: 1))

                HStack {
                    TextField("Signatures".localized(), text: $name)
                        .textFieldStyle(.roundedBorder)
                        .onChange(of: name) { _, newValue in
                            SignatureStore.shared.rename(item, to: newValue)
                        }
                }

                Button(action: onStampPDF) {
                    Label("Add to document".localized(), systemImage: "doc.badge.plus")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color(UIColor.appTintColor))
                        .cornerRadius(10)
                }

                Button(action: { showShare = true }) {
                    Label("Export signature".localized(), systemImage: "square.and.arrow.up")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(Color(UIColor.secondarySystemGroupedBackground))
                        .cornerRadius(10)
                }
                .activity(isPresented: $showShare, items: [item.fileURL])

                Button(role: .destructive, action: {
                    SignatureStore.shared.delete(item)
                    presentationMode.wrappedValue.dismiss()
                }) {
                    Label("Delete".commonLocalize(), systemImage: "trash")
                        .font(.subheadline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }

                Spacer()
            }
            .padding()
            .background(Color("PaperBackground").ignoresSafeArea())
            .navigationBarTitle(Text("Signatures".localized()), displayMode: .inline)
            .navigationBarItems(leading: Button("Close".localized()) {
                presentationMode.wrappedValue.dismiss()
            })
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

/// Used when stamping a handwritten signature inside FileDetailView:
/// lets users reuse any saved signature in 1 tap or draw a new one (optionally saving to the library).
struct SignaturePickerSheet: View {
    var onSelect: (UIImage?) -> Void

    @ObservedObject private var store = SignatureStore.shared
    @State private var drawingNew = false

    private let columns = [GridItem(.adaptive(minimum: 140, maximum: 220), spacing: 10)]

    var body: some View {
        if store.items.isEmpty || drawingNew {
            SignaturePadView(onFinish: { img in
                onSelect(img)
            }, offerSaveToLibrary: true)
        } else {
            NavigationView {
                ScrollView {
                    VStack(spacing: 14) {
                        Button(action: { drawingNew = true }) {
                            Label("Draw new signature".localized(), systemImage: "pencil.and.scribble")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color(UIColor.appTintColor))
                                .cornerRadius(10)
                        }

                        HStack {
                            Text("Saved signatures".localized())
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.secondary)
                            Spacer()
                        }

                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(store.items) { item in
                                Button(action: {
                                    onSelect(item.uiImage)
                                }) {
                                    VStack(spacing: 6) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 10)
                                                .fill(Color.white)
                                            if let img = item.uiImage {
                                                Image(uiImage: img)
                                                    .resizable()
                                                    .scaledToFit()
                                                    .padding(12)
                                            }
                                        }
                                        .aspectRatio(1.5, contentMode: .fit)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10)
                                                .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
                                        )
                                        Text(item.name)
                                            .font(.caption)
                                            .foregroundColor(.primary)
                                            .lineLimit(1)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding()
                }
                .background(Color("PaperBackground").ignoresSafeArea())
                .navigationBarTitle(Text("SignaturePad.title".localized()), displayMode: .inline)
                .navigationBarItems(leading: Button("Cancel".commonLocalize()) {
                    onSelect(nil)
                })
            }
            .navigationViewStyle(StackNavigationViewStyle())
        }
    }
}
