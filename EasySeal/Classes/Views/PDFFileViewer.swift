//
//  PDFFileViewer.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import SwiftUI
import PDFKit

extension CGRect {
    func scaledAroundCenter(by factor: CGFloat, minWidth: CGFloat = 20, maxWidth: CGFloat = 600) -> CGRect {
        guard width > 0 else { return self }
        let clampedWidth = min(max(width * factor, minWidth), maxWidth)
        let scaledHeight = height * clampedWidth / width
        return CGRect(
            x: midX - clampedWidth / 2,
            y: midY - scaledHeight / 2,
            width: clampedWidth,
            height: scaledHeight
        )
    }
}

enum PDFStampGeometry {
    static func normalizedRotation(_ page: PDFPage) -> Int {
        ((page.rotation % 360) + 360) % 360
    }

    static func visualSize(of boundsSize: CGSize, rotation: Int) -> CGSize {
        (rotation == 90 || rotation == 270)
            ? CGSize(width: boundsSize.height, height: boundsSize.width)
            : boundsSize
    }

    static func pageBoundsSize(forVisualSize visualSize: CGSize, rotation: Int) -> CGSize {
        (rotation == 90 || rotation == 270)
            ? CGSize(width: visualSize.height, height: visualSize.width)
            : visualSize
    }

    static func visualVector(fromPage delta: CGPoint, rotation: Int) -> CGPoint {
        switch ((rotation % 360) + 360) % 360 {
        case 90: return CGPoint(x: delta.y, y: -delta.x)
        case 180: return CGPoint(x: -delta.x, y: -delta.y)
        case 270: return CGPoint(x: -delta.y, y: delta.x)
        default: return delta
        }
    }

    static func pageVector(fromVisual delta: CGPoint, rotation: Int) -> CGPoint {
        switch ((rotation % 360) + 360) % 360 {
        case 90: return CGPoint(x: -delta.y, y: delta.x)
        case 180: return CGPoint(x: -delta.x, y: -delta.y)
        case 270: return CGPoint(x: delta.y, y: -delta.x)
        default: return delta
        }
    }

    static func clampedBounds(_ bounds: CGRect, inside page: PDFPage) -> CGRect {
        let crop = page.bounds(for: .cropBox)
        guard crop.width > 0, crop.height > 0, bounds.width > 0, bounds.height > 0 else { return bounds }
        let fitScale = min(1.0, crop.width / bounds.width, crop.height / bounds.height)
        let w = bounds.width * fitScale
        let h = bounds.height * fitScale
        let minX = crop.minX
        let maxX = max(minX, crop.maxX - w)
        let minY = crop.minY
        let maxY = max(minY, crop.maxY - h)
        let x = min(max(bounds.midX - w / 2, minX), maxX)
        let y = min(max(bounds.midY - h / 2, minY), maxY)
        return CGRect(x: x, y: y, width: w, height: h)
    }

    static func scaledBounds(_ bounds: CGRect, by factor: CGFloat, on page: PDFPage, minVisualLongSide: CGFloat = 24) -> CGRect {
        let rot = normalizedRotation(page)
        let crop = page.bounds(for: .cropBox)
        let vis = visualSize(of: bounds.size, rotation: rot)
        let pageVis = visualSize(of: crop.size, rotation: rot)
        guard vis.width > 0, vis.height > 0,
              pageVis.width > 0, pageVis.height > 0,
              factor.isFinite, factor > 0 else {
            return bounds
        }

        let fitPageMaxFactor = min(pageVis.width / vis.width, pageVis.height / vis.height)
        let minLong = min(minVisualLongSide, pageVis.width, pageVis.height)
        let currentLong = max(vis.width, vis.height)
        let minFactor = min(fitPageMaxFactor, minLong / currentLong)

        let effective: CGFloat
        if factor < 1 {
            effective = min(1.0, max(factor, minFactor))
        } else if factor > 1 {
            effective = max(1.0, min(factor, fitPageMaxFactor))
        } else {
            effective = 1.0
        }

        let newVis = CGSize(width: vis.width * effective, height: vis.height * effective)
        let newPageSize = pageBoundsSize(forVisualSize: newVis, rotation: rot)
        let centered = CGRect(
            x: bounds.midX - newPageSize.width / 2,
            y: bounds.midY - newPageSize.height / 2,
            width: newPageSize.width,
            height: newPageSize.height
        )
        return clampedBounds(centered, inside: page)
    }

