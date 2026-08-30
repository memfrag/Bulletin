//
//  Copyright © 2026 Martin Johannesson. All rights reserved.
//

// Compiled only into the Mac app. The shared code lives in "All Platforms".
#if os(macOS)

import Foundation

extension Bundle {
    
    var copyright: String? {
        func string(for key: String) -> String? {
            object(forInfoDictionaryKey: key) as? String
        }
        return string(for: "NSHumanReadableCopyright")
    }
}

#endif // os(macOS)
