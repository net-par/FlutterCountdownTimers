# Countdown Timers product specification

Countdown Timers is an iOS app with a configurable Home Screen widget. It
supports one-shot and recurring timers, optional timer appearance, countdown
display settings, notifications, and iCloud timer sync. The capability
specifications in the repository define the detailed behavior.

## Distribution

Apple App Store submission and distribution are in scope. Before submission,
verify the signed Release archive, its app and widget privacy manifests, and
its entitlements. The app and widget bundles must exclude this specification
and all other development documentation.

App Store Connect must use the same public HTTPS Privacy Policy and Support
pages as the app. Support must provide a current contact route. The privacy
policy and App Privacy answers must reflect the submitted binary and
dependencies, including local storage, iCloud sync, notifications,
emoji-keyboard detection, user-directed sharing, and data retention and
deletion. Review the build against current App Store requirements before
submission. Approval is determined through App Review.

The footer provides Settings, Privacy Policy, and Support. Timers sync through
iCloud. The app has no manual import or export controls.
