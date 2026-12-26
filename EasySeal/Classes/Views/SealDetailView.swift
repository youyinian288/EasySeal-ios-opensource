import SwiftUI
import SFSafeSymbols
import ActivityView

struct SealDetailView: View {
    
    // ⬇️ 改造点 1: 移除 ActiveSheet 中的 .showVip
    // Paywall 的显示将由一个新的 @State 变量独立控制
    enum ActiveSheet: Identifiable, Equatable {
        case showEdit
        case showSelectFile
        case showSign(PDFFileItem)

        static func == (lhs: SealDetailView.ActiveSheet, rhs: SealDetailView.ActiveSheet) -> Bool {
            switch (lhs, rhs) {
            case (.showEdit, .showEdit): return true
            case (.showSelectFile, .showSelectFile): return true
            case (.showSign(let lhsFile), .showSign(let rhsFile)):
                return lhsFile.id == rhsFile.id
            default:
                return false
            }
        }
        
        var id: String {
            switch self {
            case .showEdit: return "edit"
            case .showSelectFile: return "selectFile"
            case .showSign(let file): return "sign-\(file.id)"
            }
        }
    }
    
    enum AlertType: Identifiable {
        case confirmDelete
        
        var id: String {
            switch self {
            case .confirmDelete: return "confirmDelete"
            }
        }
    }

    // MARK: - State
    @State private var activeSheet: ActiveSheet?
    @State private var activeAlert: AlertType?
    @State private var showShare = false
    
    @ObservedObject var item: SealItem
    
    @Environment(\.presentationMode) var presentationMode
    @State private var returnToDocumentsAfterSave = false
    @State private var loadedImportImage: UIImage?
    @State private var loadedImportKey: String = ""

    private var importImageTaskKey: String {
        "\(item.id)-\(item.modifyDate.timeIntervalSince1970)-\(item.sealType.rawValue)"
    }
    
    var myToolBarView: some View {
        HStack {
            Button(action: {
                UIImage.ensurePngFileHasPhysicalSizeMm(
                    at: item.filePath,
                    physicalSizeMm: item.config.seal.effectivePhysicalSizeMm
                )
                showShare = true
            }) {
                Image(systemSymbol: .squareAndArrowUp)
            }
            .activity(isPresented: $showShare, items: [item.filePath])
            
            Spacer()
            
            Button(action: {
                activeSheet = .showSelectFile
            }) {
                Image(systemSymbol: .signature)
            }.accessibility(identifier: "signature")
            
            Spacer()
            
            Button(action: {
                self.activeAlert = .confirmDelete
            }) {
                Image(systemSymbol: .trash)
            }
        }
        .padding()
        .frame(height:44)
    }
    
