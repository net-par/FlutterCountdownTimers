## Purpose
Define the completion experience shown when a non-recurring timer expires.

## Requirements

### Requirement: Completion view displays celebration content for an expired timer
When shown, the completion view SHALL display: the timer's emoji at large scale (if set), the event name prominently, an "It's time!" headline, and the target date/time formatted as a human-readable string. The layout SHALL use the Deep Dark palette consistent with the rest of the app.

#### Scenario: Completion view with emoji
- **WHEN** the completion view is shown for a timer that has an emoji set
- **THEN** the emoji is displayed at large scale, followed by the event name and "It's time!" headline

#### Scenario: Completion view without emoji
- **WHEN** the completion view is shown for a timer with no emoji
- **THEN** the event name and "It's time!" headline are displayed without an emoji

#### Scenario: Completion view shows the event date
- **WHEN** the completion view is shown
- **THEN** the target date and time are displayed in a human-readable format (e.g., "May 11, 2026 at 9:00 AM")

### Requirement: Completion view is dismissed via a Done button
The completion view SHALL include a "Done" button that, when tapped, navigates back to the home screen.

#### Scenario: User taps Done
- **WHEN** the user taps the "Done" button on the completion view
- **THEN** the app navigates back to the home screen timer list

### Requirement: App navigates to completion view when a timer fires in the foreground
When a non-recurring timer's notification fires while the app is in the foreground (on any screen), the app SHALL automatically navigate to that timer's completion view without requiring user interaction. This applies whether the user is on the home screen, the timer list, or any other screen. The iOS notification banner SHALL also be displayed simultaneously.

#### Scenario: Timer fires while user is on the home screen
- **WHEN** a non-recurring timer expires while the user is on the timer list screen with the app in the foreground
- **THEN** the app automatically navigates to the completion view for that timer and an iOS notification banner appears

#### Scenario: Timer fires while user is on a different timer's detail screen
- **WHEN** a non-recurring timer expires while the user is viewing a different timer's detail screen
- **THEN** the app navigates to the completion view for the expired timer

#### Scenario: User taps the iOS notification banner
- **WHEN** a non-recurring timer's notification banner arrives (foreground or background) and the user taps it
- **THEN** the app navigates to the completion view for that timer

### Requirement: Completion view is not shown for recurring timers
The completion view SHALL only be shown for timers with `recurrence == .none`. Recurring timers SHALL continue to show the live countdown (auto-advance handles their next occurrence). The expiry detection logic (expired non-recurring, future timer, expired recurring) SHALL be covered by automated unit tests.

#### Scenario: Recurring timer expires while detail screen is open
- **WHEN** a recurring timer's `targetDate` passes while its detail screen is open
- **THEN** the countdown shows zeros but does NOT transition to the completion view
