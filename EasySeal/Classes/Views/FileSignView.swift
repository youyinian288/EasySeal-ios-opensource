//
//  FileSignView.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import SwiftUI
import PDFKit

struct FileSignView: View {
    // 观察传入的 PDFFileItem 对象。
    @ObservedObject var item: PDFFileItem

    // 要添加到 PDF 上的印章或手写签名图片。
    var seal: SealItem? = nil
    var signatureImage: UIImage? = nil

    // 1. 【改造】使用闭包回调替代 @Binding var show
    // 当视图需要关闭时，会调用这个闭包。
    var onDismiss: () -> Void
    var onSave: (() -> Void)? = nil
    
    // 用于存储当前添加的印章注释对象。
    @State private var currentAnnotation: SealPDFAnnotation?
    @State private var pdfViewRef: PDFView?
    @StateObject private var viewerController = PDFFileViewerController()
    @State private var didNavigateToInitialStamp = false
    
    // 2. 【新增】用于控制加载指示器的状态
    @State private var isSaving = false
    @State private var isViewVisible = true
    @State private var errorMessage: String?
    @State private var showError = false
    @State private var closeAfterAlert = false
    
    // 3. 【改造】让计算属性变得“纯粹”，只负责创建视图
    private var pdfView: PDFFileViewer  {
        PDFFileViewer(
            item: item,
            selectedAnnotation: currentAnnotation,
            syncExternalSelection: true,
            controller: viewerController,
            onReady: { view in
                pdfViewRef = view
                navigateToCurrentAnnotationIfNeeded()
            },
            onDocumentAttached: { view in
                pdfViewRef = view
                navigateToCurrentAnnotationIfNeeded()
            },
            onStampSelected: { annotation in
                if annotation === currentAnnotation { currentAnnotation = annotation as? SealPDFAnnotation }
            },
            canMoveStamp: { annotation in
                annotation === currentAnnotation
            }
        )
    }
    
