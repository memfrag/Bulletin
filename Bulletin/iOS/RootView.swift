//
//  Copyright © 2026 Martin Johannesson. All rights reserved.
//

// Compiled only into the iOS app. The shared code lives in "All Platforms".
#if os(iOS)

import SwiftUI

/// The iOS window's root, and the owner of its reading session.
///
/// The Mac keeps the same things in `MainWindow`. They are separate because the
/// lifecycles genuinely differ: the Mac hangs its refresh on the app becoming
/// active and its flush on `applicationWillTerminate`, and iOS has neither —
/// it has a scene phase, and an app that is killed while backgrounded gets no
/// warning at all.
struct RootView: View {

    @Environment(AppSettings.self) private var settings
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var library = Library(modelContainer: AppEnvironment.default.modelContainer)

    var body: some View {
        Sidebar()
            .environment(library)
            .onOpenURL { url in
                SubscriptionInbox.shared.handle(url)
            }
            .onChange(of: SubscriptionInbox.shared.pendingURL) { _, url in
                guard url != nil else { return }
                library.isPresentingSubscribeSheet = true
            }
            .onChange(of: scenePhase) { _, phase in
                switch phase {
                case .active:
                    // The same rule as the Mac's activation refresh, hung on
                    // the only equivalent signal iOS offers.
                    Task { await library.refreshIfStale(olderThan: settings) }
                case .background, .inactive:
                    // iOS can kill a backgrounded app without another word, so
                    // batched reading state has to be written out on the way
                    // out rather than at some later "will terminate".
                    library.flushPendingWrites()
                @unknown default:
                    break
                }
            }
            .task {
                // On iPad all three columns are on screen, so opening on Unread
                // is right. On a phone the split view is a single stack, and a
                // preselected stream would land the user in an article list
                // with a back button, having never seen their subscriptions.
                if horizontalSizeClass == .compact {
                    library.selectedItem = nil
                }

                // Evict bodies past the retention window. Metadata is never
                // pruned, so search and streams stay complete either way.
                library.pruneBodies(retentionDays: settings.bodyRetentionDays)

                // Streams and search are answered from the index, so it has to
                // agree with the store before anything can be found.
                library.prepareIndex()

                await library.refreshAll()
            }
    }
}

#endif // os(iOS)
