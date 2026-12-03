## Purpose
Define how countdown timer data is shared between the main app and widget using the App Group container.

## Requirements

### Requirement: Main app writes timers to the shared App Group container
The main app's `TimerStore` SHALL write timer data to `UserDefaults(suiteName: appGroupID)` on every save, in addition to (or replacing) standard `UserDefaults`. The App Group identifier SHALL be `group.com.net-par.countdowntimers`, defined as a shared constant. In addition, the main app SHALL mirror the same timer data to `NSUbiquitousKeyValueStore` on every save, per the `icloud-timer-sync` capability, so the App Group cache and iCloud stay consistent.

#### Scenario: Timers are saved in the app
- **WHEN** `TimerStore.saveTimers()` is called
- **THEN** the encoded timer array is written to the App Group `UserDefaults` under the same key and mirrored to `NSUbiquitousKeyValueStore`

#### Scenario: App launches and loads timers
- **WHEN** `TimerStore.loadTimers()` is called on app launch
- **THEN** timers are read from the App Group `UserDefaults` container, and the app additionally checks `NSUbiquitousKeyValueStore` for a newer remote list per the `icloud-timer-sync` capability

### Requirement: Shared timer models remain backward compatible
The `CountdownTimer` model in the main app (`Item.swift`) SHALL include the `recurrence` field. Both the app and widget `CountdownTimer` types SHALL decode stored JSON that lacks the `recurrence` key without error, defaulting to `recurrence == .none`. This behavior SHALL be covered by automated unit tests.

#### Scenario: Legacy timer data decoded after app update
- **WHEN** the app is updated and loads existing timer JSON that has no `recurrence` field
- **THEN** all timers decode successfully with `recurrence == .none`

### Requirement: Widget reads timers from the shared App Group container
The widget's `TimelineProvider` SHALL read timer data from `UserDefaults(suiteName: appGroupID)` using the same key and encoding as the main app. The widget's `CountdownTimer` model (`Countdown Timers Widget/CountdownTimer.swift`) SHALL include the `recurrence` field with backward-compatible decoding so it does not crash when reading data written by an older app version.

#### Scenario: Widget timeline is generated
- **WHEN** WidgetKit requests a timeline
- **THEN** the provider reads timers from the App Group container and builds entries from that data

#### Scenario: App Group container is empty or unreadable
- **WHEN** no timer data is found in the App Group container
- **THEN** the widget shows its "no timer selected" placeholder without crashing

#### Scenario: Widget decodes timers written before recurrence was added
- **WHEN** the widget decodes a stored timer JSON object without a `recurrence` key
- **THEN** decoding succeeds and `recurrence` defaults to `.none`

### Requirement: App triggers widget timeline reload after every data change
After every call to `saveTimers()`, the main app SHALL call `WidgetCenter.shared.reloadAllTimelines()` so widgets reflect the latest data promptly.

#### Scenario: Timer is added, deleted, or reordered
- **WHEN** any mutation to the timer list is persisted
- **THEN** `WidgetCenter.shared.reloadAllTimelines()` is called before the function returns

### Requirement: App and widget share the countdown display preference
The app SHALL persist the 72-hour display preference under a shared key in the existing App Group `UserDefaults`, and the widget timeline provider SHALL read that same key. An absent value SHALL mean the preference is off. The app SHALL NOT fall back to standard `UserDefaults` if the App Group suite is unavailable.

#### Scenario: App saves an enabled preference
- **WHEN** the user turns on the 72-hour display preference
- **THEN** the Boolean value `true` is written under the shared App Group key

#### Scenario: Widget builds a timeline without a stored preference
- **WHEN** WidgetKit requests a timeline and the shared preference key is absent
- **THEN** the provider builds entries using the default-off under-one-day policy

#### Scenario: App Group suite is unavailable
- **WHEN** the app cannot open the configured App Group defaults suite
- **THEN** the preference remains default-off or in-memory and no value is read from or written to standard `UserDefaults`

### Requirement: Preference changes reload widget timelines
After a changed display preference is successfully persisted, the app SHALL call `WidgetCenter.shared.reloadAllTimelines()` so installed widgets can regenerate entries with the selected policy.

#### Scenario: User changes the display preference
- **WHEN** the persisted toggle value changes from off to on or from on to off
- **THEN** all widget timelines are requested to reload after the new value is saved

#### Scenario: Settings screen writes the current value again
- **WHEN** a settings interaction does not change the persisted Boolean value
- **THEN** the app does not require an additional widget timeline reload

### Requirement: Existing App Group data migrates automatically to the renamed container
On launch, before any store reads or writes the App Group `UserDefaults` suite, the app SHALL perform a one-time migration that copies every key from the previous App Group identifier (`group.com.theswensons.countdowntimers`) into the current one (`group.com.net-par.countdowntimers`), then record that the migration has run so it is never repeated. Both App Group identifiers SHALL remain declared in the app and widget entitlements so the previous container stays readable.

#### Scenario: Upgrading install with existing local data
- **WHEN** the app launches for the first time after this change ships, and the previous App Group container has saved timers, a display preference, or sync bookkeeping
- **THEN** all of that data is present under the current App Group container after migration, and the user sees no change to their timers or settings

#### Scenario: Fresh install with no previous App Group data
- **WHEN** the app launches for the first time on a device that has never had the previous App Group container populated
- **THEN** migration completes as a no-op and the app behaves as a normal fresh install

#### Scenario: Migration runs at most once
- **WHEN** the app is launched again after a successful migration
- **THEN** the migration step does not re-run and does not overwrite any data written to the current App Group container since the migration completed

#### Scenario: Widget reads only the current App Group container
- **WHEN** the widget's `TimelineProvider` requests a timeline
- **THEN** it reads from `group.com.net-par.countdowntimers` only, relying on the main app having already migrated any previous data
