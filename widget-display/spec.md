## Purpose
Define how the widget renders selected timers, handles missing selections, and refreshes after app data changes.

## Requirements

### Requirement: Widget renders the selected timer in small size
The widget SHALL display the selected timer's name and remaining time in a small (2×2) widget. It SHALL use the persisted app display policy: `MINUTES` as an integer below 60 minutes; `HOURS` with one decimal below 24 hours when the 72-hour preference is off; `HOURS` with one decimal at 72 hours or fewer when the preference is on; and `DAYS` with one decimal and thousands grouping otherwise. The digit SHALL use SF Mono bold font.

#### Scenario: Small widget uses disabled policy at 24 hours
- **WHEN** the preference is off and a small widget timer has exactly 24 hours remaining
- **THEN** `1.0` and the `DAYS` label are shown

#### Scenario: Small widget uses enabled policy at 72 hours
- **WHEN** the preference is on and a small widget timer has exactly 72 hours remaining
- **THEN** `72.0` and the `HOURS` label are shown

#### Scenario: Small widget renders in days above enabled threshold
- **WHEN** the preference is on and a small widget timer has more than 72 hours remaining
- **THEN** the remaining days with one decimal and thousands grouping and the `DAYS` label are shown

#### Scenario: Small widget renders in minutes
- **WHEN** a small widget is configured with a valid timer and fewer than 60 minutes remain
- **THEN** the remaining minutes as a whole number and `MINUTES` are shown regardless of the preference

#### Scenario: Small widget with no timer configured
- **WHEN** a small widget has no timer selected
- **THEN** a placeholder message `No timer selected` is shown

### Requirement: Widget renders the selected timer in medium size
The widget SHALL display the selected timer's name and remaining time in a medium (4×2) widget. It SHALL use the same persisted 24-hour or 72-hour display policy as the small widget, with hours and days shown to one decimal place and days using thousands grouping. The medium size MAY show additional detail such as the target date.

#### Scenario: Medium widget uses disabled policy below 24 hours
- **WHEN** the preference is off and a medium widget timer has 23 hours and 59 minutes remaining
- **THEN** the remaining hours to one decimal place and the `HOURS` label are shown

#### Scenario: Medium widget uses disabled policy at 24 hours
- **WHEN** the preference is off and a medium widget timer has exactly 24 hours remaining
- **THEN** `1.0`, the `DAYS` label, and the target date are shown

#### Scenario: Medium widget uses enabled policy at 72 hours
- **WHEN** the preference is on and a medium widget timer has exactly 72 hours remaining
- **THEN** `72.0` and the `HOURS` label are shown

#### Scenario: Medium widget renders in days above enabled threshold
- **WHEN** the preference is on and a medium widget timer has more than 72 hours remaining
- **THEN** the remaining days with one decimal and thousands grouping, the `DAYS` label, and the target date are shown

#### Scenario: Medium widget renders in minutes
- **WHEN** a medium widget is configured with a valid timer and fewer than 60 minutes remain
- **THEN** the remaining minutes as a whole number and `MINUTES` are shown regardless of the preference

#### Scenario: Medium widget with no timer configured
- **WHEN** a medium widget has no timer selected
- **THEN** a placeholder message `No timer selected` is shown

### Requirement: Widget shows placeholder when the selected timer no longer exists
The widget SHALL gracefully handle the case where the configured timer has been deleted from the app.

#### Scenario: Configured timer was deleted
- **WHEN** the widget's configured timer ID does not match any saved timer
- **THEN** the widget displays "Timer not found" instead of crashing or showing stale data

### Requirement: Widget refreshes within 15 minutes of app data changes
The widget timeline SHALL be reloaded whenever the main app saves timer data, and SHALL include timeline entries at least every 15 minutes to keep the countdown current.

#### Scenario: User adds or edits a timer in the app
- **WHEN** the user saves a change in the main app
- **THEN** the widget reflects the updated data within one refresh cycle
