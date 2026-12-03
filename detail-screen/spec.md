## Purpose
Define the timer detail experience, including navigation, live countdown presentation, recurring timer indicators, and sharing.

## Requirements

### Requirement: Tapping a timer card navigates to the Detail Screen
The system SHALL navigate to a Detail Screen when the user taps a timer card on the home screen. If the tapped timer is a non-recurring timer whose `targetDate` is in the past, the Detail Screen SHALL immediately display the completion view rather than the countdown.

#### Scenario: User taps a timer card
- **WHEN** the user taps a timer card on the home screen
- **THEN** the app navigates to the Detail Screen for that timer with a standard iOS back chevron in the navigation bar

#### Scenario: User taps an already-expired non-recurring timer card
- **WHEN** the user taps a timer card for a non-recurring timer whose target date is in the past
- **THEN** the app navigates to the Detail Screen which immediately shows the completion view (not the countdown)

### Requirement: Detail Screen displays a decomposed countdown updating every second
The Detail Screen SHALL update once per second and SHALL select its visible unit row using the persisted display policy. Below 60 minutes it SHALL show minutes and seconds. When the selected policy places the duration in hours, it SHALL show total hours, minutes, and seconds. Otherwise it SHALL show months, days, hours, minutes, and seconds. In the full row, leading units whose value is 0 SHALL be omitted: starting from months, each unit is hidden as long as it and every unit before it is 0; once a unit with a nonzero value is reached, that unit and every unit after it SHALL be shown even if individually 0, and seconds is always shown. For non-recurring timers (`recurrence == .none`), reaching zero SHALL automatically transition to the completion view without user interaction. For recurring timers, the countdown SHALL continue to display until auto-advance updates `targetDate`.

#### Scenario: Detail Screen is open with a future timer
- **WHEN** the Detail Screen is shown for a timer with a future target date
- **THEN** the screen shows the policy-selected, leading-zero-trimmed unit row horizontally with numbers above unit labels, and the seconds value ticks down once per second

#### Scenario: Detail Screen uses minutes row below one hour
- **WHEN** the Detail Screen has a positive countdown below 60 minutes
- **THEN** it shows minutes and seconds and omits hours, days, and months

#### Scenario: Detail Screen uses hours row under disabled policy
- **WHEN** the 72-hour preference is off and the Detail Screen has less than 24 hours but at least 60 minutes remaining
- **THEN** it shows total hours, minutes, and seconds and omits days and months

#### Scenario: Detail Screen uses full row at disabled boundary
- **WHEN** the 72-hour preference is off and the Detail Screen has exactly 24 hours remaining
- **THEN** it shows the leading-zero-trimmed full row of months, days, hours, minutes, and seconds

#### Scenario: Detail Screen uses hours row at enabled boundary
- **WHEN** the 72-hour preference is on and the Detail Screen has exactly 72 hours remaining
- **THEN** it shows total hours, minutes, and seconds and omits days and months

#### Scenario: Decomposed countdown calculation
- **WHEN** calculating the full countdown row
- **THEN** months are whole calendar months between now and the target, days are the remainder after months, hours are the remainder after days, minutes are the remainder after hours, and seconds are the remainder after minutes

#### Scenario: Zero months are hidden when days remain
- **WHEN** the Detail Screen is shown for a timer 7 days away (0 months, 6-7 days remaining)
- **THEN** the countdown row shows days, hours, minutes, and seconds only — no "months" cell — even though hours and/or minutes may themselves be 0

#### Scenario: Hours are shown once a higher unit is nonzero, even if hours is 0
- **WHEN** the Detail Screen is shown for a timer with 0 months, 3 days, and 0 hours remaining
- **THEN** the countdown row shows days, hours, minutes, seconds — hours displays as 0 because days (a higher unit) is nonzero

#### Scenario: Hours are hidden when no higher unit and hours itself is 0
- **WHEN** the Detail Screen is shown for a timer with 0 months, 0 days, and 0 hours remaining
- **THEN** the countdown row does not show an "hours" cell; it starts from the first nonzero unit (minutes or seconds)

#### Scenario: Non-recurring timer reaches zero while detail screen is open
- **WHEN** a non-recurring timer's countdown reaches zero while the Detail Screen is open
- **THEN** the screen automatically transitions to the completion view