    static func bottomRightBounds(
        visualSize targetVisualSize: CGSize,
        on page: PDFPage,
        rightMargin: CGFloat = 40,
        bottomMargin: CGFloat = 120
    ) -> CGRect {
        let rot = normalizedRotation(page)
        let crop = page.bounds(for: .cropBox)
        let visPage = visualSize(of: crop.size, rotation: rot)
        guard visPage.width > 0, visPage.height > 0,
              targetVisualSize.width > 0, targetVisualSize.height > 0 else {
            return .zero
        }
        let fit = min(1.0, visPage.width / targetVisualSize.width, visPage.height / targetVisualSize.height)
        let vSize = CGSize(width: targetVisualSize.width * fit, height: targetVisualSize.height * fit)

        let halfPageW = visPage.width / 2
        let halfPageH = visPage.height / 2
        let desiredVx = halfPageW - rightMargin - vSize.width / 2
        let desiredVy = -halfPageH + bottomMargin + vSize.height / 2
        let maxAbsVx = max(0, halfPageW - vSize.width / 2)
        let maxAbsVy = max(0, halfPageH - vSize.height / 2)
        let clampedVx = min(max(desiredVx, -maxAbsVx), maxAbsVx)
        let clampedVy = min(max(desiredVy, -maxAbsVy), maxAbsVy)

        let pageOffset = pageVector(fromVisual: CGPoint(x: clampedVx, y: clampedVy), rotation: rot)
        let pSize = pageBoundsSize(forVisualSize: vSize, rotation: rot)
        let rect = CGRect(
            x: crop.midX + pageOffset.x - pSize.width / 2,
            y: crop.midY + pageOffset.y - pSize.height / 2,
            width: pSize.width,
            height: pSize.height
        )
        return clampedBounds(rect, inside: page)
    }

    static func initialVisualSize(for config: AnySeal, on page: PDFPage?, defaultMax: CGFloat = 119.06) -> CGSize {
        let mmToPt: CGFloat = 72.0 / 25.4
        let unit = page?.effectiveUserUnit ?? 1.0
        let phys = config.seal.effectivePhysicalSizeMm
        let rawSize = CGSize(width: (phys.width * mmToPt) / unit, height: (phys.height * mmToPt) / unit)
        guard let page, rawSize.width > 0, rawSize.height > 0 else { return rawSize }
        let crop = page.bounds(for: .cropBox)
        let visPage = visualSize(of: crop.size, rotation: normalizedRotation(page))
        guard visPage.width > 0, visPage.height > 0 else { return rawSize }
        let scale = min(1.0, (visPage.width * 0.9) / rawSize.width, (visPage.height * 0.9) / rawSize.height)
        return CGSize(width: rawSize.width * scale, height: rawSize.height * scale)
    }

    static func initialSignatureVisualSize(for image: UIImage, on page: PDFPage?) -> CGSize {
        guard image.size.width > 0, image.size.height > 0 else { return .zero }
        var width = min(160, max(24, image.size.width))
        var height = width * image.size.height / image.size.width
        if height > 90 {
            height = 90
            width = height * image.size.width / image.size.height
        }
        guard let page, width > 0, height > 0 else { return CGSize(width: width, height: height) }
        let crop = page.bounds(for: .cropBox)
        let visPage = visualSize(of: crop.size, rotation: normalizedRotation(page))
        guard visPage.width > 0, visPage.height > 0 else { return CGSize(width: width, height: height) }
        let scale = min(1.0, (visPage.width * 0.9) / width, (visPage.height * 0.9) / height)
        return CGSize(width: width * scale, height: height * scale)
    }

    static func crossPageTargetVisualSize(for config: AnySeal, defaultMax: CGFloat = 119.06) -> CGSize {
        let mmToPt: CGFloat = 72.0 / 25.4
        let phys = config.seal.effectivePhysicalSizeMm
        return CGSize(width: phys.width * mmToPt, height: phys.height * mmToPt)
    }
}

