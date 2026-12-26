import SwiftUI

struct DocumentListView: View {
    @State private var showingImportSheet = false
    @State private var showingScanner = false
    @State private var isImporting = false
    @State private var importFailed = false
    @State private var importError: ESDataManager.PDFImportError?
    @State private var selectedIDs: Set<String> = []
    @State private var isEditMode: EditMode = .inactive
    @State private var searchText = ""
    @State private var showingWiFiTransfer = false

    @State var forSelect = false
    var selectSealHandel: ((PDFFileItem?) -> ())? = nil
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var manager: ESDataManager

    private let columns = [GridItem(.adaptive(minimum: 155, maximum: 260), spacing: 10)]

    private var filteredFiles: [PDFFileItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return manager.files }
        return manager.files.filter { $0.fileName.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationView {
            VStack {
                HStack(spacing: 10) {
                    Button(action: { showingImportSheet = true }) {
                        HStack {
                            Image(systemName: "square.and.arrow.down")
                            Text(isImporting ? "Importing...".localized() : "Import File".localized())
                        }
                    }
                    .buttonStyle(RoundRectButtonStyle())
                    .disabled(isImporting)

                    if DocumentScannerView.isSupported && !forSelect {
                        Button(action: { showingScanner = true }) {
                            HStack {
                                Image(systemName: "doc.viewfinder")
                                Text("Scan Document".localized())
                            }
                        }
                        .buttonStyle(RoundRectButtonStyle())
                        .disabled(isImporting)
                        .accessibility(identifier: "ScanDocument")
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(10)

                if !manager.files.isEmpty {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.secondary)
                        TextField("Search files".localized(), text: $searchText)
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

                ScrollView {
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(filteredFiles, id: \.id) { item in
                            cell(for: item)
                        }
                    }
                    .padding(.horizontal, 10)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color("PaperBackground").ignoresSafeArea())
            .navigationBarTitle(Text(forSelect ? "Choose File".localized() : "Files".localized()), displayMode: .inline)
            .navigationBarItems(
                leading: Group {
                    if !forSelect {
                        Button(action: { showingWiFiTransfer = true }) {
                            Image(systemName: "wifi")
                        }
                        .accessibility(label: Text("Wi-Fi Transfer".localized()))
                    }
                },
                trailing: HStack(spacing: 20) {
                    if isEditMode == .active && !forSelect {
                        Button(action: deleteSelection) { Image(systemName: "trash") }
                            .disabled(selectedIDs.isEmpty)
                    }
                    if !forSelect { EditButton() }
                }
            )
            .sheet(isPresented: $showingWiFiTransfer) {
                WiFiTransferView()
                    .environmentObject(manager)
                    .accentColor(Color(UIColor.appTintColor))
            }
            .environment(\.editMode, $isEditMode)
            .onChange(of: isEditMode) { _, mode in
                if mode != .active { selectedIDs.removeAll() }
            }
            .sheet(isPresented: $showingImportSheet) {
                DocumentPicker { file in
                    guard let file = file else { return }
                    isImporting = true
                    manager.importPDF(from: file) { result in
                        isImporting = false
                        if case .failure(let error) = result {
                            importError = error
                            importFailed = true
                        }
                    }
                } onDismiss: { showingImportSheet = false }
            }
            .fullScreenCover(isPresented: $showingScanner) {
                DocumentScannerView { scan in
                    showingScanner = false
                    guard let scan, scan.pageCount > 0 else { return }
                    isImporting = true
                    manager.importScannedPages(scan: scan) { result in
                        isImporting = false
                        if case .failure(let error) = result {
                            importError = error
                            importFailed = true
                        }
                    }
                }
                .ignoresSafeArea()
            }
            .alert(isPresented: $importFailed) {
                Alert(title: Text("Import failed".localized()),
                      message: Text(importError == .tooLarge ? "PDF files must be 50 MB or smaller.".localized() : "The PDF could not be opened or copied. Check that it is not password protected and that storage is available.".localized()),
                      dismissButton: .default(Text("OK".commonLocalize())))
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    @ViewBuilder private func cell(for item: PDFFileItem) -> some View {
        if forSelect {
            Button(action: {
                presentationMode.wrappedValue.dismiss()
                selectSealHandel?(item)
            }) { fileCell(item) }
            .buttonStyle(PlainButtonStyle())
        } else if isEditMode == .active {
            Button(action: {
                if selectedIDs.contains(item.id) { selectedIDs.remove(item.id) }
                else { selectedIDs.insert(item.id) }
            }) { fileCell(item) }
            .buttonStyle(PlainButtonStyle())
        } else {
            NavigationLink(destination: FileDetailView(item: item)
                            .navigationBarTitle("", displayMode: .inline)) {
                fileCell(item)
            }
            .buttonStyle(PlainButtonStyle())
        }
    }

    private func fileCell(_ item: PDFFileItem) -> some View {
        FileCell(item: item)
            .aspectRatio(1, contentMode: .fit)
            .accessibilityElement()
            .accessibility(identifier: "file-\(item.fileName)")
            .overlay(
                Group {
                if selectedIDs.contains(item.id) && isEditMode == .active && !forSelect {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(Color(UIColor.appTintColor))
                        .background(Circle().fill(Color(UIColor.systemBackground)))
                        .padding(10)
                }
                }, alignment: .bottomTrailing)
    }

    private func deleteSelection() {
        let indexes = Set(manager.files.indices.filter { selectedIDs.contains(manager.files[$0].id) })
        selectedIDs.removeAll()
        withAnimation { manager.deleteFilesAtIndexs(indexes) }
    }
}

struct DocumentListView_Previews: PreviewProvider {
    static var previews: some View {
        DocumentListView().environmentObject(ESDataManager.shared)
    }
}
