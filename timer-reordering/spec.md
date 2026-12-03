## Purpose
Define how users manually order timers and how that order persists.

## Requirements

### Requirement: User can manually reorder timers via drag
The system SHALL allow users to drag timers to any position in the list while in reorder mode. The new order SHALL be saved immediately after the drag completes.

#### Scenario: User reorders a timer
- **WHEN** the user long-presses a timer card and drags it to a new position
- **THEN** the timer appears at the new position and the order is persisted

#### Scenario: Order survives app restart
- **WHEN** the user reorders timers and then relaunches the app
- **THEN** the timers appear in the same order they were in before the app closed

### Requirement: New timers append to the end of the list
The system SHALL place newly created timers at the end of the timer list, regardless of their target date.

#### Scenario: Adding a timer with an earlier date than existing timers
- **WHEN** the user creates a timer whose target date is earlier than existing timers
- **THEN** the new timer appears at the bottom of the list, not inserted in date order

#### Scenario: Adding a timer to an empty list
- **WHEN** the user creates the first timer
- **THEN** it appears as the only item in the list

### Requirement: Long-press reorder mode
The system SHALL allow users to long-press a timer card to enter reorder mode, revealing drag handles on timer rows. Completing a drag SHALL persist the new order and exit reorder mode automatically.

#### Scenario: Entering and exiting reorder mode
- **WHEN** the user long-presses a timer card and drags it to a new position
- **THEN** drag handles appear, the timer order is persisted after the move, and reorder mode exits

#### Scenario: Reorder mode does not break swipe-to-delete
- **WHEN** the user is not in reorder mode
- **THEN** swipe-to-delete on timer rows still works as before