extension PDFPage {
    /// 刷新/更新指定注释的同时保持同页所有注释的原有 z-order，避免重插把底层印章提到顶层。
    func refreshAnnotationPreservingOrder(_ annotation: PDFAnnotation, mutate: (() -> Void)? = nil) {
        let existing = annotations
        guard let index = existing.firstIndex(where: { $0 === annotation }) else {
            mutate?()
            return
        }
        let trailing = existing[(index + 1)...].filter { $0.type != "Text" && $0.type != "Popup" }
        for candidate in trailing { removeAnnotation(candidate) }
        removeAnnotation(annotation)
        mutate?()
        addAnnotation(annotation)
        for candidate in trailing { addAnnotation(candidate) }
    }

    /// 仅在当前顺序或成员与期望列表不一致时，按原始列表恢复注释层级（跳过 /Text 与 /Popup 防止 PDFKit 生成冗余弹窗）。
    func restoreAnnotationsOrder(_ ordered: [PDFAnnotation]) {
        let current = annotations.filter { $0.type != "Text" && $0.type != "Popup" }
        let target = ordered.filter { $0.type != "Text" && $0.type != "Popup" }
        let matches = current.count == target.count && zip(current, target).allSatisfy { $0 === $1 }
        guard !matches else { return }
        for item in current { removeAnnotation(item) }
        for item in target { addAnnotation(item) }
    }
}

extension PDFView {
    /// Updates an annotation's bounds and optionally removes/re-adds it (preserving z-order)
    /// so PDFKit invalidates stale tile caches outside the old bounds.
    func updateAnnotationBounds(_ annotation: PDFAnnotation, to newBounds: CGRect, forceTileRefresh: Bool = true) {
        guard let page = annotation.page else {
            annotation.bounds = newBounds
            return
        }
        if forceTileRefresh {
            page.refreshAnnotationPreservingOrder(annotation) {
                annotation.bounds = newBounds
            }
        } else {
            annotation.bounds = newBounds
        }
        annotationsChanged(on: page)
    }

    /// Forces PDFKit to drop stale tile caches for an annotation whose bounds were mutated, preserving z-order.
    func refreshAnnotationRendering(_ annotation: PDFAnnotation) {
        guard let page = annotation.page else { return }
        page.refreshAnnotationPreservingOrder(annotation)
        annotationsChanged(on: page)
    }
}

final class PDFFileViewerController: ObservableObject {
    fileprivate weak var coordinator: PDFFileViewer.Coordinator?

    func finishActiveGestures() {
        coordinator?.finishActiveGestures()
    }
}

// 定义一个遵循UIViewRepresentable协议的PDF文件查看器
// 用于在SwiftUI中包装UIKit的PDFView
struct PDFFileViewer: UIViewRepresentable {
    // 指定包装的UIView类型为PDFView
    typealias UIViewType = PDFView
    
    // 被观察的PDF文件数据对象，当它变化时会触发视图更新
    @ObservedObject var item: PDFFileItem
    
    // PDF视图实例
    var selectedAnnotation: PDFAnnotation? = nil
    var syncExternalSelection = false
    var controller: PDFFileViewerController? = nil
    var onReady: ((PDFView) -> Void)? = nil
    var onDocumentAttached: ((PDFView) -> Void)? = nil
    var onStampSelected: ((PDFAnnotation) -> Void)? = nil
    var canMoveStamp: ((PDFAnnotation) -> Bool)? = nil
    var onStampEdit: ((PDFAnnotation) -> Void)? = nil

