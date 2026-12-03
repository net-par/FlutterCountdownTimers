## Purpose
Define the home screen timer list presentation, adaptive countdown formatting, visual palette, and build version footer.

## Requirements

### Requirement: Timer card displays countdown in Days with correct typography
Each timer card SHALL display the stored timer emoji to the left of the event name when `emoji` is present and non-empty. The event name SHALL appear at ~28pt bold SF Mono in primary text color, the event date below the name in small font, and a right-justified countdown value at ~28pt bold SF Mono with a unit label at ~11pt SF Pro weight-600 uppercase with letter-spacing 0.6 and 70% opacity. The unit and format SHALL follow this priority:
1. When no time remains (timer has passed): display `Past`.
2. When fewer than 60 minutes remain: display remaining minutes as a whole number with unit label `MINUTES`.
3. When the 72-hour preference is enabled and 72 hours or fewer remain: display remaining hours to one decimal place with unit label `HOURS`.
4. When the preference is disabled and fewer than 24 hours remain: display remaining hours to one decimal place with unit label `HOURS`.
5. Otherwise: display remaining days with one decimal place and unit label `DAYS`.

Countdown numbers SHALL NOT be tappable. For recurring timers (`recurrence != .none`), a recurrence indicator consisting of the ↺ symbol followed by the recurrence label (e.g., "↺ Yearly") SHALL appear on the card in secondary text color.

#### Scenario: Timer card renders emoji before name when emoji is present
- **WHEN** a timer card is shown for a timer whose `emoji` is `"🎂"`
- **THEN** the emoji appears to the left of the event name on the card

#### Scenario: Timer card omits emoji space when no emoji exists
- **WHEN** a timer card is shown for a timer whose `emoji` is absent or empty
- **THEN** no emoji is displayed and the event name remains left-aligned with the card content

#### Scenario: Disabled preference renders exactly 24 hours in days
- **WHEN** the 72-hour preference is off and a timer card has exactly 24 hours remaining
- **THEN** the value `1.0` appears right-justified and the unit label reads `DAYS`

#### Scenario: Disabled preference renders less than 24 hours in hours
- **WHEN** the 72-hour preference is off and a timer card has 23 hours and 59 minutes remaining
- **THEN** the remaining hours to one decimal place appear right-justified and the unit label reads `HOURS`

#### Scenario: Enabled preference renders exactly 72 hours in hours
- **WHEN** the 72-hour preference is on and a timer card has exactly 72 hours remaining
- **THEN** the value `72.0` appears right-justified and the unit label reads `HOURS`

#### Scenario: Enabled preference renders more than 72 hours in days
- **WHEN** the 72-hour preference is on and a timer card has more than 72 hours remaining
- **THEN** the days value with one decimal place appears right-justified and the unit label reads `DAYS`

#### Scenario: Timer card shows exact half-hour in hours mode
- **WHEN** the selected policy places a timer with 30 hours and 30 minutes remaining in hours mode
- **THEN** the value `30.5` appears with the `HOURS` label

#### Scenario: Timer card renders in minutes when fewer than 60 minutes remain
- **WHEN** a timer card is shown and fewer than 60 minutes remain and the timer has not passed
- **THEN** the remaining minutes as a whole number appear right-justified and the unit label reads `MINUTES`

#### Scenario: Timer card shows Past when timer has expired
- **WHEN** a timer card is shown and the target date has passed
- **THEN** `Past` is displayed

#### Scenario: Countdown number is not interactive
- **WHEN** the user taps the countdown value on a timer card
- **THEN** nothing happens and no unit change or navigation occurs

#### Scenario: Recurring timer shows recurrence indicator
- **WHEN** a timer card is shown for a timer with `recurrence == .yearly`
- **THEN** a `↺ Yearly` indicator is visible on the card in secondary text color

#### Scenario: Non-recurring timer shows no recurrence indicator
- **WHEN** a timer card is shown for a timer with `recurrence == .none`
- **THEN** no recurrence indicator is shown on the card

### Requirement: App uses the Deep Dark palette
The app SHALL use dark mode only with the following color tokens: background `#15171C`, accent `#5A6BFF`, primary text `#FFFFFF`, secondary text `#FFFFFF` at 55% opacity, default card background `#FFFFFF` at 6% opacity. Light mode SHALL NOT be enabled. A timer with a custom color (per `timer-appearance`) SHALL use that color for its card background instead of the default.

#### Scenario: App launches on a device in light mode
- **WHEN** the device system appearance is light
- **THEN** the app still displays with the dark background and Deep Dark palette

#### Scenario: Timer card with no custom color uses the default palette
- **WHEN** a timer card is shown for a timer whose `colorHex` is `nil`
- **THEN** the card background is the default `#FFFFFF` at 6% opacity

### Requirement: Timer card renders with its custom color when set
Each timer card SHALL use the timer's `colorHex` (per `timer-appearance`) as its background color when set, instead of the default card background.

#### Scenario: Timer card with a custom color
- **WHEN** a timer card is shown for a timer whose `colorHex` is set to a color
- **THEN** the card's background renders in that color rather than the default card background

### Requirement: Home screen displays build version footer
The home screen SHALL display an unobtrusive version footer at the bottom of the screen. The displayed marketing version SHALL initialize to `1.0.0`, and the displayed build metadata SHALL change with every build so testers can distinguish installed builds.

#### Scenario: Home screen shows initial marketing version
- **WHEN** the home screen is displayed for an app bundle whose marketing version is `1.0.0`
- **THEN** the footer includes `1.0.0`

#### Scenario: Build metadata increments across builds
- **WHEN** a new build is produced after a previous build
- **THEN** the footer displays build metadata that differs from the previous build

#### Scenario: Version footer remains secondary to timer content
- **WHEN** the home screen displays timers or the empty state
- **THEN** the version footer appears at the bottom using secondary text styling and does not block timer list interaction, add, delete, or reorder controls