    // 视图的主体内容。
    var body: some View {
        NavigationView {
            ZStack {
                // GeometryReader 用于获取父视图的尺寸，以便进行相对布局。
                GeometryReader { proxy in
                    // ZStack 用于叠加视图，将 PDF 视图和可能的其他元素（如印章视图）放在一起。
                    ZStack {
                        // 显示 PDF 文件内容的视图。
                        pdfView
                    }
                    .environment(\.layoutDirection, .leftToRight)
                    .onAppear {
                        isViewVisible = true
                        // 4. 【改造】将副作用代码移到 onAppear 中
                        // 在视图出现时，添加印章。
                        if item.pdfDocument != nil { signedThePdfFile() }
                        // 滚动到最后一页的逻辑也应该在这里处理，
                        // 但需要 PDFFileViewer 提供相应的接口来触发。
                    }
                    .onChange(of: item.pdfDocument != nil) { _, loaded in
                        if loaded { signedThePdfFile() }
                    }
                    .onDisappear {
                        isViewVisible = false
                        if !isSaving { removeSealAnnotationFromThePdfFile() }
                    }
                }

                VStack {
                    Spacer()
                    HStack(spacing: 20) {
                        Button(action: { resizeSeal(by: 0.9) }) {
                            Image(systemName: "minus.magnifyingglass").frame(width: 44, height: 44)
                        }
                        .accessibility(label: Text("Shrink seal".localized()))
                        if seal != nil {
                            Button(action: resetSealToPhysicalSize) {
                                Text("1:1")
                                    .font(.subheadline.monospacedDigit().weight(.semibold))
                                    .frame(minWidth: 44, minHeight: 44)
                            }
                            .accessibility(label: Text("Reset 1:1 size".localized()))
                        }
                        Button(action: { resizeSeal(by: 1.1) }) {
                            Image(systemName: "plus.magnifyingglass").frame(width: 44, height: 44)
                        }
                        .accessibility(label: Text("Enlarge seal".localized()))
                        Button(action: removeSealAnnotationFromThePdfFile) {
                            Image(systemName: "trash").frame(width: 44, height: 44)
                        }
                        .accessibility(label: Text("Remove seal".localized()))
                    }
                    .padding()
                    .background(.regularMaterial)
                    .cornerRadius(10)
                    .disabled(currentAnnotation == nil || isSaving)
                    .padding()
                }
                
                if item.pdfDocument == nil && !item.documentLoadFailed { PDFLoadingPreview(item: item) }
                if item.documentLoadFailed { Text("Unable to open PDF".localized()).foregroundColor(.secondary) }

                // 如果正在保存，显示一个半透明的加载覆盖层
                if isSaving {
                    Color.black.opacity(0.4)
                        .edgesIgnoringSafeArea(.all)

                    ProgressView("Saving...".localized())
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .padding()
                        .background(Color.black.opacity(0.6))
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }
            }
            .alert(isPresented: $showError) {
                Alert(title: Text("Unable to complete".localized()),
                      message: Text(errorMessage ?? "Please try again.".localized()),
                      dismissButton: .default(Text("OK".commonLocalize())) {
                          if closeAfterAlert {
                              closeAfterAlert = false
                              if let onSave {
                                  onSave()
                              } else {
                                  onDismiss()
                              }
                          }
                      })
            }
            // .navigationBarItems() 用于在导航栏的leading（左侧）和trailing（右侧）添加按钮。
            .navigationBarItems(
                leading: Button(action: {
                    // 点击“取消”按钮：
                    // 1. 移除已添加的印章注释。
                    removeSealAnnotationFromThePdfFile()
                    // 2. 【改造】调用 onDismiss 闭包来关闭视图。
                    onDismiss()
                }, label: {
                    Text("Cancel".commonLocalize())
                })
                .accessibility(identifier: "Cancel")
                // 正在保存时禁用取消按钮
                .disabled(isSaving),
                
                trailing: Button(action: {
                    // 点击“保存”按钮，执行异步保存
                    saveFileWithSeal()
                }, label: {
                    Text("Save".localized())
                })
                .keyboardShortcut("s", modifiers: .command)
                .accessibility(identifier: "Save")
                // 正在保存或已移除印章时禁用保存按钮
                .disabled(isSaving || item.pdfDocument == nil || currentAnnotation == nil || currentAnnotation?.page?.document !== item.pdfDocument)
            )
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .interactiveDismissDisabled(isSaving)
    }
    
    private func navigateToCurrentAnnotationIfNeeded() {
        guard !didNavigateToInitialStamp,
              let view = pdfViewRef,
              let document = item.pdfDocument,
              view.document === document,
              let page = currentAnnotation?.page,
              page.document === document else { return }
        didNavigateToInitialStamp = true
        view.go(to: page)
    }

    // signedThePdfFile() 函数：在 PDF 的最后一页添加印章或手写签名注释。
    func signedThePdfFile() {
        guard currentAnnotation == nil else { return }
        guard let document = item.pdfDocument, !document.isLocked, document.pageCount > 0 else {
            errorMessage = "The PDF or seal could not be opened.".localized()
            showError = true
            return
        }
        guard let page = document.page(at: document.pageCount - 1) else { return }
        let image: UIImage
        let visualSize: CGSize
        if let signatureImage {
            image = signatureImage
            visualSize = PDFStampGeometry.initialSignatureVisualSize(for: signatureImage, on: page)
        } else if let seal = seal, let sealImage = seal.signingImage {
            image = sealImage
            visualSize = PDFStampGeometry.initialVisualSize(for: seal.config, on: page)
        } else {
            errorMessage = "The PDF or seal could not be opened.".localized()
            showError = true
            return
        }
        guard visualSize.width.isFinite, visualSize.height.isFinite, visualSize.width > 0, visualSize.height > 0 else {
            errorMessage = "The seal has an invalid size.".localized()
            showError = true
            return
        }
        let bounds = PDFStampGeometry.bottomRightBounds(visualSize: visualSize, on: page, rightMargin: 40, bottomMargin: 120)
        let sealAnnotation = SealPDFAnnotation(
            with: image,
            forBounds: bounds,
            withProperties: nil
        )
        page.addAnnotation(sealAnnotation)
        currentAnnotation = sealAnnotation
        pdfViewRef?.annotationsChanged(on: page)
        navigateToCurrentAnnotationIfNeeded()
    }

    // removeSealAnnotationFromThePdfFile() 函数：从 PDF 的最后一页移除印章注释。(逻辑不变)
    func removeSealAnnotationFromThePdfFile() {
        viewerController.finishActiveGestures()
        guard let annotation = currentAnnotation else { return }
        let page = annotation.page
        page?.removeAnnotation(annotation)
        currentAnnotation = nil
        if let page { pdfViewRef?.annotationsChanged(on: page) }
    }

    func resizeSeal(by factor: CGFloat) {
        viewerController.finishActiveGestures()
        guard let annotation = currentAnnotation else { return }
        let newBounds: CGRect
        if let page = annotation.page {
            newBounds = PDFStampGeometry.scaledBounds(annotation.bounds, by: factor, on: page)
        } else {
            newBounds = annotation.bounds.scaledAroundCenter(by: factor)
        }
        if let pdfViewRef {
            pdfViewRef.updateAnnotationBounds(annotation, to: newBounds, forceTileRefresh: true)
        } else {
            annotation.bounds = newBounds
        }
    }

    func resetSealToPhysicalSize() {
        viewerController.finishActiveGestures()
        guard let seal, let annotation = currentAnnotation, let page = annotation.page else { return }
        let targetVisualSize = PDFStampGeometry.initialVisualSize(for: seal.config, on: page)
        guard targetVisualSize.width > 0, targetVisualSize.height > 0 else { return }
        let rot = PDFStampGeometry.normalizedRotation(page)
        let pageSize = PDFStampGeometry.pageBoundsSize(forVisualSize: targetVisualSize, rotation: rot)
        let centered = CGRect(
            x: annotation.bounds.midX - pageSize.width / 2,
            y: annotation.bounds.midY - pageSize.height / 2,
            width: pageSize.width,
            height: pageSize.height
        )
        let newBounds = PDFStampGeometry.clampedBounds(centered, inside: page)
        if let pdfViewRef {
            pdfViewRef.updateAnnotationBounds(annotation, to: newBounds, forceTileRefresh: true)
        } else {
            annotation.bounds = newBounds
        }
    }

    // 5. 【改造】将文件保存操作改为异步执行
    func saveFileWithSeal() {
        viewerController.finishActiveGestures()
        guard let document = item.pdfDocument,
              let annotation = currentAnnotation,
              annotation.page?.document === document,
              !isSaving else { return }
        
        // 开始保存，显示加载指示器
        isSaving = true
        
        item.writeUpdatedDocumentResult(document) { writeResult in
            switch writeResult {
            case .failure(.unsupportedUserUnit):
                isSaving = false
                if !isViewVisible {
                    removeSealAnnotationFromThePdfFile()
                } else {
                    errorMessage = "SaveError.unsupportedUserUnit".localized()
                    showError = true
                }
            case .failure(.writeFailed):
                isSaving = false
                if !isViewVisible {
                    removeSealAnnotationFromThePdfFile()
                } else {
                    errorMessage = "The PDF could not be saved. Check available storage and try again.".localized()
                    showError = true
                }
            case .success:
                let finishSave: (Bool) -> Void = { serialPersistFailed in
                    isSaving = false
                    currentAnnotation = nil
                    if serialPersistFailed {
                        closeAfterAlert = true
                        errorMessage = "SaveError.serialUpdateFailed".localized()
                        showError = true
                    } else if let onSave = onSave {
                        onSave()
                    } else {
                        onDismiss()
                    }
                }

                if let seal, let rect = seal.config.seal as? RectSeal, rect.autoIncrementSerial == true {
                    let nextNum = (rect.serialNumber ?? 1) + 1
                    if let next = SealSerialHelper.advancedSeal(seal.config, toNumber: nextNum) {
                        ESDataManager.shared.persistSealItemWithSealImage(
                            seal,
                            sealImage: next.image,
                            config: next.config
                        ) { ok in
                            finishSave(!ok)
                        }
                        return
                    }
                }
                finishSave(false)
            }
        }
    }
}

// 预览代码也需要更新，以提供一个 onDismiss 闭包
struct FileSignWithSealView_Previews: PreviewProvider {
    static var previews: some View {
        FileSignView(item: .demo, seal: SealItem.demo, onDismiss: {
            // 在预览中，这个闭包可以什么都不做，或者打印一条消息
            print("Dismiss action triggered from preview.")
        })
    }
}
