import SwiftUI
import SFSafeSymbols
import PDFKit

struct FileDetailView: View {
    @ObservedObject var item: PDFFileItem
    @Environment(\.presentationMode) var presentationMode

    enum ActiveSheet: Identifiable, Equatable {
        case showSelectFile
        case selectCrossPageSeal
        case signature

        var id: String {
            switch self {
            case .showSelectFile: return "selectFile"
            case .selectCrossPageSeal: return "selectCrossPageSeal"
            case .signature: return "signature"
            }
        }
    }
    
    enum AlertType: Identifiable {
        case confirmDelete
        case saveError
        case unsupportedUserUnit
        case serialSavePartialError
        case crossPageNeedsPages
        case crossPageFailed
        
        var id: String {
            switch self {
            case .confirmDelete: return "confirmDelete"
            case .saveError: return "saveError"
            case .unsupportedUserUnit: return "unsupportedUserUnit"
            case .serialSavePartialError: return "serialSavePartialError"
            case .crossPageNeedsPages: return "crossPageNeedsPages"
            case .crossPageFailed: return "crossPageFailed"
            }
        }
    }
    
    @State private var activeSheet: ActiveSheet?
    @State private var activeAlert: AlertType?
    
    @State private var showShare = false
    @State private var pdfView: PDFView?
    @StateObject private var viewerController = PDFFileViewerController()
    @State private var pendingStamps: [SealPDFAnnotation] = []
    private struct OriginalStamp {
        let annotation: PDFAnnotation
        let page: PDFPage
        let bounds: CGRect
    }
    private struct PendingSerialPlacement {
        let annotations: [SealPDFAnnotation]
        let seal: SealItem
        let assignedNumber: Int
    }
    @State private var selectedStamp: PDFAnnotation?
    @State private var originals: [OriginalStamp] = []
    @State private var originalPageOrders: [PDFPage: [PDFAnnotation]] = [:]
    @State private var pendingSerialPlacements: [PendingSerialPlacement] = []
    @State private var isSaving = false
    @State private var isViewVisible = true

