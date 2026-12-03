## Purpose
Define the privacy, metadata, packaging, and specification requirements for submitting and distributing the app on the Apple App Store.

## Requirements

### Requirement: Every executable bundle includes an accurate privacy manifest
The main app and widget extension SHALL each include a valid `PrivacyInfo.xcprivacy` in the root of its executable bundle. The app manifest SHALL declare `NSPrivacyAccessedAPICategoryUserDefaults` with reason `1C8F.1` and `NSPrivacyAccessedAPICategoryActiveKeyboards` with reason `54BD.1`. The widget manifest SHALL declare only `NSPrivacyAccessedAPICategoryUserDefaults` with reason `1C8F.1`. Both manifests SHALL declare tracking as false and no collected data types while timer data remains on-device and no tracking or collection code is present.

#### Scenario: Fresh archive contains both manifests
- **WHEN** a fresh Release archive is inspected
- **THEN** `PrivacyInfo.xcprivacy` exists at the app bundle root and at the embedded widget extension bundle root

#### Scenario: App manifest matches app API use
- **WHEN** the app privacy manifest is inspected
- **THEN** it declares App Group UserDefaults reason `1C8F.1`, active-keyboards reason `54BD.1`, no tracking, and no collected data types

#### Scenario: Widget manifest matches widget API use
- **WHEN** the widget privacy manifest is inspected
- **THEN** it declares App Group UserDefaults reason `1C8F.1`, does not declare active-keyboards access, and declares no tracking or collected data types

### Requirement: Home screen provides accessible policy and support links
The home footer menu SHALL expose labeled Settings, Privacy Policy, and Support actions. The app SHALL use iCloud timer sync without manual import or export actions. The menu trigger SHALL have a descriptive accessibility label. Both destinations SHALL be final, public HTTPS URLs with no authentication or placeholder content, and each link SHALL have a stable accessibility identifier.

#### Scenario: User opens the home footer menu
- **WHEN** the user opens the footer overflow menu
- **THEN** Settings, Privacy Policy, and Support actions are all visible and available

#### Scenario: User opens Privacy Policy
- **WHEN** the user activates Privacy Policy
- **THEN** the system opens the configured public HTTPS privacy-policy page

#### Scenario: User opens Support
- **WHEN** the user activates Support
- **THEN** the system opens the configured public HTTPS support page containing a current contact route

### Requirement: App Store metadata matches the submitted app
Before submission, App Store Connect SHALL use the same production Privacy Policy and Support URLs exposed by the app. App Privacy answers SHALL report Data Not Collected only while the submitted app and embedded dependencies transmit no user or device data off-device for retention, and the privacy policy SHALL accurately describe local timer storage, notifications, emoji-keyboard detection, iCloud sync and user-directed sharing, and retention/deletion behavior.

#### Scenario: Release metadata is reviewed
- **WHEN** a build is prepared for App Store review
- **THEN** its App Store Connect Privacy Policy URL, Support URL, and App Privacy answers match the submitted binary and in-app disclosures

### Requirement: Release packages exclude development-only documentation
The release app and extension bundles SHALL contain only runtime resources and SHALL exclude internal development documentation, including `Countdown Timers/spec.md`.

#### Scenario: Fresh release package is inspected
- **WHEN** a fresh Release archive or exported IPA is inspected
- **THEN** no file named `spec.md` is present anywhere under the app or embedded extension bundles

### Requirement: Product specification includes App Store distribution
The maintained product specification SHALL identify Apple App Store submission and distribution as in scope without claiming that a particular build is approved or permanently compliant. It SHALL describe submission-time privacy, metadata, package, and review obligations and SHALL NOT retain contradictory personal-use-only or no-submission language.

#### Scenario: Product specification is reviewed
- **WHEN** `Countdown Timers/spec.md` is reviewed
- **THEN** it states App Store distribution is in scope, describes durable submission-time obligations, excludes development documentation from release bundles, and contains no personal-use-only or App-Store-out-of-scope contradiction
