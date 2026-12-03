## Purpose
Define how users configure the widget to display a selected saved timer.

## Requirements

### Requirement: User can choose which timer the widget displays
The widget SHALL use `AppIntentConfiguration` so the user can pick any saved timer from the widget edit UI. The selection SHALL persist across app launches and widget refreshes.

#### Scenario: User configures the widget for the first time
- **WHEN** the user long-presses the widget and taps "Edit Widget"
- **THEN** a list of available timers is shown and the user can select one

#### Scenario: User changes the configured timer
- **WHEN** the user selects a different timer in the widget edit UI
- **THEN** the widget immediately updates to show the newly selected timer

#### Scenario: No timers exist when configuring
- **WHEN** the user opens the widget configuration UI and no timers are saved
- **THEN** the configuration UI shows an empty state or appropriate message

### Requirement: Widget configuration uses the timer's name as the display label
Each timer option in the configuration picker SHALL display the timer's name so the user can identify it.

#### Scenario: Timer picker shows timer names
- **WHEN** the widget configuration picker is open
- **THEN** each option shows the timer's name (e.g., "Wedding", "Vacation")
