//
//  Copyright © 2026 Martin Johannesson. All rights reserved.
//

// Compiled only into the iOS app. The shared code lives in "All Platforms".
#if os(iOS)

import SwiftUI
import SwiftData

/// Settings, as a screen rather than a window.
///
/// The Mac's `Settings` scene has no iOS counterpart, so the same three panes
/// are stacked into one scrolling screen instead of tabs. On a phone, tabs
/// inside a modal would be a second navigation layer for three short forms.
struct SettingsScreen: View {

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                NavigationLink {
                    GeneralSettingsPane()
                        .navigationTitle(Text("General", comment: "Settings screen title"))
                        .navigationBarTitleDisplayMode(.inline)
                } label: {
                    Label {
                        Text("General", comment: "Settings section")
                    } icon: {
                        Image(systemName: "gear")
                    }
                }

                NavigationLink {
                    ReadingSettingsPane()
                        .navigationTitle(Text("Reading", comment: "Settings screen title"))
                        .navigationBarTitleDisplayMode(.inline)
                } label: {
                    Label {
                        Text("Reading", comment: "Settings section")
                    } icon: {
                        Image(systemName: "text.alignleft")
                    }
                }

                NavigationLink {
                    FeedHealthScreen()
                } label: {
                    Label {
                        Text("Feeds", comment: "Settings section")
                    } icon: {
                        Image(systemName: "antenna.radiowaves.left.and.right")
                    }
                }

                Section {
                    LabeledContent {
                        Text(verbatim: AppVersion.appVersionString ?? "")
                            .foregroundStyle(.secondary)
                    } label: {
                        Text("Version", comment: "Settings row")
                    }
                }
            }
            .navigationTitle(Text("Settings", comment: "Settings screen title"))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Text("Done", comment: "Dismisses the settings screen")
                    }
                }
            }
        }
    }
}

// MARK: - Feed Health

/// The health table, given the room a phone can spare.
///
/// `Table` needs horizontal space that an iPhone does not have, so the same
/// data is shown as a list here. `FeedHealthView` stays the Mac's version.
private struct FeedHealthScreen: View {

    @Query(sort: \Feed.title) private var feeds: [Feed]

    private var ordered: [Feed] { feeds.sortedByHealth }

    var body: some View {
        List {
            Section {
                ForEach(ordered) { feed in
                    FeedHealthRow(feed: feed)
                }
            } footer: {
                Text("A feed is marked as failing only after several attempts in a row, so a server having a bad day does not look like a problem to act on. Pulling to refresh always retries everything, backoff included.",
                     comment: "Explanation under the feed health list")
            }
        }
        .overlay {
            if feeds.isEmpty {
                ContentUnavailableView {
                    Label("No Subscriptions", systemImage: "tray")
                } description: {
                    Text("Nothing to report yet.", comment: "Feed health empty state")
                }
            }
        }
        .navigationTitle(Text("Feed Health", comment: "Feed health screen title"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct FeedHealthRow: View {

    let feed: Feed

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            FeedHealthIcon(feed: feed)

            VStack(alignment: .leading, spacing: 2) {
                Text(feed.displayTitle)
                    .lineLimit(1)

                Group {
                    if let message = feed.lastFailureMessage {
                        Text(message)
                    } else if let lastFetchedAt = feed.lastFetchedAt {
                        Text(lastFetchedAt, format: .relative(presentation: .named))
                    } else {
                        Text("Never checked", comment: "Feed has never been fetched")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            }
        }
    }
}

#endif // os(iOS)
