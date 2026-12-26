//
//  ESTabContentView.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import SwiftUI

extension Notification.Name {
    static let showDocumentsAfterSigning = Notification.Name("showDocumentsAfterSigning")
}

// 定义标签页内容视图结构体，遵循View协议
struct ESTabContentView: View {
    #if DEBUG
    @AppStorage(SealLanguage.previewKey) private var previewLanguage = ""
    @Environment(\.locale) private var systemLocale
    #endif

    // 用于跟踪当前选中标签页的状态变量，默认选中第0项
    @State private var selection = 0
    
    // 视图的主体内容
    var body: some View {
        tabBarView
            #if DEBUG
            .id(previewLanguage)
            .environment(\.locale, SealLanguage(rawValue: previewLanguage).map { Locale(identifier: $0.rawValue) } ?? systemLocale)
            .environment(\.layoutDirection, (SealLanguage(rawValue: previewLanguage)?.isRTL == true) ? .rightToLeft : (SealLanguage.current.isRTL ? .rightToLeft : .leftToRight))
            .onChange(of: previewLanguage) { _, _ in ESDataManager.shared.preloadFonts(force: true) }
            #endif
            .onReceive(NotificationCenter.default.publisher(for: .showDocumentsAfterSigning)) { _ in
                selection = 2
            }
    }
    
    // TabView 的具体定义（各子 Tab 内部已包含独立的 NavigationView，避免外层重复嵌套 NavigationStack）
    private var tabBarView: some View {
        TabView(selection: $selection){
            // 标签页...
            SealListView()
                .tabItem {
                    VStack {
                        Image(systemName: "star.circle")
                        Text("Seals".localized())
                    }
                }
                .tag(0)

            SignatureListView()
                .tabItem {
                    VStack {
                        Image(systemName: "pencil.and.scribble")
                        Text("Signatures".localized())
                    }
                }
                .tag(1)
            
            DocumentListView()
                .tabItem {
                    VStack {
                        Image(systemName: "tray.full")
                        Text("Files".localized())
                    }
                }
                .tag(2)
            
            SettingView()
                .tabItem {
                    VStack {
                        Image(systemName: "gearshape.fill")
                        Text("Settings".commonLocalize())
                    }
                }
                .tag(3)
        }
        .accentColor(Color(UIColor.appTintColor))
    }
}

// MARK: - 预览
struct ESTabContentView_Previews: PreviewProvider {
    static var previews: some View {
        ESTabContentView()
            .environmentObject(ESDataManager.shared)
    }
}
