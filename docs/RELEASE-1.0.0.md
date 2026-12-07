# AssemView 1.0.0 Release Preparation

## Build identity

- Marketing version: `1.0.0`
- Build number: `202612070002`
- Bundle ID: `com.assemview.app`
- Apple App ID: `6843963106`
- Apple Team ID: `7PA554H6NS`
- SKU: `527657787G`
- Primary locale: `en-US`

The API key and private key are local credentials and must never be committed.
The App Store record has been created on the web and the 1.0 build has been
uploaded and accepted as `VALID`.

- App Store version ID: `df8e20c3-37eb-49ae-8efc-eb1e7768f7d6`
- Superseded build: `202612070001` (`VALID`) — edge-picking regression found during testing
- Current build: `202612070002` — includes corrected LineSegments edge-index mapping and denser curved-edge sampling
- Build resource ID: `a48f5b6b-7b8e-4bb5-b421-c77c6c044a12`
- Upload delivery UUID: `a48f5b6b-7b8e-4bb5-b421-c77c6c044a12`
- Build processing state: `VALID`, `APP_STORE_ELIGIBLE`
- IPA SHA-256: `a3bf68aa142af8ab0e8d5ae35bead3a7f5aaae2af2d76dd78728985576b0d22e`

## App Store Connect record

The App Store record is created:

- Platform: iOS
- Name: AssemView
- Primary language: English (U.S.)
- Bundle ID: com.assemview.app
- Apple App ID: 6843963106
- SKU: 527657787G

## App Store configuration

- Version string: 1.0.0
- Build: 202612070002
- Price: Free (`$0.00` in the USA base territory)
- Availability: 175 territories, with new territories enabled automatically
- Primary category: Productivity
- Secondary category: Graphics & Design
- Age rating declaration: all content categories none
- Content rights: does not use third-party content
- English and Simplified Chinese metadata populated
- iPhone 6.7/6.9-inch and iPad 13-inch screenshots uploaded and processed
- Build attached to the 1.0.0 version
- Upload validation: passed
- Upload status: `VALID`, `APP_STORE_ELIGIBLE`
- Review submission ID: `e100ed5e-5801-4f76-9fb2-df9547bc80ea`
- Review submitted: 2026-12-07T12:02:59.387Z
- App Store state: `WAITING_FOR_REVIEW`
- App Review contact: complete
- App Review notes: complete
- IDFA use: no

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
plutil -lint .build/AssemView-202612070002.xcarchive/Products/Applications/AssemView.app/PrivacyInfo.xcprivacy
plutil -lint .build/AssemView-202612070002-ipa-PrivacyInfo.xcprivacy

# Viewer and iOS tests
cd viewer && npm test && npm run build
cd .. && xcodebuild test   -project ios/AssemView.xcodeproj   -scheme AssemView   -destination 'platform=iOS Simulator,name=iPhone 17'   -derivedDataPath .build/final-test   CODE_SIGNING_ALLOWED=NO

# Archive and export
DEVELOPMENT_TEAM=7PA554H6NS BUILD_NUMBER=202612070002 ./scripts/archive-ios.sh

# Upload validation
xcrun altool --validate-app   -f .build/export-202612070002/AssemView.ipa   -t ios   --apiKey "$ASC_API_KEY" --apiIssuer "$ASC_API_ISSUER"
```

## GPL corresponding source release

The exact source is publicly referenced from `GPL-SOURCE-OFFER.md`:

- App source tag: `v1.0.0-build.202612070002`
- App source archive: `https://github.com/wbs21/assemview/archive/refs/tags/v1.0.0-build.202612070002.tar.gz`
- OCCT source: `https://dev.opencascade.org/release/8.0.2`
- OCCT archive SHA-256: `ab834000f0b4c39979a1a0312179d03f43bd4477c40cb6e275b9cf0170552916`

A combined source archive has also been generated locally with:

```bash
BUILD_NUMBER=202612070002 ./scripts/package-compliance-sources.sh
```

Local archive:

```text
.build/compliance/AssemView-1.0.0-202612070002-sources.tar.gz
```

SHA-256:

```text
pending
```

The archive can optionally be uploaded as a GitHub Release asset for convenience.

## Submission status

- App Privacy answers have been published by the account owner.
- Version `1.0.0` and build `202612070002` have been submitted for App Review.
- Current App Store state: `WAITING_FOR_REVIEW`.
- TestFlight still has no internal beta group; this does not affect App Review.

All App Store metadata, review contact, build binding, screenshots, pricing,
availability, age rating, content rights and export-compliance declarations are
configured.