    var body: some View {
        VStack {
                ZStack {
                    PDFFileViewer(item: item, selectedAnnotation: selectedStamp, syncExternalSelection: true, controller: viewerController, onReady: { pdfView = $0 }, onStampSelected: { annotation in
                        selectedStamp = annotation
                    }, onStampEdit: rememberOriginal)
                        .allowsHitTesting(!isSaving)
                    if item.pdfDocument == nil && !item.documentLoadFailed { PDFLoadingPreview(item: item) }
                    if item.documentLoadFailed { Text("Unable to open PDF".localized()).foregroundColor(.secondary) }
                }

                if selectedStamp != nil || hasChanges {
                    VStack(spacing: 8) {
                        Text(stampHint)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        HStack(spacing: 8) {
                            Button(action: { resizeStamp(by: 0.8) }) { Image(systemName: "minus.magnifyingglass").frame(minWidth: 38, minHeight: 40) }
                                .keyboardShortcut("-", modifiers: .command)
                                .accessibility(label: Text("Shrink seal".localized()))
                                .accessibility(identifier: "ShrinkSeal")
                                .disabled(selectedStamp == nil || selectedIsCrossPage)
                            Button(action: { resizeStamp(by: 1.25) }) { Image(systemName: "plus.magnifyingglass").frame(minWidth: 38, minHeight: 40) }
                                .keyboardShortcut("=", modifiers: .command)
                                .accessibility(label: Text("Enlarge seal".localized()))
                                .disabled(selectedStamp == nil || selectedIsCrossPage)
                            Button(action: removeSelectedStamp) { Image(systemName: "trash").frame(minWidth: 38, minHeight: 40) }
                                .keyboardShortcut(.delete, modifiers: [])
                                .accessibility(label: Text("Remove seal".localized()))
                                .disabled(selectedStamp == nil)
                            Spacer(minLength: 4)
                            if hasChanges {
                                Button("Cancel".commonLocalize(), action: discardStamps)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                                    .fixedSize(horizontal: true, vertical: false)
                                Button("Save".localized(), action: saveStamps)
                                    .keyboardShortcut("s", modifiers: .command)
                                    .font(.body.weight(.semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                                    .fixedSize(horizontal: true, vertical: false)
                                    .accessibility(identifier: "SaveStamps")
                                    .accessibility(value: Text("\(pendingStamps.count)"))
                            }
                        }
                        .disabled(isSaving)
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                }
                if isSaving { ProgressView("Saving...".localized()) }

                Spacer()
                Divider()
                
                HStack {
                    // 分享已保存的文档
                    Button(action: {
                        showShare = true
                    }) {
                        Image(systemSymbol: .squareAndArrowUp)
                    }
                    .activity(isPresented: $showShare, items: [item.filePath])
                    .disabled(hasChanges || isSaving || item.pdfDocument == nil)
                    .accessibility(label: Text("Share".localized()))
                    
                    Spacer()
                    
                    // 签名按钮
                    Button(action: {
                        activeSheet = .showSelectFile
                    }) {
                        Label("Add seal".localized(), systemImage: "signature")
                    }.accessibility(identifier: "signature")
                        .disabled(item.pdfDocument == nil || isSaving)

                    Spacer()

                    // 骑缝章 / 手写签名
                    Menu {
                        Button(action: startCrossPageSeal) {
                            Label("Cross-page Seal".localized(), systemImage: "rectangle.split.3x1")
                        }
                        .accessibility(identifier: "CrossPageSealAction")
                        Button(action: startSignature) {
                            Label("Handwritten Signature".localized(), systemImage: "pencil.and.scribble")
                        }
                        .accessibility(identifier: "SignatureAction")
                    } label: {
                        Image(systemName: "plus.circle").frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibility(identifier: "MoreStampTools")
                    .accessibility(label: Text("More".localized()))
                    .disabled(item.pdfDocument == nil || isSaving)
                    
                    Spacer()
                    
                    // 删除按钮
                    Button(action: {
                        self.activeAlert = .confirmDelete
                    }) {
                        Image(systemSymbol: .trash)
                    }
                    .disabled(hasChanges || isSaving)
                    .accessibility(label: Text("Delete".commonLocalize()))
                }
                .padding()
                .frame(height:44)
        }
        .sheet(item: $activeSheet) { sheetType in
            switch sheetType {
            case .showSelectFile:
                SealListView(forSelect: true) { selectedSeal in
                    activeSheet = nil
                    if let seal = selectedSeal { addStamp(seal) }
                }
                .environmentObject(ESDataManager.shared)
            case .selectCrossPageSeal:
                SealListView(forSelect: true) { selectedSeal in
                    activeSheet = nil
                    if let seal = selectedSeal { addCrossPageSeal(seal) }
                }
                .environmentObject(ESDataManager.shared)
            case .signature:
                SignaturePickerSheet { image in
                    activeSheet = nil
                    if let image = image { addSignature(image) }
                }
            }
        }
        .navigationBarBackButtonHidden(isSaving)
        .onAppear { isViewVisible = true }
        .onDisappear {
            isViewVisible = false
            discardStamps()
        }
        .alert(item: $activeAlert) { alertType in
            switch alertType {
            case .saveError:
                return Alert(title: Text("Unable to complete".localized()), message: Text("The PDF could not be saved. Check available storage and try again.".localized()), dismissButton: .default(Text("OK".commonLocalize())))

            case .unsupportedUserUnit:
                return Alert(title: Text("Unable to complete".localized()), message: Text("SaveError.unsupportedUserUnit".localized()), dismissButton: .default(Text("OK".commonLocalize())))

            case .serialSavePartialError:
                return Alert(title: Text("Unable to complete".localized()), message: Text("SaveError.serialUpdateFailed".localized()), dismissButton: .default(Text("OK".commonLocalize())))

            case .crossPageNeedsPages:
                return Alert(title: Text("Cross-page Seal".localized()), message: Text("A cross-page seal needs a PDF with at least two pages.".localized()), dismissButton: .default(Text("OK".commonLocalize())))

            case .crossPageFailed:
                return Alert(title: Text("Unable to complete".localized()), message: Text("The cross-page seal could not be created. Try another seal.".localized()), dismissButton: .default(Text("OK".commonLocalize())))

            case .confirmDelete:
                return Alert(
                    title: Text("Are you sure to delete this PDF".localized()),
                    message: Text("It can not be restored after delete".localized()),
                    primaryButton: .destructive(Text("Delete".commonLocalize()), action: deleteItem),
                    secondaryButton: .cancel()
                )
            }
        }
    }
    
    private var hasChanges: Bool { !pendingStamps.isEmpty || !originals.isEmpty }

    private var selectedIsCrossPage: Bool {
        selectedStamp.map(CrossPageSeal.isCrossPage) ?? false
    }

    private var stampHint: String {
        if selectedStamp == nil { return "Select a seal to adjust it".localized() }
        if selectedIsCrossPage { return "Drag up or down to move the whole cross-page seal.".localized() }
        return "Drag the seal to move it; use the controls to resize or remove it.".localized()
    }

    private func startCrossPageSeal() {
        guard (item.pdfDocument?.pageCount ?? 0) >= 2 else { activeAlert = .crossPageNeedsPages; return }
        activeSheet = .selectCrossPageSeal
    }

    private func startSignature() {
        activeSheet = .signature
    }

    private func nextSerialNumber(for seal: SealItem, in document: PDFDocument) -> Int? {
        guard let rect = seal.config.seal as? RectSeal, rect.autoIncrementSerial == true else { return nil }
        let liveNumbers = pendingSerialPlacements.compactMap { entry -> Int? in
            guard entry.seal.id == seal.id,
                  entry.annotations.contains(where: { $0.page?.document === document }) else {
                return nil
            }
            return entry.assignedNumber
        }
        return liveNumbers.max().map { $0 + 1 } ?? (rect.serialNumber ?? 1)
    }

    private func resolvedSealAsset(for seal: SealItem, in document: PDFDocument) -> (config: AnySeal, image: UIImage, assignedSerial: Int?)? {
        if let assigned = nextSerialNumber(for: seal, in: document),
           let rect = seal.config.seal as? RectSeal {
            let baseNumber = rect.serialNumber ?? 1
            if assigned == baseNumber, let image = seal.signingImage {
                return (seal.config, image, assigned)
            }
            if let built = SealSerialHelper.advancedSeal(seal.config, toNumber: assigned) {
                return (built.config, built.image.trimmedTransparentBorder(), assigned)
            }
        }
        guard let image = seal.signingImage else { return nil }
        return (seal.config, image, nil)
    }

    private func addCrossPageSeal(_ seal: SealItem) {
        guard let document = item.pdfDocument, !document.isLocked,
              let asset = resolvedSealAsset(for: seal, in: document) else { return }
        let size = PDFStampGeometry.crossPageTargetVisualSize(for: asset.config)
        do {
            let strips = try CrossPageSeal.makeStrips(image: asset.image, sealSize: size, document: document)
            for (page, strip) in strips {
                page.addAnnotation(strip)
                pendingStamps.append(strip)
                pdfView?.annotationsChanged(on: page)
            }
            if let assigned = asset.assignedSerial {
                pendingSerialPlacements.append(PendingSerialPlacement(
                    annotations: strips.map(\.annotation),
                    seal: seal,
                    assignedNumber: assigned
                ))
            }
            selectedStamp = strips.first?.annotation
            if let firstPage = strips.first?.page { pdfView?.go(to: firstPage) }
        } catch CrossPageSeal.BuildError.notEnoughPages {
            activeAlert = .crossPageNeedsPages
        } catch {
            activeAlert = .crossPageFailed
        }
    }

    private func addSignature(_ image: UIImage) {
        let page = pdfView?.currentPage ?? item.pdfDocument?.page(at: 0)
        let size = PDFStampGeometry.initialSignatureVisualSize(for: image, on: page)
        guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0 else { return }
        _ = addImageStamp(image, size: size)
    }

    @discardableResult
    private func addImageStamp(_ image: UIImage, size: CGSize) -> SealPDFAnnotation? {
        guard let document = item.pdfDocument, !document.isLocked,
              let page = pdfView?.currentPage ?? document.page(at: 0) else { return nil }
        let pageBounds = page.bounds(for: .cropBox)
        let rotation = PDFStampGeometry.normalizedRotation(page)
        let boxSize = PDFStampGeometry.pageBoundsSize(forVisualSize: size, rotation: rotation)
        let rawBounds = CGRect(x: pageBounds.midX - boxSize.width / 2, y: pageBounds.midY - boxSize.height / 2,
                               width: boxSize.width, height: boxSize.height)
        let bounds = PDFStampGeometry.clampedBounds(rawBounds, inside: page)
        let stamp = SealPDFAnnotation(with: image, forBounds: bounds, withProperties: nil)
        page.addAnnotation(stamp)
        pendingStamps.append(stamp)
        selectedStamp = stamp
        pdfView?.annotationsChanged(on: page)
        return stamp
    }

    private func addStamp(_ seal: SealItem) {
        guard let document = item.pdfDocument, !document.isLocked,
              let asset = resolvedSealAsset(for: seal, in: document) else { return }
        let page = pdfView?.currentPage ?? document.page(at: 0)
        let size = PDFStampGeometry.initialVisualSize(for: asset.config, on: page)
        guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0 else { return }
        guard let inserted = addImageStamp(asset.image, size: size) else { return }
        if let assigned = asset.assignedSerial {
            pendingSerialPlacements.append(PendingSerialPlacement(
                annotations: [inserted],
                seal: seal,
                assignedNumber: assigned
            ))
        }
    }

    private func resizeStamp(by factor: CGFloat) {
        viewerController.finishActiveGestures()
        guard let stamp = selectedStamp else { return }
        rememberOriginal(stamp)
        let newBounds: CGRect
        if let page = stamp.page {
            newBounds = PDFStampGeometry.scaledBounds(stamp.bounds, by: factor, on: page)
        } else {
            newBounds = stamp.bounds.scaledAroundCenter(by: factor)
        }
        if let pdfView {
            pdfView.updateAnnotationBounds(stamp, to: newBounds, forceTileRefresh: true)
        } else {
            stamp.bounds = newBounds
        }
    }

    private func removeSelectedStamp() {
        viewerController.finishActiveGestures()
        guard let stamp = selectedStamp else { return }
        // 骑缝章整组删除
        let targets: [PDFAnnotation] = CrossPageSeal.isCrossPage(stamp)
            ? CrossPageSeal.siblings(of: stamp, in: item.pdfDocument)
            : [stamp]
        for target in targets {
            rememberOriginal(target)
            let page = target.page
            page?.removeAnnotation(target)
            pendingStamps.removeAll { $0 === target }
            if let page = page { pdfView?.annotationsChanged(on: page) }
        }
        pendingSerialPlacements.removeAll { entry in
            entry.annotations.allSatisfy { ann in
                targets.contains(where: { $0 === ann }) || ann.page == nil
            }
        }
        selectedStamp = pendingStamps.last
    }

    private func rememberOriginal(_ stamp: PDFAnnotation) {
        guard !pendingStamps.contains(where: { $0 === stamp }),
              !originals.contains(where: { $0.annotation === stamp }),
              let page = stamp.page else { return }
        if originalPageOrders[page] == nil {
            originalPageOrders[page] = page.annotations.filter { candidate in
                !pendingStamps.contains(where: { $0 === candidate })
            }
        }
        originals.append(OriginalStamp(annotation: stamp, page: page, bounds: stamp.bounds))
    }

    private func discardStamps() {
        guard !isSaving else { return }
        viewerController.finishActiveGestures()
        var pagesToRefresh = Set(originalPageOrders.keys)
        for stamp in pendingStamps {
            if let page = stamp.page {
                pagesToRefresh.insert(page)
                page.removeAnnotation(stamp)
            }
        }
        pendingStamps.removeAll()
        for original in originals {
            if let currentPage = original.annotation.page {
                pagesToRefresh.insert(currentPage)
                if currentPage !== original.page {
                    currentPage.removeAnnotation(original.annotation)
                    original.page.addAnnotation(original.annotation)
                }
            } else {
                original.page.addAnnotation(original.annotation)
            }
            pagesToRefresh.insert(original.page)
            original.annotation.bounds = original.bounds
        }
        for (page, ordered) in originalPageOrders {
            page.restoreAnnotationsOrder(ordered)
        }
        for page in pagesToRefresh {
            pdfView?.annotationsChanged(on: page)
        }
        originals.removeAll()
        originalPageOrders.removeAll()
        pendingSerialPlacements.removeAll()
        selectedStamp = nil
    }

    private func saveStamps() {
        viewerController.finishActiveGestures()
        guard let document = item.pdfDocument, (!pendingStamps.isEmpty || !originals.isEmpty), !isSaving else { return }
        isSaving = true
        item.writeUpdatedDocumentResult(document) { writeResult in
            switch writeResult {
            case .failure(.unsupportedUserUnit):
                isSaving = false
                if !isViewVisible {
                    discardStamps()
                } else {
                    activeAlert = .unsupportedUserUnit
                }
            case .failure(.writeFailed):
                isSaving = false
                if !isViewVisible {
                    discardStamps()
                } else {
                    activeAlert = .saveError
                }
            case .success:
                var maxAssignedBySeal: [String: (seal: SealItem, maxNumber: Int)] = [:]
                for entry in pendingSerialPlacements where entry.annotations.contains(where: { $0.page?.document === document }) {
                    if let current = maxAssignedBySeal[entry.seal.id] {
                        if entry.assignedNumber > current.maxNumber {
                            maxAssignedBySeal[entry.seal.id] = (entry.seal, entry.assignedNumber)
                        }
                    } else {
                        maxAssignedBySeal[entry.seal.id] = (entry.seal, entry.assignedNumber)
                    }
                }
                let serialUpdates: [(seal: SealItem, image: UIImage, config: AnySeal)] = maxAssignedBySeal.values.compactMap { itemEntry in
                    guard let next = SealSerialHelper.advancedSeal(itemEntry.seal.config, toNumber: itemEntry.maxNumber + 1) else {
                        return nil
                    }
                    return (itemEntry.seal, next.image, next.config)
                }

                let finishSave: (Bool) -> Void = { serialPersistFailed in
                    isSaving = false
                    pendingStamps.removeAll()
                    originals.removeAll()
                    originalPageOrders.removeAll()
                    pendingSerialPlacements.removeAll()
                    selectedStamp = nil
                    if serialPersistFailed {
                        activeAlert = .serialSavePartialError
                    }
                }

                guard !serialUpdates.isEmpty else {
                    finishSave(false)
                    return
                }

                var remaining = serialUpdates.count
                var serialPersistFailed = false
                for update in serialUpdates {
                    ESDataManager.shared.persistSealItemWithSealImage(
                        update.seal,
                        sealImage: update.image,
                        config: update.config
                    ) { ok in
                        if !ok { serialPersistFailed = true }
                        remaining -= 1
                        if remaining == 0 {
                            finishSave(serialPersistFailed)
                        }
                    }
                }
            }
        }
    }

    func deleteItem() {
        ESDataManager.shared.deleteFile(item)
        presentationMode.wrappedValue.dismiss()
    }
}

struct FileDetailView_Previews: PreviewProvider {
    static var previews: some View {
        FileDetailView(item: PDFFileItem.demo)
            .environmentObject(ESDataManager.shared)
    }
}
