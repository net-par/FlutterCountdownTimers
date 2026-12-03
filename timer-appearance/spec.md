## Purpose
Define per-timer custom color customization: the model field, the Add/Edit Timer color picker, and the default-theme fallback behavior.

## Requirements

### Requirement: Timer model supports an optional custom color
`CountdownTimer` SHALL include one optional hex-string color field, `colorHex`, used for both the home screen card background and the Detail Screen background. It SHALL default to `nil`, meaning "use the app's default theme color." Decoding a stored or synced timer that lacks the key SHALL succeed and leave the field `nil`.

#### Scenario: New timer has no custom color by default
- **WHEN** a timer is created without picking a custom color
- **THEN** `colorHex` is `nil`

#### Scenario: Legacy stored timer decoded after this update
- **WHEN** a `CountdownTimer` JSON object without a `colorHex` key is decoded
- **THEN** decoding succeeds and `colorHex` is `nil`

### Requirement: Add/Edit timer screens include a single color picker
`AddTimerView` and `EditTimerView` SHALL each include one color picker for `colorHex`, paired with a toggle to enable or disable a custom color. When the toggle is off, `colorHex` SHALL be `nil` regardless of any previously selected color. When editing an existing timer, the toggle SHALL reflect whether that timer currently has a custom color set, and the picker SHALL initialize to the timer's existing custom color when one is set.

#### Scenario: Creating a new timer with a custom color
- **WHEN** the user enables the color toggle, picks a color, and saves a new timer
- **THEN** the saved timer's `colorHex` reflects the picked color

#### Scenario: Disabling a previously set custom color
- **WHEN** the user turns off the color toggle for a timer that previously had a custom color, and saves
- **THEN** the saved timer's `colorHex` is `nil`

#### Scenario: Editing a timer with an existing custom color
- **WHEN** the user opens Edit Timer for a timer whose `colorHex` is set
- **THEN** the color toggle is on and the color picker shows that color

### Requirement: Custom color falls back to the app's default theme when unset
A timer whose `colorHex` is `nil` SHALL render using the app's existing default theme colors (card background and screen background) for both surfaces, unchanged from current behavior.

#### Scenario: Timer with no custom color renders with default theme
- **WHEN** a timer has `colorHex == nil`
- **THEN** its home screen card uses the default card background and its Detail Screen uses the default screen background

#### Scenario: Timer with a custom color renders consistently on both surfaces
- **WHEN** a timer has `colorHex` set to a color
- **THEN** its home screen card and its Detail Screen both render using that same color