    var body: some View {
        GeometryReader { proxy in
            VStack {
                Group {
                    if item.sealType == .importSeal {
                        let isLoadedForCurrentKey = loadedImportKey == importImageTaskKey
                        let validLoaded = isLoadedForCurrentKey ? loadedImportImage : nil
                        if let image = validLoaded ?? item.cachedFullOrThumbnailImage {
                            Image(uiImage: image).resizable().scaledToFit()
                        } else if isLoadedForCurrentKey {
                            Image(systemName: "photo")
                                .font(.largeTitle)
                                .foregroundColor(.secondary)
                        } else {
                            ProgressView()
                        }
                    } else {
                        item.config.sealView
                    }
                }
                .padding(10)
                .frame(
                    width: min(proxy.size.width, max(160, proxy.size.height - (item.sealType == .importSeal ? 80 : 120))),
                    height: min(proxy.size.width, max(160, proxy.size.height - (item.sealType == .importSeal ? 80 : 120)))
                )

                if item.sealType != .importSeal {
                    HStack {
                        Text(item.config.seal.physicalSizeDescription)
                            .font(.caption.monospacedDigit().weight(.medium))
                            .foregroundColor(.secondary)
                        Spacer()
                        Button(action: { activeSheet = .showEdit }) {
                            Label("Edit seal".localized(), systemImage: "square.and.pencil")
                        }
                        .accessibility(identifier: "squareAndPencil")
                    }
                    .padding(.horizontal)
                }

                Spacer()
                Divider()
                myToolBarView
            }
        }
        .task(id: importImageTaskKey) {
            guard item.sealType == .importSeal else { return }
            let key = importImageTaskKey
            let path = item.filePath
            let cacheKey = item.imageCacheKey
            let loaded = await Task.detached(priority: .userInitiated) {
                guard let image = SealItem.loadCachedSealImage(filePath: path, cacheKey: cacheKey) else {
                    return nil as UIImage?
                }
                return image.preparingForDisplay() ?? image
            }.value
            if !Task.isCancelled {
                loadedImportImage = loaded
                loadedImportKey = key
            }
        }
        // ⛔️ 改造点 4: .sheet 中不再处理 .showVip 的 case
        .sheet(item: $activeSheet, onDismiss: {
            if returnToDocumentsAfterSave {
                returnToDocumentsAfterSave = false
                presentationMode.wrappedValue.dismiss()
                NotificationCenter.default.post(name: .showDocumentsAfterSigning, object: nil)
            }
        }) { sheetType in
            switch sheetType {
            case .showEdit:
                /*
                 let showBinding = Binding<Bool>(...)
                 这是这段代码中最核心、最巧妙的部分。它手动创建了一个 Bool 类型的绑定 (Binding<Bool>)。我们来分析一下它的 get 和 set 部分：
                 get: { self.activeSheet == .showEdit }:
                 这个闭包定义了如何“读取”这个绑定的值。
                 当 SealEditView (或其子视图) 需要读取 show 绑定的值时，它会检查当前的 activeSheet 状态是否仍然是 .showEdit。如果是，get 返回 true；否则返回 false。
                 这意味着，只要父视图的 activeSheet 状态是 .showEdit，SealEditView 就会认为自己应该被显示。
                 set: { if !$0 { self.activeSheet = nil } }:
                 这个闭包定义了当这个绑定的值被“写入”时应该发生什么。$0 代表被设置的新值 (一个 Bool)。
                 这里的逻辑是：如果新设置的值是 false (if !$0)，那么就把父视图的 activeSheet 状态设置为 nil。
                 为什么这么做？ 这是为了让子视图 (SealEditView) 能够关闭自己。当 SealEditView 内部的某个按钮或者逻辑决定要关闭这个模态视图时，它只需要将 showBinding 的值设置为 false。这个 set 闭包就会被触发，从而将 activeSheet 设为 nil，最终导致 SwiftUI 关闭这个 .sheet。
                 一句话总结 showBinding：它是一个桥梁，允许子视图 (SealEditView) 控制父视图中驱动其显示的那个状态 (activeSheet)，从而实现自我关闭的功能。
                 */
                let showBinding = Binding<Bool>(
                    get: { self.activeSheet == .showEdit },
                    set: { if !$0 { self.activeSheet = nil } }
                )
                NavigationView {
                    ScrollView {
                        SealEditView(seal: self.item.config, item: self.item, show: showBinding)
                    }
                    .navigationBarTitle("", displayMode: .inline)
                }.navigationViewStyle(StackNavigationViewStyle())

            case .showSelectFile:
                DocumentListView(forSelect: true, selectSealHandel: { (file) in
                    if let selectedFile = file {
                        activeSheet = .showSign(selectedFile)
                    } else {
                        activeSheet = nil
                    }
                }).environmentObject(ESDataManager.shared)

            case .showSign(let fileToSign):
                FileSignView(
                    item: fileToSign,
                    seal: self.item,
                    onDismiss: {
                        self.activeSheet = nil
                    }, onSave: {
                        guard self.activeSheet != nil else { return }
                        self.returnToDocumentsAfterSave = true
                        self.activeSheet = nil
                    }
                )
            }
        }
        .alert(item: $activeAlert) { alertType in
            switch alertType {
            case .confirmDelete:
                return Alert(title: Text("Are you sure to delete it".localized()), message:Text("It can not be restored after delete".localized() ), primaryButton: .destructive(Text("Delete".commonLocalize()), action: deleteItem), secondaryButton: .cancel())
            }
        }
    }
 
    func deleteItem() {
        ESDataManager.shared.deleteSeal(item)
        presentationMode.wrappedValue.dismiss()
    }
}

struct SealDetailView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            SealDetailView(item: SealItem.demo)
                .environmentObject(ESDataManager.shared)
        }
    }
}
