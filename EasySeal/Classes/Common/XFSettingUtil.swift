//
//  XFSettingUtil.swift
//  EasySeal
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import Foundation
import UIKit

extension String {
    func commonLocalize() -> String {
        return self.localized(tableName: "XFCommonLocalizable")
    }
}

class XFSettingUtil {
//https://developer.apple.com/library/archive/documentation/MacOSX/Conceptual/BPInternational/LocalizingYourApp/LocalizingYourApp.html#//apple_ref/doc/uid/10000171i-CH5-SW21

    // key 如 NSPhotoLibraryUsageDescription  详见 https://developer.apple.com/library/archive/documentation/General/Reference/InfoPlistKeyReference/Articles/CocoaKeys.html#//apple_ref/doc/uid/TP40009251-SW1
    static func localizedInforStringForKey(_ key: String) -> String? {
        guard let localizedInfoDictionary = Bundle.main.localizedInfoDictionary, let value = localizedInfoDictionary[key] as? String else {
            return nil
        }
        return value
    }

    static func appVersion() -> String {
        // swiftlint:disable:next force_cast
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as! String
        // swiftlint:disable:next force_cast
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as! String
        return "\(version)(\(build))"
    }

    static func appName() -> String {
        let  key = "CFBundleDisplayName"
        if let name = localizedInforStringForKey(key) {
            return name
        }

        if let inforDictionary = Bundle.main.infoDictionary, let name = inforDictionary[key] as? String {
            return name
        }

        // swiftlint:disable:next force_cast
      return Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as! String
    }

    static func copyrightText() -> String {
        if let copyright = localizedInforStringForKey("NSHumanReadableCopyright") {
            return copyright
        }

        return "Copyright © EasySeal Contributors. Licensed under GPL-3.0."
    }
    
    static func rateAppWithId(_ appId: String, completion: @escaping ((_ success: Bool) -> Void)) {
        #if targetEnvironment(macCatalyst)
        let urlString = "https://apps.apple.com/app/id\(appId)?action=write-review"
        #else
        let urlString = "itms-apps://itunes.apple.com/app/id\(appId)?mt=8&action=write-review"
        #endif
        guard let url = URL(string: urlString) else {
            completion(false)
            return
        }
        UIApplication.shared.open(url, options: [:], completionHandler: completion)
    }
}