    // 创建UIView实例的方法
    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.pageShadowsEnabled = true
        pdfView.autoScales = true
        pdfView.displayBox = .cropBox

        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(context.coordinator.didPanAnnotation(sender:)))
        pan.delegate = context.coordinator
        pan.maximumNumberOfTouches = 1
        pdfView.addGestureRecognizer(pan)
        context.coordinator.panGesture = pan
        if onStampSelected != nil {
            let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(context.coordinator.tapStamp(_:)))
            tap.delegate = context.coordinator
            pdfView.addGestureRecognizer(tap)
            let pinch = UIPinchGestureRecognizer(target: context.coordinator, action: #selector(context.coordinator.pinchStamp(_:)))
            pinch.delegate = context.coordinator
            pdfView.addGestureRecognizer(pinch)
            context.coordinator.pinchGesture = pinch
        }
        DispatchQueue.main.async { item.loadDocument() }

        context.coordinator.pdfView = pdfView
        controller?.coordinator = context.coordinator
        NotificationCenter.default.addObserver(
            context.coordinator,
            selector: #selector(Coordinator.handleScaleChanged(_:)),
            name: .PDFViewScaleChanged,
            object: pdfView
        )
        DispatchQueue.main.async { onReady?(pdfView) }
        return pdfView
    }

    // 当数据更新时，更新UIView的方法
    func updateUIView(_ uiView: PDFView, context: Context) {
        context.coordinator.parent = self
        controller?.coordinator = context.coordinator
        if syncExternalSelection { context.coordinator.syncSelection(selectedAnnotation) }
        // 如果有可用的PDF文档
        if let document = item.pdfDocument {
            // 更新文档代理
            document.delegate = context.coordinator
            // 更新PDF视图的文档
            if uiView.document !== document {
                context.coordinator.finishActiveGestures()
                uiView.document = document
                if let pan = context.coordinator.panGesture {
                    context.coordinator.prioritizeAnnotationPan(pan, in: uiView)
                }
                if let pinch = context.coordinator.pinchGesture {
                    context.coordinator.prioritizeAnnotationPinch(pinch, in: uiView)
                }
                let callback = onDocumentAttached
                DispatchQueue.main.async { callback?(uiView) }
            }
            // 保持页面阴影启用状态
            uiView.pageShadowsEnabled = true
            // 保持显示区域设置
            uiView.displayBox = .cropBox
        }
    }
    
    // 创建协调者（用于处理UIKit与SwiftUI之间的交互）
    public func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
}

// PDFFileViewer的扩展，包含协调者类
extension PDFFileViewer {
    // 协调者类，处理PDF交互事件，遵循PDFDocumentDelegate协议
    public class Coordinator: NSObject, PDFDocumentDelegate, UIGestureRecognizerDelegate {
        // 指向父视图PDFFileViewer的引用
        var parent: PDFFileViewer
        weak var pdfView: PDFView?
        var panGesture: UIPanGestureRecognizer?
        var pinchGesture: UIPinchGestureRecognizer?
        
        // 当前选中的注释（用于拖动操作）
        var currentSelectedAnnotation: PDFAnnotation?
        private var dragOffset = CGPoint.zero
        private var selectedStamp: PDFAnnotation?
        private var pinchingAnnotation: PDFAnnotation?
        private var pinchBounds = CGRect.zero
        private var draggingCrossPageGroup: [PDFAnnotation] = []
        private var draggingCrossPagePages: Set<PDFPage> = []
        private var dragVisualSize = CGSize.zero
        private var dragVisualOffset = CGPoint.zero
        private var dragSourceRotation = 0
        private var scaleRefreshWorkItem: DispatchWorkItem?
        private var dragOverlayView: UIImageView?
        private var dragTargetPage: PDFPage?
        private var dragPendingBounds: CGRect?
        private var pinchOverlayView: UIImageView?
        private var pinchPendingBounds: CGRect?

        deinit {
            scaleRefreshWorkItem?.cancel()
            pinchingAnnotation?.shouldDisplay = true
            currentSelectedAnnotation?.shouldDisplay = true
            dragOverlayView?.removeFromSuperview()
            pinchOverlayView?.removeFromSuperview()
            NotificationCenter.default.removeObserver(self)
        }

        func finishActiveGestures() {
            finishPinchGesture()
            finishDragGesture()
            if let pinch = pinchGesture, pinch.state == .began || pinch.state == .changed {
                pinch.isEnabled = false
                pinch.isEnabled = true
            }
            if let pan = panGesture, pan.state == .began || pan.state == .changed {
                pan.isEnabled = false
                pan.isEnabled = true
            }
        }

        private func finishPinchGesture() {
            let overlay = pinchOverlayView
            pinchOverlayView = nil
            overlay?.removeFromSuperview()

            let annotation = pinchingAnnotation
            let pendingBounds = pinchPendingBounds
            pinchingAnnotation = nil
            pinchPendingBounds = nil
            pinchBounds = .zero

            guard let annotation else { return }
            annotation.shouldDisplay = true

            guard let view = pdfView, annotation.page != nil else { return }
            if overlay != nil {
                let finalBounds = pendingBounds ?? annotation.bounds
                view.updateAnnotationBounds(annotation, to: finalBounds, forceTileRefresh: true)
            } else {
                view.refreshAnnotationRendering(annotation)
            }
        }

