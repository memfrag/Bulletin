//
//  Copyright © 2026 Martin Johannesson. All rights reserved.
//

// Compiled only into the iOS app. The shared code lives in "All Platforms".
#if os(iOS)

import SwiftUI

/// Everything the Mac keeps in its menu bar, on the one device that has none.
///
/// The Mac reaches these through `BulletinCommands` — the File menu, the
/// Articles menu, `Settings…`. iOS has no menu bar, so without this the app
/// would simply have no way to import an OPML file or mark a stream read.
struct SidebarToolbarMenu: View {

    @Environment(Library.self) private var library

    @Binding var isPresentingSettings: Bool

    var body: some View {
        Menu {
            Button {
                library.markAllRead(in: library.selectedItem)
            } label: {
                Label {
                    Text("Mark All as Read", comment: "Mark every article in the current stream read")
                } icon: {
                    Image(systemName: "checkmark.circle")
                }
            }

            Button {
                // A new stream starts from whatever is in the search field,
                // which is how most of them will begin.
                library.editingStream = nil
                library.isPresentingStreamEditor = true
            } label: {
                Label {
                    Text("Save Search as Stream…", comment: "Create a saved stream")
                } icon: {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                }
            }

            Section {
                Button {
                    library.isPresentingOPMLImporter = true
                } label: {
                    Label {
                        Text("Import Subscriptions…", comment: "Import an OPML file")
                    } icon: {
                        Image(systemName: "square.and.arrow.down")
                    }
                }

                Button {
                    library.isPresentingOPMLExporter = true
                } label: {
                    Label {
                        Text("Export Subscriptions…", comment: "Export an OPML file")
                    } icon: {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }

            Section {
                Button {
                    isPresentingSettings = true
                } label: {
                    Label {
                        Text("Settings…", comment: "Opens the settings screen")
                    } icon: {
                        Image(systemName: "gear")
                    }
                }
            }
        } label: {
            Label {
                Text("More", comment: "Sidebar overflow menu")
            } icon: {
                Image(systemName: "ellipsis.circle")
            }
        }
    }
}

#endif // os(iOS)
