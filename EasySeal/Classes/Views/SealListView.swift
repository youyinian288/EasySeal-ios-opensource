import SwiftUI
import Foundation
import ASCollectionView



struct SealListView: View {
    
    enum ActiveSheet: Identifiable {
        case showCreate, showImport
        case selectFileForSeal(SealItem)
        case signFile(PDFFileItem, SealItem)
        
        var id: String {
            switch self {
            case .showCreate: return "create"
            case .showImport: return "import"
            case .selectFileForSeal(let seal): return "selectFile-\(seal.id)"
            case .signFile(let file, let seal): return "sign-\(file.id)-\(seal.id)"
            }
        }
    }

    // MARK: - State
    @State private var activeSheet: ActiveSheet?
    @State private var pendingSheetOnDismiss: ActiveSheet?
    @State private var returnToDocumentsAfterSave = false
    
    @EnvironmentObject var manager: ESDataManager
    
    @State var forSelect = false
    var selectSealHandel: ((SealItem?) -> ())? = nil
    @Environment(\.presentationMode) var presentationMode
    @State var selectedItems: Set<Int> = []
    @State var isEditMode: EditMode = .inactive
    
    var data: [SealItem] {
        return manager.seals
    }
    
    var createButton: some View {
        Button(action: {
            activeSheet = .showCreate
        }) {
            HStack {
                Image(systemName: "plus")
                Text("Make Seal".localized())
            }
        }
        .buttonStyle(RoundRectButtonStyle())
        .accessibility(identifier: "MakeSeal")
    }
    
    typealias SectionID = Int
    var section: ASCollectionViewSection<SectionID> {
        ASCollectionViewSection(
            id: 0,
            data: data,
            selectedItems: $selectedItems,
            onCellEvent: onCellEvent
        ) { (item, state) in
            ZStack(alignment: .bottomTrailing) {
                GeometryReader { geom in
                    if forSelect {
                        SealCell(item: item)
                            .aspectRatio(1, contentMode: .fill)
                            .frame(width: geom.size.width, height: geom.size.height)
                            .clipped()
                            .onTapGesture(count: 1, perform: {
                                presentationMode.wrappedValue.dismiss()
                                selectSealHandel?(item)
                            })
                    } else {
                        VStack(spacing: 4) {
                            NavigationLink(destination: self.destinationForItem(item)) {
                                SealCell(item: item)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .clipped()
                            }
                            .buttonStyle(PlainButtonStyle())
                            .disabled(self.isEditMode == .active)

                            if self.isEditMode != .active {
                                Button(action: {
                                    activeSheet = .selectFileForSeal(item)
                                }) {
                                    HStack(spacing: 4) {
                                        Image(systemName: "checkmark.seal.fill")
                                            .font(.caption2)
                                        Text("Quick stamp".localized())
                                            .font(.caption.weight(.semibold))
                                    }
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                                    .background(Color(UIColor.appTintColor))
                                    .cornerRadius(6)
                                }
                                .buttonStyle(PlainButtonStyle())
                                .accessibilityIdentifier("QuickStamp-\(item.id)")
                            }
                        }
                        .frame(width: geom.size.width, height: geom.size.height)
                    }
                }
                
                if state.isSelected {
                    ZStack {
                        Circle().fill(Color(UIColor.appTintColor))
                        Circle().strokeBorder(Color(UIColor.systemBackground), lineWidth: 2)
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(Color(UIColor.systemBackground))
                    }
                    .frame(width: 20, height: 20)
                    .padding(10)
                }
            }
        }
    }
    
    func onCellEvent(_ event: CellEvent<SealItem>) { }
    
    func destinationForItem(_ item: SealItem) -> some View {
        SealDetailView(item: item)
            .navigationBarTitle("", displayMode: .inline)
    }
    
    var body: some View {
        NavigationView {
            VStack {
                HStack {
                    createButton
                    if !forSelect {
                        Button {
                            activeSheet = .showImport
                        } label: {
                            Label("Import Seal".localized(), systemImage: "square.and.arrow.down")
                        }
                        .buttonStyle(RoundRectButtonStyle())
                        .accessibilityIdentifier("ImportSeal")
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(10)
                
                if manager.seals.count > 0 {
                    ASCollectionView(section: section)
                        .layout(ASCollectionLayout<Int>.adaptiveGrid(minItemWidth: 190, minColumns: 2, maxColumns: 6))
                        .padding(Edge.Set.init([.leading,.trailing,.bottom]),10)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color("PaperBackground").ignoresSafeArea())
            .sheet(item: $activeSheet, onDismiss: {
                if let nextSheet = self.pendingSheetOnDismiss {
                    self.pendingSheetOnDismiss = nil
                    self.activeSheet = nextSheet
                    return
                }
                if self.returnToDocumentsAfterSave {
                    self.returnToDocumentsAfterSave = false
                    NotificationCenter.default.post(name: .showDocumentsAfterSigning, object: nil)
                }
            }) { sheetType in
                switch sheetType {
                case .showCreate:
                    let showBinding = Binding<Bool>(
                        get: {
                            if case .showCreate = self.activeSheet { return true }
                            return false
                        },
                        set: { if !$0 { self.activeSheet = nil } }
                    )
                    SealTypeSelectView(show: showBinding)
                        .environmentObject(self.manager)
                        .accentColor(Color(UIColor.appTintColor))
                case .showImport:
                    SealImportView()
                        .environmentObject(manager)
                        .accentColor(Color(UIColor.appTintColor))
                case .selectFileForSeal(let seal):
                    DocumentListView(forSelect: true, selectSealHandel: { pdf in
                        if let pdf {
                            self.pendingSheetOnDismiss = .signFile(pdf, seal)
                        }
                        self.activeSheet = nil
                    })
                    .environmentObject(manager)
                    .accentColor(Color(UIColor.appTintColor))
                case .signFile(let pdf, let seal):
                    FileSignView(
                        item: pdf,
                        seal: seal,
                        onDismiss: { self.activeSheet = nil },
                        onSave: { self.returnToDocumentsAfterSave = true }
                    )
                    .environmentObject(manager)
                    .accentColor(Color(UIColor.appTintColor))
                }
            }
            .navigationBarTitle(Text(forSelect ? "Choose Seal".localized() : "My Seals".localized()), displayMode: .inline)
            .navigationBarItems(
                trailing:
                    HStack(spacing: 20) {
                        if self.isEditMode == .active  {
                            Button(action: {
                                withAnimation {
                                    self.manager.deleteSealsAtIndexs(self.selectedItems)
                                }
                                self.selectedItems.removeAll()
                            }) {
                                Image(systemName: "trash")
                            }
                        }
                        
                        if !forSelect {
                            EditButton()
                        }
                    })
            .environment(\.editMode, self.$isEditMode)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}


// MARK: - SealListView_Previews
struct SealListView_Previews: PreviewProvider {
    static var previews: some View {
        SealListView()
            .environmentObject(ESDataManager.shared)
    }
}