        private func finishDragGesture() {
            let overlay = dragOverlayView
            dragOverlayView = nil
            overlay?.removeFromSuperview()

            let annotation = currentSelectedAnnotation
            let targetPage = dragTargetPage
            let pendingBounds = dragPendingBounds
            let crossPageGroup = draggingCrossPageGroup

            currentSelectedAnnotation = nil
            dragTargetPage = nil
            dragPendingBounds = nil
            draggingCrossPageGroup.removeAll()
            draggingCrossPagePages.removeAll()

            if let annotation {
                annotation.shouldDisplay = true
            }

            guard let pdfView else { return }

            if overlay != nil {
                guard let annotation, let oldPage = annotation.page else { return }
                let finalPage = targetPage ?? oldPage
                let finalBounds = pendingBounds ?? annotation.bounds
                if oldPage !== finalPage {
                    oldPage.removeAnnotation(annotation)
                    annotation.bounds = finalBounds
                    finalPage.addAnnotation(annotation)
                    pdfView.annotationsChanged(on: oldPage)
                    pdfView.annotationsChanged(on: finalPage)
                } else {
                    pdfView.updateAnnotationBounds(annotation, to: finalBounds, forceTileRefresh: true)
                }
            } else if !crossPageGroup.isEmpty {
                crossPageGroup.forEach {
                    if $0.page != nil {
                        pdfView.refreshAnnotationRendering($0)
                    }
                }
            } else if let annotation, annotation.page != nil {
                pdfView.refreshAnnotationRendering(annotation)
            }
        }

        private func makeStampOverlay(for annotation: PDFAnnotation, on page: PDFPage, in view: PDFView) -> UIImageView? {
            guard let sealAnnotation = annotation as? SealPDFAnnotation,
                  let image = sealAnnotation.normalizedUpUIImage else {
                return nil
            }
            let overlay = UIImageView(image: image)
            overlay.contentMode = .scaleToFill
            overlay.isUserInteractionEnabled = false
            overlay.frame = view.convert(annotation.bounds, from: page)
            view.addSubview(overlay)
            return overlay
        }

        @objc func handleScaleChanged(_ notification: Notification) {
            scaleRefreshWorkItem?.cancel()
            let work = DispatchWorkItem { [weak self] in
                guard let pdfView = self?.pdfView else { return }
                for page in pdfView.visiblePages where !page.annotations.isEmpty {
                    pdfView.annotationsChanged(on: page)
                }
            }
            scaleRefreshWorkItem = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12, execute: work)
        }

        func syncSelection(_ annotation: PDFAnnotation?) {
            selectedStamp = annotation
        }

        func prioritizeAnnotationPinch(_ pinch: UIPinchGestureRecognizer, in view: UIView) {
            if let scroll = view as? UIScrollView { scroll.pinchGestureRecognizer?.require(toFail: pinch) }
            view.subviews.forEach { prioritizeAnnotationPinch(pinch, in: $0) }
        }

        private func stamp(at point: CGPoint, in view: PDFView) -> PDFAnnotation? {
            guard let page = view.page(for: point, nearest: false),
                  let annotation = page.annotation(at: view.convert(point, to: page)),
                  let type = annotation.type,
                  (type == "Stamp" || type == PDFAnnotationSubtype.stamp.rawValue),
                  parent.canMoveStamp?(annotation) ?? true else { return nil }
            return annotation
        }

        @objc func tapStamp(_ gesture: UITapGestureRecognizer) {
            guard let view = pdfView, let annotation = stamp(at: gesture.location(in: view), in: view) else { return }
            selectedStamp = annotation
            parent.onStampSelected?(annotation)
        }

