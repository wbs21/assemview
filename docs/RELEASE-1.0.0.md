# AssemView 1.0.0 Release Preparation

## Build identity

- Marketing version: `1.0.0`
- Build number: `202612070001`
- Bundle ID: `com.assemview.app`
- Apple App ID: `527657787G`
- Apple Team ID: `7PA554H6NS`
- SKU: `assemview-ios-001`
- Primary locale: `en-US`
- API Key ID: `3K3J8KF8GR`
- API Issuer ID: `c14702f8-e357-416a-8ec9-352b02056f43`

The API key and private key are local credentials and must never be committed.

## App Store Connect record

The bundle ID was registered successfully through the App Store Connect API.
The API does not permit creation of the `apps` resource. The App Store record
must be created once in the web UI with:

- Platform: iOS
- Name: AssemView
- Primary language: English (U.S.)
- Bundle ID: com.assemview.app
- SKU: assemview-ios-001
- User access: Full Access

After creation, use this command to get the app ID:

```bash
xcrun altool --list-apps   --apiKey 3K3J8KF8GR   --apiIssuer c14702f8-e357-416a-8ec9-352b02056f43
```

## Public URLs

- Marketing: https://wbs21.github.io/assemview/
- Support: https://wbs21.github.io/assemview/support.html
- Privacy: https://wbs21.github.io/assemview/privacy.html
- GPL source: https://github.com/wbs21/assemview/blob/main/GPL-SOURCE-OFFER.md
- CLA: https://github.com/wbs21/assemview/blob/main/CLA.md

## Pre-upload checks

```bash
# Source and built app privacy manifests
plutil -lint ios/AssemView/Resources/PrivacyInfo.xcprivacy
plutil -lint .build/AssemView-202612070001.xcarchive/Products/Applications/AssemView.app/PrivacyInfo.xcprivacy
plutil -lint .build/AssemView-202612070001-ipa-PrivacyInfo.xcprivacy

# Viewer and iOS tests
cd viewer && npm test && npm run build
cd .. && xcodebuild test   -project ios/AssemView.xcodeproj   -scheme AssemView   -destination 'platform=iOS Simulator,name=iPhone 17'   -derivedDataPath .build/final-test   CODE_SIGNING_ALLOWED=NO

# Archive and export
DEVELOPMENT_TEAM=7PA554H6NS BUILD_NUMBER=202612070001 ./scripts/archive-ios.sh

# Upload validation
xcrun altool --validate-app   -f .build/export-202612070001/AssemView.ipa   -t ios   --apiKey 3K3J8KF8GR   --apiIssuer c14702f8-e357-416a-8ec9-352b02056f43
```

## GPL corresponding source release

Create the source package after the final commit:

```bash
BUILD_NUMBER=202612070001 ./scripts/package-compliance-sources.sh
```

Publish the archive and `.sha256` to a GitHub Release with tag:

```text
v1.0.0-build.202612070001
```

Then update `GPL-SOURCE-OFFER.md` with the release link.

## Manual App Store Connect fields

- Price: Free
- Availability: All countries where the App Store supports the app
- Category: Productivity; secondary Graphics & Design
- Subtitle: STEP viewer with exact B-Rep
- Age rating: 4+
- Privacy: Data Not Collected
- Tracking: No
- Encryption: `ITSAppUsesNonExemptEncryption = false`
- In-App Purchases: None
- Review notes: see `docs/APP-STORE.md`
