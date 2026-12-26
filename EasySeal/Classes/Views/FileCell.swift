//
//  FileCell.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import SwiftUI

struct FileCell: View {
    @ObservedObject var item: PDFFileItem
    @State private var thumbnail: UIImage?
    @State private var requestID = UUID()
    @State private var loadFailed = false

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                if let thumbnail = thumbnail {
                    Image(uiImage: thumbnail)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                } else if loadFailed {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundColor(.secondary)
                        .accessibility(label: Text("Unable to open PDF".localized()))
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .background(RoundedRectangle(cornerRadius: 6).stroke(Color.accentColor, lineWidth: 1))
        }
        .onAppear(perform: loadThumbnail)
        .onChange(of: item.modifyDate) { _, _ in loadThumbnail() }
        .onDisappear { requestID = UUID() }
    }

    private func loadThumbnail() {
        let request = UUID()
        requestID = request
        thumbnail = nil
        loadFailed = false
        item.loadThumbnail { image in
            guard requestID == request else { return }
            thumbnail = image
            loadFailed = image == nil
        }
    }
}

// Reuse the first-page thumbnail while PDFKit prepares the interactive document.
struct PDFLoadingPreview: View {
    @ObservedObject var item: PDFFileItem
    @State private var thumbnail: UIImage?

    var body: some View {
        GeometryReader { proxy in
            if let thumbnail = thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: proxy.size.width, height: proxy.size.height)
            }
        }
        .allowsHitTesting(false)
        .onAppear { item.loadThumbnail { thumbnail = $0 } }
    }
}

struct FileCell_Previews: PreviewProvider {
    static var previews: some View {
        FileCell(item: PDFFileItem.demo)
//            .aspectRatio(1, contentMode: .fill)
            .frame(width: 200, height: 300)
             
    }
}