#### Scenario: Recurring timer reaches zero while detail screen is open
- **WHEN** a recurring timer's countdown reaches zero while the Detail Screen is open
- **THEN** the countdown displays zeros and does not transition to the completion view

### Requirement: Detail Screen shows the timer name above the countdown row
The Detail Screen SHALL display the event name prominently above the decomposed countdown row. For recurring timers (`recurrence != .none`), the recurrence frequency (e.g., "↺ Yearly") SHALL be displayed near the target date in secondary text color.

#### Scenario: Detail Screen layout
- **WHEN** the Detail Screen is shown
- **THEN** the timer name appears at ~34pt bold above the horizontal row of countdown units

#### Scenario: Recurring timer shows recurrence frequency in detail
- **WHEN** the Detail Screen is shown for a timer with `recurrence == .monthly`
- **THEN** "↺ Monthly" appears near the target date in secondary text color

#### Scenario: Non-recurring timer shows no recurrence label in detail
- **WHEN** the Detail Screen is shown for a timer with `recurrence == .none`
- **THEN** no recurrence label is shown

### Requirement: Detail Screen navigation bar shows the event name
The Detail Screen navigation bar title SHALL be the event's name.

#### Scenario: Detail Screen title
- **WHEN** the Detail Screen is shown for a timer named "Wedding"
- **THEN** the navigation bar title reads "Wedding"

### Requirement: Detail Screen share button opens an iOS share sheet with a screenshot
The Detail Screen SHALL have a share button (square-with-arrow icon) in the top-right of the navigation bar. Tapping it SHALL open the iOS share sheet with a rendered image of the timer name and countdown as the shared item. The image SHALL use the same selected display policy and unit row as the live Detail Screen for the same reference time, including the same leading-zero trimming. Its name-to-row spacing and card padding SHALL match the live countdown presentation.

#### Scenario: User taps the share button
- **WHEN** the user taps the share icon on the Detail Screen
- **THEN** the iOS share sheet opens with a rendered image showing the timer name above the countdown units

#### Scenario: Enabled policy renders 42-hour share image in hours
- **WHEN** the 72-hour preference is on and the user shares a timer with 42 hours remaining
- **THEN** the rendered image shows exactly three unit cells—hours, minutes, and seconds—with no months or days

#### Scenario: Disabled policy renders 42-hour share image in days
- **WHEN** the 72-hour preference is off and the user shares a timer with 42 hours remaining
- **THEN** the rendered image uses the leading-zero-trimmed full months, days, hours, minutes, and seconds row

### Requirement: Detail Screen renders with its timer's custom color when set
The Detail Screen SHALL use the timer's `colorHex` (per `timer-appearance`) as its background color when set, instead of the app's default background. When `colorHex` is `nil`, the Detail Screen SHALL use the default background, unchanged from current behavior.

#### Scenario: Detail Screen with a custom color
- **WHEN** the Detail Screen is shown for a timer whose `colorHex` is set to a color
- **THEN** the screen's background renders in that color rather than the default app background

#### Scenario: Detail Screen with no custom color
- **WHEN** the Detail Screen is shown for a timer whose `colorHex` is `nil`
- **THEN** the screen's background renders using the default app background

#### Scenario: Share image omits hours and larger units when under an hour remains
- **WHEN** the user taps the share icon on a timer with 45 minutes remaining
- **THEN** the rendered image shows exactly two unit cells — minutes, seconds — with no hours, days, or months cells

#### Scenario: Share image shows full breakdown for long-range timers, minus leading zero units
- **WHEN** the selected policy places the shared timer in the full row and it has a nonzero months value
- **THEN** the rendered image shows all five unit cells — months, days, hours, minutes, seconds

#### Scenario: Share image omits zero months, same as the native display
- **WHEN** the user taps the share icon on a timer 7 days away (0 months remaining)
- **THEN** the rendered image shows days, hours, minutes, seconds only — no "months" cell

#### Scenario: Share image spacing matches the on-screen display
- **WHEN** the user taps the share icon on the Detail Screen
- **THEN** the rendered image's spacing between the timer name and the countdown row, and its padding around the card, match the spacing used by the live on-screen countdown display
