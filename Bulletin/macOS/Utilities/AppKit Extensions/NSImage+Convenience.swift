//
//  Copyright © 2026 Martin Johannesson. All rights reserved.
//

// Compiled only into the Mac app. The shared code lives in "All Platforms".
#if os(macOS)

import AppKit

public extension NSImage {
    
    convenience init(requiredNamed name: String) {
        // swiftlint:disable:next force_unwrapping
        self.init(named: name)!
    }
}

#endif // os(macOS)