        @objc func pinchStamp(_ gesture: UIPinchGestureRecognizer) {
            switch gesture.state {
            case .began:
                finishPinchGesture()
                finishDragGesture()
                guard let view = pdfView, let annotation = selectedStamp, annotation.page != nil else { return }
                pinchingAnnotation = annotation
                pinchBounds = annotation.bounds
                pinchPendingBounds = annotation.bounds
                parent.onStampEdit?(annotation)
                parent.onStampSelected?(annotation)
                if let currentPage = annotation.page,
                   let overlay = makeStampOverlay(for: annotation, on: currentPage, in: view) {
                    pinchOverlayView?.removeFromSuperview()
                    pinchOverlayView = overlay
                    annotation.shouldDisplay = false
                    view.annotationsChanged(on: currentPage)
                }
            case .changed:
                guard let annotation = pinchingAnnotation else { return }
                guard let view = pdfView, let page = annotation.page else {
                    finishPinchGesture()
                    return
                }
                let newBounds = PDFStampGeometry.scaledBounds(pinchBounds, by: gesture.scale, on: page)
                if let overlay = pinchOverlayView {
                    pinchPendingBounds = newBounds
                    overlay.frame = view.convert(newBounds, from: page)
                } else {
                    annotation.bounds = newBounds
                    view.annotationsChanged(on: page)
                }
            case .ended, .cancelled, .failed:
                finishPinchGesture()
            default: break
            }
        }
        
        // 初始化方法，接收父视图作为参数
        init(_ parent: PDFFileViewer) {
            self.parent = parent
        }

        func prioritizeAnnotationPan(_ pan: UIPanGestureRecognizer, in view: UIView) {
            if let scroll = view as? UIScrollView {
                scroll.panGestureRecognizer.require(toFail: pan)
            }
            view.subviews.forEach { prioritizeAnnotationPan(pan, in: $0) }
        }

