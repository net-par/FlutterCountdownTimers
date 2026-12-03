## Purpose
Define the automated test coverage required for recurrence, countdown formatting, timer compatibility, and expiry logic.

## Requirements

### Requirement: RecurrenceType enum contract is covered by unit tests
The unit test suite SHALL include tests that verify the `RecurrenceType` enum's raw values and `Codable` contract: each case encodes to its expected `String` raw value, known raw values decode to their matching cases, and decoding an unrecognized raw value fails.

#### Scenario: RecurrenceType encodes to expected raw string values
- **WHEN** each `RecurrenceType` case is encoded to JSON
- **THEN** the resulting string equals the case name (`"none"`, `"daily"`, `"weekly"`, `"monthly"`, `"yearly"`)

#### Scenario: RecurrenceType decodes from known raw string values
- **WHEN** each known raw string is decoded as `RecurrenceType`
- **THEN** the resulting case matches the expected enum value

#### Scenario: RecurrenceType decoding unknown raw value
- **WHEN** an unknown string (e.g., `"biweekly"`) is decoded as `RecurrenceType`
- **THEN** decoding fails rather than silently coercing the value to `.none`

### Requirement: CountdownTimer Codable backward compatibility is covered by unit tests
The unit test suite SHALL include tests that verify `CountdownTimer` decodes legacy JSON (lacking the `recurrence` key) without error and defaults `recurrence` to `.none`.

#### Scenario: CountdownTimer without recurrence key decodes successfully
- **WHEN** a `CountdownTimer` JSON object that has no `recurrence` key is decoded
- **THEN** decoding succeeds and the resulting timer has `recurrence == .none`

#### Scenario: CountdownTimer with recurrence key decodes correctly
- **WHEN** a `CountdownTimer` JSON object with `"recurrence": "weekly"` is decoded
- **THEN** the resulting timer has `recurrence == .weekly`

#### Scenario: CountdownTimer round-trips through encode and decode
- **WHEN** a `CountdownTimer` with `recurrence == .monthly` is encoded then decoded
- **THEN** the decoded timer has `recurrence == .monthly`

### Requirement: advanceExpiredRecurringTimers logic is covered by unit tests
The unit test suite SHALL include tests for `advanceExpiredRecurringTimers` (or equivalent logic) covering all four recurrence frequencies: daily, weekly, monthly, and yearly.

#### Scenario: Advancing a daily timer that is one period in the past
- **WHEN** a daily timer's `targetDate` is 1 day in the past
- **THEN** after advancing, `targetDate` is in the future and is exactly 1 day later than before

#### Scenario: Advancing a weekly timer that is one period in the past
- **WHEN** a weekly timer's `targetDate` is 7 days in the past
- **THEN** after advancing, `targetDate` is in the future and is exactly 7 days later than before

#### Scenario: Advancing a monthly timer that is one period in the past
- **WHEN** a monthly timer's `targetDate` is 1 month in the past
- **THEN** after advancing, `targetDate` is in the future and is exactly 1 calendar month later than before

#### Scenario: Advancing a yearly timer that is one period in the past
- **WHEN** a yearly timer's `targetDate` is 1 year in the past
- **THEN** after advancing, `targetDate` is in the future and is exactly 1 calendar year later than before

#### Scenario: Non-expired recurring timer is not modified
- **WHEN** any recurring timer's `targetDate` is still in the future
- **THEN** `targetDate` is not changed by the advance logic

### Requirement: Timer expiry detection logic is covered by unit tests
The unit test suite SHALL include tests that verify the expiry detection logic distinguishing expired non-recurring timers, future timers, and expired recurring timers — matching the three cases that gate navigation to the completion view.

#### Scenario: Expired non-recurring timer is detected as expired
- **WHEN** a timer with `recurrence == .none` has a `targetDate` in the past
- **THEN** the expiry check returns `true` (timer is expired and should show completion view)

#### Scenario: Future timer is not detected as expired
- **WHEN** a timer (recurring or not) has a `targetDate` in the future
- **THEN** the expiry check returns `false`

