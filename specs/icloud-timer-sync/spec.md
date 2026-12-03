## Purpose
Define how countdown timer data is synced across a user's devices via iCloud, so timers stay consistent between installs without manual backup/restore.

## Requirements

### Requirement: Timers sync to iCloud on every save
The main app SHALL write the current timer list to `NSUbiquitousKeyValueStore`, alongside its existing App Group `UserDefaults` write, every time timers are saved. The synced payload SHALL include a last-modified timestamp in addition to the timer array.

#### Scenario: Timer is added, edited, deleted, or reordered
- **WHEN** any mutation to the timer list is persisted locally
- **THEN** the same timer list, with an updated last-modified timestamp, is written to `NSUbiquitousKeyValueStore`

#### Scenario: iCloud key-value store synchronize is requested
- **WHEN** a sync write completes
- **THEN** the app calls `NSUbiquitousKeyValueStore.default.synchronize()` to request prompt delivery to other devices

### Requirement: Remote iCloud changes are adopted when newer than local data
When the app receives an `NSUbiquitousKeyValueStore.didChangeExternallyNotification` (or checks iCloud on launch/foreground), it SHALL compare the remote payload's last-modified timestamp to the local last-modified timestamp and adopt the remote timer list only if it is strictly newer, replacing the in-memory and App Group-cached timer list.

#### Scenario: Remote change is newer than local data
- **WHEN** an external change notification arrives with a last-modified timestamp later than the local timestamp
- **THEN** the app replaces its in-memory timer list with the remote list, writes it to the App Group `UserDefaults` cache, and reloads widget timelines

#### Scenario: Remote change is older than or equal to local data
- **WHEN** an external change notification arrives with a last-modified timestamp that is not newer than the local timestamp
- **THEN** the app makes no change to its in-memory timer list or the App Group cache

#### Scenario: App launches and iCloud already has a newer list from another device
- **WHEN** the app launches and reads an iCloud payload whose last-modified timestamp is newer than the locally cached timestamp
- **THEN** the app adopts the iCloud list before the home screen is shown to the user

### Requirement: First sync pushes existing local data instead of discarding it
When the app checks iCloud and finds no existing synced payload (a fresh install, or the first launch after this feature ships), it SHALL treat the local timer list as authoritative and push it to `NSUbiquitousKeyValueStore` rather than treating the absence of remote data as "remote wins."

#### Scenario: Device has local timers and iCloud has no synced payload yet
- **WHEN** the app checks `NSUbiquitousKeyValueStore` and finds no existing timer payload
- **THEN** the app writes its current local timer list to `NSUbiquitousKeyValueStore` and does not clear its local list

#### Scenario: Fresh install with no local timers and an existing iCloud payload
- **WHEN** a newly installed app with an empty local timer list finds an existing iCloud payload
- **THEN** the app adopts the iCloud timer list and caches it in the App Group `UserDefaults` store

### Requirement: Sync degrades silently when iCloud is unavailable
If `NSUbiquitousKeyValueStore` is unavailable (iCloud signed out, disabled for the app, or a write/read fails), the app SHALL continue to function using only local App Group `UserDefaults` storage, with no error shown to the user and no crash.

#### Scenario: iCloud account is signed out
- **WHEN** the user is not signed into iCloud on the device
- **THEN** the app saves, loads, and displays timers normally using local storage, and no sync-related error is shown

#### Scenario: iCloud key-value store write is rejected (e.g., quota)
- **WHEN** a write to `NSUbiquitousKeyValueStore` fails or is rejected
- **THEN** the local App Group save still succeeds and the app continues operating normally

### Requirement: Widget behavior is unaffected by iCloud sync
The widget extension SHALL continue to read timer data only from the App Group `UserDefaults` cache and SHALL require no new entitlement or code to support iCloud sync; all iCloud reads/writes SHALL be performed by the main app only.

#### Scenario: Widget renders after a remote sync update
- **WHEN** the main app adopts a newer remote timer list and updates the App Group cache
- **THEN** the widget's next timeline request reads the updated cache exactly as it would for a local edit, with no widget-side sync logic involved
