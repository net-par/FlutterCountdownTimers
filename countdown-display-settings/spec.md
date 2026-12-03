## Purpose
Define how users configure the countdown display threshold and how that preference applies consistently across app and widget countdown surfaces.

## Requirements

### Requirement: Home footer menu opens countdown display settings
The lower-right home footer menu SHALL retain Privacy Policy and Support and SHALL provide a labeled Settings action that opens a countdown display settings screen. The menu SHALL NOT include Export Timers or Import Timers actions. The menu action and settings control SHALL expose stable accessibility identifiers.

#### Scenario: User opens Settings from the footer menu
- **WHEN** the user opens the lower-right home footer menu and activates Settings
- **THEN** a settings screen opens and presents the countdown hours toggle

#### Scenario: Remaining footer actions stay available
- **WHEN** the user opens the lower-right home footer menu
- **THEN** Settings, Privacy Policy, and Support are all visible and available, and no Export Timers or Import Timers action is present

### Requirement: User can configure the 72-hour display policy
The settings screen SHALL provide a toggle labeled to communicate that enabling it switches countdowns to hours at 72 hours remaining. The toggle SHALL default to off when no stored value exists and SHALL persist its value across app relaunches.

#### Scenario: Preference has never been stored
- **WHEN** a new or upgraded installation opens Settings without a stored display preference
- **THEN** the 72-hour toggle is off

#### Scenario: User enables the preference
- **WHEN** the user enables the 72-hour toggle, closes Settings, and relaunches the app
- **THEN** the toggle remains on

#### Scenario: User disables the preference
- **WHEN** the user disables the 72-hour toggle, closes Settings, and relaunches the app
- **THEN** the toggle remains off

### Requirement: Selected policy applies consistently to countdown surfaces
The selected display policy SHALL apply to home timer cards, the live Detail Screen, rendered share images, and small and medium widgets. Past timers SHALL remain `Past`, and positive values below 60 minutes SHALL remain in minutes regardless of the preference.

#### Scenario: Default-off policy applies below one day
- **WHEN** the toggle is off and a timer has less than 24 hours but at least 60 minutes remaining
- **THEN** every countdown surface displays the timer using hours

#### Scenario: Default-off policy applies at one day
- **WHEN** the toggle is off and a timer has exactly 24 hours remaining
- **THEN** every countdown surface displays the timer using days or the corresponding full days-based detail row

#### Scenario: Enabled policy applies at 72 hours
- **WHEN** the toggle is on and a timer has exactly 72 hours remaining
- **THEN** every countdown surface displays the timer using hours or the corresponding hours-based detail row

#### Scenario: Enabled policy applies above 72 hours
- **WHEN** the toggle is on and a timer has more than 72 hours remaining
- **THEN** every countdown surface displays the timer using days or the corresponding full days-based detail row
