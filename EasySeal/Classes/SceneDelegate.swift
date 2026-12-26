//
//  SceneDelegate.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import UIKit
import SwiftUI

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?


    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        // Use this method to optionally configure and attach the UIWindow `window` to the provided UIWindowScene `scene`.
        // If using a storyboard, the `window` property will automatically be initialized and attached to the scene.
        // This delegate does not imply the connecting scene or session are new (see `application:configurationForConnectingSceneSession` instead).

        // Create the SwiftUI view that provides the window contents.
        
        let contentView = LaunchContainerView().environmentObject(ESDataManager.shared)

        // Use a UIHostingController as window root view controller.
        if let windowScene = scene as? UIWindowScene {
            let window = UIWindow(windowScene: windowScene)
            window.rootViewController = UIHostingController(rootView: contentView)
            
            #if targetEnvironment(macCatalyst)
            windowScene.sizeRestrictions?.minimumSize = CGSize(width: 900, height: 640)
            #endif
            
            self.window = window
            window.makeKeyAndVisible()
        }
    }

}


private struct LaunchContainerView: View {
    private static let hasShownLaunchInSession: Bool = {
        let env = ProcessInfo.processInfo.environment
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        let isDebugBypass = args.contains("-FASTLANE_SNAPSHOT") || args.contains("-DebugSealPreviewLanguage")
        #else
        let isDebugBypass = false
        #endif
        return UIAccessibility.isReduceMotionEnabled
            || env["XCTestConfigurationFilePath"] != nil
            || isDebugBypass
    }()

    @State private var showingLaunch = !Self.hasShownLaunchInSession
    @State private var started = false
    @State private var stampY: CGFloat = 560
    @State private var impressionOpacity = 0.0

    var body: some View {
        ZStack {
            // Pre-mount home view on frame 1 so there is zero layout delay when launch overlay fades out.
            ESTabContentView()

            if showingLaunch {
                ZStack {
                    Color(red: 0.988, green: 0.949, blue: 0.925).ignoresSafeArea()
                    GeometryReader { geometry in
                        let scale = min(geometry.size.width / 1024, geometry.size.height / 1536)
                        let width = 1024 * scale
                        let height = 1536 * scale
                        ZStack(alignment: .topLeading) {
                            Image("LaunchPaper").resizable().frame(width: width, height: height)
                            Image("LaunchImpression").resizable().frame(width: width, height: height)
                                .opacity(impressionOpacity)
                            Image("LaunchStamp3D").resizable()
                                .frame(width: width * 0.62, height: height * 0.62)
                                .position(x: 590 * scale, y: stampY * scale)
                        }
                        .frame(width: width, height: height)
                        .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                    }
                    .ignoresSafeArea()
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .transition(.opacity)
            }
        }
        .onAppear(perform: startLaunch)
    }

    private func startLaunch() {
        guard showingLaunch, !started else { return }
        started = true
        let launchDuration: TimeInterval = 2.0
        let fadeOutDuration: TimeInterval = 0.16

        withAnimation(.easeIn(duration: 0.16)) {
            stampY = 720
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            withAnimation(.linear(duration: 0.08)) { impressionOpacity = 1 }
            withAnimation(.easeOut(duration: 0.16)) { stampY = 625 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + (launchDuration - fadeOutDuration)) {
            withAnimation(.easeOut(duration: fadeOutDuration)) { showingLaunch = false }
        }
    }
}
