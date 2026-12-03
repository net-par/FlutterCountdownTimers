## Purpose
Define recurring timer data, editing controls, notification scheduling, and foreground advancement behavior.

## Requirements

### Requirement: Timer supports a recurrence type
The `CountdownTimer` model SHALL include a `recurrence` property of type `RecurrenceType` with a default value of `.none`. `RecurrenceType` SHALL be a `String`-backed `Codable` enum with cases `none`, `daily`, `weekly`, `monthly`, and `yearly`. Decoding a stored timer that lacks the `recurrence` key SHALL succeed and produce `recurrence == .none`. These behaviors SHALL be covered by automated unit tests.

#### Scenario: Existing stored timer decoded after update
- **WHEN** a `CountdownTimer` JSON object without a `recurrence` key is decoded
- **THEN** decoding succeeds and the resulting timer has `recurrence == .none`

#### Scenario: New timer decoded with recurrence value
- **WHEN** a `CountdownTimer` JSON object with `"recurrence": "weekly"` is decoded
- **THEN** the resulting timer has `recurrence == .weekly`

### Requirement: Add/Edit timer screens include a recurrence picker
`AddTimerView` and `EditTimerView` SHALL each include a recurrence `Picker` (menu style) placed below the date picker. The picker SHALL offer options for None, Daily, Weekly, Monthly, and Yearly. It SHALL default to None for new timers and reflect the existing value when editing.

#### Scenario: Creating a new timer with recurrence
- **WHEN** the user opens Add Timer, selects a date, and sets recurrence to "Yearly"
- **THEN** the saved timer has `recurrence == .yearly`

#### Scenario: Editing an existing recurring timer
- **WHEN** the user opens Edit Timer for a timer with `recurrence == .monthly`
- **THEN** the recurrence picker shows "Monthly" pre-selected

#### Scenario: Changing recurrence to None
- **WHEN** the user edits a recurring timer and sets recurrence to "None"
- **THEN** the saved timer has `recurrence == .none` and behaves as a one-shot timer

### Requirement: Recurring timers use repeating OS-managed calendar notifications
When scheduling a notification for a timer with `recurrence != .none`, `TimerStore` SHALL use `UNCalendarNotificationTrigger` with `repeats: true` and date components matched at the appropriate granularity:
- `daily` → hour and minute
- `weekly` → weekday, hour, and minute
- `monthly` → day, hour, and minute
- `yearly` → month, day, hour, and minute

Timers with `recurrence == .none` SHALL continue to use `UNTimeIntervalNotificationTrigger` with `repeats: false`.

#### Scenario: Scheduling notification for a yearly recurring timer
- **WHEN** a timer with `recurrence == .yearly` and `targetDate` of July 4 at 9:00 AM is saved
- **THEN** a `UNCalendarNotificationTrigger` is scheduled matching month=7, day=4, hour=9, minute=0, repeats=true

#### Scenario: Scheduling notification for a one-shot timer
- **WHEN** a timer with `recurrence == .none` is saved
- **THEN** a `UNTimeIntervalNotificationTrigger` is scheduled with the remaining time interval and repeats=false

### Requirement: App advances expired recurring timers to the next future occurrence on foreground
While the app is active, `TimerStore` SHALL monitor the next recurring target deadline. When a recurring timer reaches or passes its target date, the app SHALL advance that timer repeatedly to its next future occurrence, persist the updated date, reschedule its notification, and reload widget timelines without requiring the user to background and reactivate the app. When the app transitions to the foreground after suspension, it SHALL immediately perform the same catch-up operation for all expired recurring timers. Presentation code SHALL derive the same future occurrence defensively so an expired recurring timer is not rendered as `Past` or as a completed timer while advancement is being persisted. This behavior SHALL be covered by automated tests for all four recurrence frequencies.

#### Scenario: Recurring timer expires while app remains active
- **WHEN** a recurring timer reaches its target date while the app remains active on the home or detail screen
- **THEN** the displayed and stored target advances to the next future occurrence, the timer does not display `Past` or completion, its notification is rescheduled, and widget timelines are reloaded

#### Scenario: Daily timer missed one day before foreground activation
- **WHEN** the app becomes active and a daily timer's `targetDate` is 1 day in the past
- **THEN** `targetDate` is advanced by 1 day so it is in the future, changes are persisted, and the notification is rescheduled

#### Scenario: Daily timer missed multiple days
- **WHEN** the app becomes active and a daily timer's `targetDate` is 5 days in the past
- **THEN** `targetDate` is advanced by 1 day at a time until it is in the future, and the final date is persisted

#### Scenario: Non-expired recurring timer is not modified
- **WHEN** the monitor runs and a weekly timer's `targetDate` is still in the future
- **THEN** `targetDate` is not changed

### Requirement: Past recurring dates are normalized before persistence
When an edited timer or newly accepted imported timer has `recurrence != .none` and a target date at or before the current time, `TimerStore` SHALL advance the target repeatedly to the next future occurrence before saving or scheduling it. Existing local timers SHALL continue to win duplicate-id imports, and past non-recurring dates SHALL remain unchanged.

#### Scenario: User saves an edited recurring timer with a past date
- **WHEN** an edited recurring timer is submitted with a target date in the past
- **THEN** the saved target date is its next future recurrence and its notification is scheduled for recurring delivery

#### Scenario: Import adds a recurring timer with a past date
- **WHEN** an imported recurring timer has a new id and a target date in the past
- **THEN** the imported timer is added with its target advanced to the next future occurrence

#### Scenario: Import contains a past recurring timer with an existing id
- **WHEN** an imported recurring timer has the same id as a local timer
- **THEN** the local timer remains unchanged under the existing duplicate-id rule

#### Scenario: User saves a non-recurring timer with a past date
- **WHEN** an edited timer has `recurrence == .none` and a target date in the past
- **THEN** its target date remains unchanged and it behaves as an expired one-shot timer
