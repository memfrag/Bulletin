//
//  Copyright © 2026 Martin Johannesson. All rights reserved.
//

import Foundation
import SwiftData

/// The app's two SwiftData stores.
///
/// Splitting them is what makes "sync my subscriptions and reading state, but
/// not gigabytes of article text" expressible at all: CloudKit mirroring is a
/// property of a `ModelConfiguration`, not of an individual model.
///
/// - **Synced store** — feeds, folders, tags, streams, article metadata and
///   status. Mirrored to CloudKit.
/// - **Local store** — article bodies and fetch bookkeeping. Never leaves the
///   machine.
///
/// The synced models are written to CloudKit's constraints from the start —
/// every property optional or defaulted, no unique attributes — even while
/// mirroring is off, because retrofitting those constraints later is a
/// migration through CloudKit rather than a local one.
///
enum BulletinModelContainer {

    /// Models that sync.
    static let syncedModels: [any PersistentModel.Type] = [
        Feed.self,
        Folder.self,
        Article.self,
        ArticleStatus.self,
        Tag.self,
        Stream.self
    ]

    /// Models that stay on this machine.
    static let localModels: [any PersistentModel.Type] = [
        ArticleBody.self,
        FeedFetchState.self
    ]

    /// Whether the synced store mirrors to CloudKit.
    ///
    /// On by default, on every platform. The schema was written to CloudKit's
    /// constraints from the first commit — every property optional or
    /// defaulted, no uniqueness — and `CloudKitSchemaTests` fails the build if
    /// that stops being true, so this is a flag rather than a migration.
    ///
    /// - Note: The app will not launch if the entitlements name a container
    ///   that does not exist, so this travels with the entitlement keys in
    ///   `Bulletin/macOS/Bulletin.entitlements` and
    ///   `Bulletin/iOS/Bulletin-iOS.entitlements`.
    static let isCloudKitMirroringEnabled = true

    static func make(inMemory: Bool = false) throws -> ModelContainer {

        if !inMemory {
            try makeStoreDirectory()
        }

        let schema = Schema(syncedModels + localModels)

        // An in-memory store has nothing to mirror and no container to mirror
        // into: tests run without the app's entitlements, so asking for
        // CloudKit there only produces setup failures in the log.
        let mirrors = isCloudKitMirroringEnabled && !inMemory

        let synced = ModelConfiguration(
            "Synced",
            schema: Schema(syncedModels),
            isStoredInMemoryOnly: inMemory,
            cloudKitDatabase: mirrors ? .automatic : .none
        )

        let local = ModelConfiguration(
            "Local",
            schema: Schema(localModels),
            isStoredInMemoryOnly: inMemory,
            cloudKitDatabase: .none
        )

        return try ModelContainer(for: schema, configurations: synced, local)
    }

    /// Makes sure the directory the two stores live in exists.
    ///
    /// A named `ModelConfiguration` puts its store in Application Support and
    /// does not create that directory. On the Mac it is always there; in a
    /// fresh iOS container it is not, and both stores fail to open with a
    /// `file-write-create denied` that reads like a sandbox problem and is in
    /// fact a missing folder.
    private static func makeStoreDirectory() throws {
        _ = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
    }
}
