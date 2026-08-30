//
//  Copyright © 2026 Martin Johannesson. All rights reserved.
//

// Compiled only into the Mac app. The shared code lives in "All Platforms".
#if os(macOS)

import Foundation

extension Bundle {
    
    var version: String {
        infoDictionary?["CFBundleShortVersionString"] as? String ?? "N/A"
    }
    
    var buildVersion: String {
        infoDictionary?["CFBundleVersion"] as? String ?? "N/A"
    }
}

#endif // os(macOS)
