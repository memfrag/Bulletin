//
//  Copyright © 2026 Martin Johannesson. All rights reserved.
//

// Compiled only into the Mac app. The shared code lives in "All Platforms".
#if os(macOS)

import SwiftUI

struct HelpCommands: Commands {
    
    @Environment(\.openWindow) private var openWindow
            
    var body: some Commands {
        CommandGroup(replacing: .help) {
            Button {
                openWindow(id: HelpWindow.windowID)
            } label: {
                Text("\(Bundle.main.name) Help")
            }
        }
    }
}

#endif // os(macOS)