#### Scenario: Expired recurring timer is not treated as expired for completion view
- **WHEN** a timer with `recurrence != .none` has a `targetDate` in the past
- **THEN** the expiry check returns `false` (recurring timers never show the completion view)

### Requirement: Foreground recurrence and normalization behavior is covered by automated tests
The automated test suite SHALL verify that recurring timers advance when their target is reached while the app remains active, that app/widget display logic derives a future occurrence from a stale recurring date, and that edit/import persistence normalizes past recurring dates without changing past non-recurring dates or duplicate-id precedence. Time-dependent tests SHALL use an explicit reference time or controllable clock rather than wall-clock delays.

#### Scenario: Active recurring timer reaches its deadline
- **WHEN** the recurrence monitor is tested with a controllable clock advanced through the earliest recurring deadline
- **THEN** the timer advances to a future occurrence and persistence, notification-rescheduling, and widget-reload effects are requested once

#### Scenario: Past recurring edit and import are tested
- **WHEN** edited and imported recurring timers are normalized against a fixed reference time
- **THEN** each new accepted timer advances to the expected future occurrence while past non-recurring and duplicate local timers remain unchanged

### Requirement: App Store submission resources receive automated preflight verification
Automated preflight checks SHALL lint both privacy manifests, verify their target-specific API categories and reasons, inspect a fresh Release archive for one manifest in each executable bundle, and fail if internal `spec.md` documentation is present in the app or embedded extension package.

#### Scenario: Valid release package passes preflight
- **WHEN** preflight runs against a fresh Release archive with correct manifests and package exclusions
- **THEN** manifest linting, declaration assertions, and `spec.md` absence checks all pass

#### Scenario: Incorrect release package fails preflight
- **WHEN** either executable lacks its manifest, contains the wrong required-reason declaration, or packages `spec.md`
- **THEN** preflight fails with a message identifying the incorrect bundle or resource

### Requirement: Footer policy and support actions are covered by UI tests
The UI test suite SHALL verify that the home footer menu remains accessible and exposes Export Timers, Import Timers, Privacy Policy, and Support actions with stable accessibility identifiers.

#### Scenario: Footer menu actions are queried by UI automation
- **WHEN** the UI test opens the home footer menu
- **THEN** all four actions exist and are hittable without depending on an external browser response

### Requirement: Configurable countdown display policy is covered by automated tests
The automated suite SHALL cover the pure display-policy boundaries, default and persisted settings behavior, footer Settings access, and deterministic propagation to app and widget displays. Time-dependent cases SHALL use fixed remaining durations or explicit reference times.

#### Scenario: Unit tests cover disabled-policy boundaries
- **WHEN** formatter tests exercise just below 24 hours and exactly 24 hours with the preference off
- **THEN** they assert `HOURS` below the boundary and `DAYS` at the boundary

#### Scenario: Unit tests cover enabled-policy boundaries
- **WHEN** formatter tests exercise exactly 72 hours and just above 72 hours with the preference on
- **THEN** they assert `HOURS` at the boundary and `DAYS` above the boundary

#### Scenario: Unit tests preserve minutes and past behavior
- **WHEN** formatter tests exercise a positive duration below 60 minutes and a negative duration under both policies
- **THEN** they assert `MINUTES` and `Past` respectively

#### Scenario: Settings persistence tests cover missing and stored values
- **WHEN** tests initialize the settings store with an isolated defaults suite and then save and reload values
- **THEN** a missing key resolves to off and saved on and off values round-trip without using standard defaults

#### Scenario: UI test opens Settings from the footer
- **WHEN** UI automation opens the footer menu
- **THEN** Export Timers, Import Timers, Privacy Policy, Support, and Settings are hittable and Settings exposes the default-off toggle through stable identifiers

#### Scenario: App and widget fixtures use an explicit policy
- **WHEN** automated fixtures validate a 42-hour app, detail/share, or widget countdown
- **THEN** the fixture explicitly selects the enabled policy before expecting an hours-based display
