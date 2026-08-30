//
//  Copyright © 2026 Martin Johannesson. All rights reserved.
//

// Compiled only into the iOS app. The shared code lives in "All Platforms".
#if os(iOS)

import SwiftUI
import AppDesign

@main
struct BulletinApp: App {

    init() {
        AppDesign.apply()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .appEnvironment(.default)
        }
    }
}

#endif // os(iOS)
