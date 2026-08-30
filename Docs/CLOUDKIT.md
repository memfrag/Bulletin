# iCloud sync

Sync is **on by default on every platform**. This describes what syncs, what
does not, and what to check when it misbehaves.

## What syncs

The `Synced` store configuration, mirrored automatically by SwiftData:

- Feeds and folders — the whole subscription tree
- Tags and streams
- Article metadata: title, author, dates, links, summary
- `ArticleStatus`: read, bookmarked, notes, tags

Subscribe on the Mac and the feed appears on the iPad, with its article
metadata, without the iPad ever having polled the publisher.

## What deliberately does not

The `Local` store configuration, opened with `cloudKitDatabase: .none`:

- `ArticleBody` — the extracted text of an article
- `FeedFetchState` — conditional GET validators and backoff bookkeeping

Bodies are large and re-derivable from the web, and syncing them would turn
iCloud into a content mirror. A second device lists the article from its
metadata and extracts the text itself when you open it. `CloudKitSchemaTests`
fails the build if `ArticleBody` ever ends up in the synced set.

Fetch state stays local because it describes a conversation between one device
and one server: another device's ETag is not yours to reuse.

## How it is wired

- `BulletinModelContainer.isCloudKitMirroringEnabled` is the switch. In-memory
  containers ignore it — tests run without the app's entitlements, and asking
  for CloudKit there only produces setup failures in the log.
- The container is `iCloud.pizza.martin.Bulletin`, named in both entitlements
  files. `cloudKitDatabase: .automatic` takes the first identifier from the
  entitlement, so those two have to agree.
- Both `Bulletin/macOS/Bulletin.entitlements` and
  `Bulletin/iOS/Bulletin-iOS.entitlements` carry the iCloud keys. They are
  separate files because the Mac's also holds Sparkle's mach-lookup
  exceptions, which mean nothing on iOS.

## What is in the entitlements files, and why

Xcode's capabilities editor rewrites both entitlements files and strips every
comment when it does, so the explanations live here instead.

**macOS** (`Bulletin/macOS/Bulletin.entitlements`)

| Key | Why |
| --- | --- |
| `icloud-services`, `icloud-container-identifiers` | Sync. `cloudKitDatabase: .automatic` takes its container from the first identifier, so this list and `BulletinModelContainer` have to agree. |
| `app-sandbox` | Required for distribution, and the reason the rest of this table exists. |
| `network.client` | Fetching feeds and article pages. |
| `files.user-selected.read-write` | Importing and exporting OPML. |
| `temporary-exception.mach-lookup.global-name` | Sparkle talks to its own installer over `-spks` and `-spki`. Without them a sandboxed app downloads an update and then fails to install it. |

**iOS** (`Bulletin/iOS/Bulletin-iOS.entitlements`) carries only the two iCloud
keys. iOS sandboxes every app and grants network access without an entitlement,
and Sparkle does not exist there.

## Signing

An iCloud entitlement needs a provisioning profile, which is what makes this
more than a flag:

- **Every configuration signs automatically**, including Mac Debug, which used
  to sign ad-hoc (`CODE_SIGN_IDENTITY = "-"`). An ad-hoc signature carries no
  profile, so the app would not launch at all.
- **Mac Release no longer pins `Developer ID Application`.** Under automatic
  signing the identity is not ours to choose: the archive is signed for
  development and `-exportArchive` re-signs it for Developer ID, which is what
  `scripts/ExportOptions.plist` asks for with `method: developer-id`.
- Both release scripts pass `-allowProvisioningUpdates` so Xcode can create and
  renew those profiles.

## The schema is CloudKit-legal, and stays that way

Every synced property is optional or defaulted, there are no uniqueness
constraints, and every relationship is optional. `CloudKitSchemaTests` walks the
real schema and fails the build if that stops being true. Dedup does not lean on
the database either — CloudKit has no uniqueness constraint, so `(feed, guid)`
dedup is enforced in `FeedStore` and tested there.

## Before shipping a release build

The first sync populates the CloudKit **development** schema from the model.
Deploy it to production from the CloudKit console, or the first release build
talks to an empty production database.

## Checking it works

Two devices on one iCloud account:

- Bookmark an article on A; it becomes bookmarked on B.
- Subscribe on A; the feed **and its article metadata** appear on B without B
  polling anything.
- Open an article on B whose text only A has fetched. B should extract it
  itself — **bodies must not cross**. If B shows the text instantly, something
  is syncing that should not be.

Locally, the store itself will tell you whether mirroring ever started:

```
sqlite3 ~/Library/Containers/pizza.martin.Bulletin/Data/Library/Application\ Support/Synced.store \
  "SELECT ZCKRECORDZONENAME FROM ANSCKRECORDZONEMETADATA;"
```

A row for `com.apple.coredata.cloudkit.zone` means setup reached the server and
succeeded. No `ANSCK*` tables at all means mirroring never started.

## Conflicts

Last-writer-wins per record, which needs no code. The conflicting field is
almost always `isRead`; two devices disagreeing about it is not interesting, and
the newer answer is the one the user acted on most recently. Nothing merges:
articles are immutable after ingest and status records are per-article, so two
devices editing the same field of the same record is the only conflict there is.
