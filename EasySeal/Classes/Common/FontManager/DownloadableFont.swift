import CoreText
import os
import UIKit

extension UIFont {
    static func preload(name: String, completion: (() -> Void)? = nil) {
        guard UIFont(name: name, size: 1) == nil else {
            completion?()
            return
        }
        let finished = OSAllocatedUnfairLock(initialState: false)
        let descriptor = CTFontDescriptorCreateWithNameAndSize(name as CFString, 1)
        CTFontDescriptorMatchFontDescriptorsWithProgressHandler([descriptor] as CFArray, nil) { state, _ in
            if state == .didFinish || state == .didFailWithError {
                let shouldNotify = finished.withLock { done -> Bool in
                    guard !done else { return false }
                    done = true
                    return true
                }
                if shouldNotify {
                    completion?()
                }
            }
            return true
        }
    }
}
