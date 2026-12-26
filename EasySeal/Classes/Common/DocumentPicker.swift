//
//  DocumentPicker.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import SwiftUI
import UniformTypeIdentifiers

struct DocumentPicker: UIViewControllerRepresentable {
    typealias UIViewControllerType = UIDocumentPickerViewController
    var callback: (URL?) -> ()
    private let onDismiss: () -> Void
    private let contentTypes: [UTType]

    init(contentTypes: [UTType] = [.pdf], callback: @escaping (URL?) -> (), onDismiss: @escaping () -> Void) {
        self.contentTypes = contentTypes
        self.callback = callback
        self.onDismiss = onDismiss
    }

    func makeCoordinator() -> DocumentPicker.Coordinator {
        DocumentPicker.Coordinator(parent: self)
    }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: contentTypes)
        picker.allowsMultipleSelection = false
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {
    }
}

extension DocumentPicker {
    class Coordinator: NSObject, UIDocumentPickerDelegate {
        var parent: DocumentPicker

        init(parent: DocumentPicker) {
            self.parent = parent
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            parent.onDismiss()
            parent.callback(urls.first)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            parent.onDismiss()
        }
    }
}