        public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let view = pdfView else { return false }
            if gestureRecognizer is UIPinchGestureRecognizer {
                guard let selected = selectedStamp, let page = selected.page,
                      (parent.canMoveStamp?(selected) ?? true),
                      !CrossPageSeal.isCrossPage(selected),
                      gestureRecognizer.numberOfTouches >= 2 else { return false }
                return (0..<gestureRecognizer.numberOfTouches).allSatisfy {
                    selected.bounds.contains(view.convert(gestureRecognizer.location(ofTouch: $0, in: view), to: page))
                }
            }
            return stamp(at: gestureRecognizer.location(in: view), in: view) != nil
        }

        // 处理注释拖动手势的方法
        @objc
        func didPanAnnotation(sender: UIPanGestureRecognizer) {
            // 获取PDF视图
            guard let pdfView = pdfView else { return }
            // 获取手势在PDF视图中的位置
            let touchLocation = sender.location(in: pdfView)

            // 根据手势状态处理不同逻辑
            switch sender.state {
            case .began:
                finishPinchGesture()
                finishDragGesture()
                // 手势开始：直接复用 stamp(at:in:) 查找可拖动印章注释
                guard let annotation = stamp(at: touchLocation, in: pdfView),
                      let page = annotation.page else {
                    return
                }
                let locationOnPage = pdfView.convert(touchLocation, to: page)
                currentSelectedAnnotation = annotation
                selectedStamp = annotation
                if CrossPageSeal.isCrossPage(annotation) {
                    // 骑缝章整组移动：仅在 .began 时扫描并缓存同组切片与所在页面，避免拖动帧遍历全文档
                    let siblings = CrossPageSeal.siblings(of: annotation, in: pdfView.document)
                    draggingCrossPageGroup = siblings
                    draggingCrossPagePages = Set(siblings.compactMap { $0.page })
                    siblings.forEach { parent.onStampEdit?($0) }
                } else {
                    draggingCrossPageGroup = []
                    draggingCrossPagePages = []
                    parent.onStampEdit?(annotation)
                }
                parent.onStampSelected?(annotation)
                let pageOffset = CGPoint(x: locationOnPage.x - annotation.bounds.midX,
                                         y: locationOnPage.y - annotation.bounds.midY)
                dragOffset = pageOffset
                let rot = PDFStampGeometry.normalizedRotation(page)
                dragSourceRotation = rot
                dragVisualSize = PDFStampGeometry.visualSize(of: annotation.bounds.size, rotation: rot)
                dragVisualOffset = PDFStampGeometry.visualVector(fromPage: pageOffset, rotation: rot)
                if draggingCrossPageGroup.isEmpty,
                   let overlay = makeStampOverlay(for: annotation, on: page, in: pdfView) {
                    dragOverlayView?.removeFromSuperview()
                    dragOverlayView = overlay
                    dragTargetPage = page
                    dragPendingBounds = annotation.bounds
                    annotation.shouldDisplay = false
                    pdfView.annotationsChanged(on: page)
                }

            case .changed:
                // 手势变化（拖动中）：移动注释位置
                guard let annotation = currentSelectedAnnotation else {
                    return
                }
                guard annotation.page != nil else {
                    finishDragGesture()
                    return
                }

                // 骑缝章切片固定在页面边缘，只允许整组沿视觉垂直方向移动
                if CrossPageSeal.isCrossPage(annotation), let stripPage = annotation.page {
                    let location = pdfView.convert(sender.location(in: pdfView), to: stripPage)
                    let targetCenter = CGPoint(x: location.x - dragOffset.x, y: location.y - dragOffset.y)
                    let currentCenter = CGPoint(x: annotation.bounds.midX, y: annotation.bounds.midY)
                    let visualDelta = CrossPageSeal.visualDeltaY(on: stripPage, from: currentCenter, to: targetCenter)
                    if CrossPageSeal.moveGroup(draggingCrossPageGroup, by: visualDelta * stripPage.effectiveUserUnit) != 0 {
                        let visibleSet = Set(pdfView.visiblePages)
                        for page in draggingCrossPagePages where visibleSet.contains(page) {
                            pdfView.annotationsChanged(on: page)
                        }
                    }
                    return
                }
                // 获取当前手势位置
                let newTouchLocation = sender.location(in: pdfView)
                
                // 获取新位置所在的页面
                guard let candidatePage = pdfView.page(for: newTouchLocation, nearest: true) else {
                    return
                }
                
                let oldPage = dragTargetPage ?? annotation.page
                let targetPage: PDFPage
                if let oldPage, oldPage !== candidatePage {
                    let oldRot = PDFStampGeometry.normalizedRotation(oldPage)
                    let newRot = PDFStampGeometry.normalizedRotation(candidatePage)
                    // 已保存重开的系统印章保留固定朝向的 /AP 外观流，禁止跨向不同旋转角度的页面
                    if !(annotation is SealPDFAnnotation) && newRot != oldRot {
                        targetPage = oldPage
                    } else {
                        targetPage = candidatePage
                    }
                } else {
                    targetPage = candidatePage
                }

                let targetRot = PDFStampGeometry.normalizedRotation(targetPage)
                let locationOnPage = pdfView.convert(newTouchLocation, to: targetPage)
                let pageOffset = PDFStampGeometry.pageVector(fromVisual: dragVisualOffset, rotation: targetRot)
                let currentBounds = dragPendingBounds ?? annotation.bounds
                let targetSize: CGSize
                if oldPage !== targetPage {
                    targetSize = PDFStampGeometry.pageBoundsSize(forVisualSize: dragVisualSize, rotation: targetRot)
                } else {
                    targetSize = currentBounds.size
                }
                let rawBounds = CGRect(
                    x: locationOnPage.x - pageOffset.x - (targetSize.width / 2),
                    y: locationOnPage.y - pageOffset.y - (targetSize.height / 2),
                    width: targetSize.width,
                    height: targetSize.height
                )
                let clamped = PDFStampGeometry.clampedBounds(rawBounds, inside: targetPage)

                if let overlay = dragOverlayView {
                    dragTargetPage = targetPage
                    dragPendingBounds = clamped
                    overlay.frame = pdfView.convert(clamped, from: targetPage)
                    return
                }

                if oldPage !== targetPage {
                    oldPage?.removeAnnotation(annotation)
                    annotation.bounds = clamped
                    targetPage.addAnnotation(annotation)
                    if let oldPage {
                        pdfView.annotationsChanged(on: oldPage)
                    }
                } else {
                    annotation.bounds = clamped
                }
                pdfView.annotationsChanged(on: targetPage)
                
                // 打印移动位置信息
                
            case .ended, .cancelled, .failed:
                // 手势结束/取消/失败：移除覆盖层并一次性提交最终位置与 tile 刷新
                finishDragGesture()

            default:
                break
            }
        }
    }
}

