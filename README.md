# AssemView

Free, open-source, fully local 3D STEP viewer, licensed GPL-3.0-only.

- **iOS first, Android second, no desktop**
- STEP AP203 / AP214 / AP242 via OpenCascade (OCCT)
- Assembly tree and part selection with hide/show/isolate/ghost, one-tap exploded view, XYZ section
- Progressive, cancellable loading with SHA-256/BinXCAF cache, duplicate-instance geometry reuse, and model-copy cleanup
- B-Rep accurate measurement (distance, angle, face type/area/radius, edge length, vertex snapping) with Distance/Angle/Edge/Face modes
- STEP part colors
- Files never leave the device; offline on iPhone / iPad / Android
- **Seven interface languages: English, Simplified Chinese, Traditional Chinese, French, German, Spanish and Japanese**

> Planning docs: [PLAN](docs/PLAN.md), [competitor analysis](docs/COMPETITOR-COMPARISON.md), [OCCT availability](docs/OCCT-AVAILABILITY.md), [mobile strategy](docs/MOBILE-STRATEGY.md), [pre-development checklist](docs/PRE-DEVELOPMENT-CHECKLIST.md).

## Current iOS scaffold

The first iOS milestone is in `ios/`:

- SwiftUI app, Swift 6 strict concurrency, iOS 17+
- iPhone bottom toolbar; structure tree opens as a translucent edge drawer on both iPhone and iPad
- WKWebView 3D viewport with Three.js, per-part selection, hide/show/isolate/ghost, shaded display with edge overlay, tree, explode, XYZ section
- Native OCCT 8.0.2 kernel: STEP open, nested XCAF product tree, per-part tessellation, STEP colors, exact measurement + face info + edge length bridge (with edge highlight, vertex snapping, adaptive edge picking, measurement history, simple PDF inspection report with measurement table and basic flat BOM, one-tap viewport screenshots)
- Seven interface languages: English, Simplified Chinese, Traditional Chinese, French, German, Spanish and Japanese
- Custom `assemview://` scheme for bundled assets and native mesh files
- File picker + STEP/STP document types; bundled sample for debug

## Stack

| Layer | Choice |
| --- | --- |
| iOS | SwiftUI + WKWebView (3D viewport) |
| Android | Jetpack Compose + WebView (later) |
| Geometry | OpenCascade Technology 8.0.2 native C++ (xcframework / .so) |
| 3D | Three.js in WKWebView |
| Native bridge | Swift/ObjC++, Kotlin/JNI |
| Tests | XCTest + Vitest (Compose tests when Android starts) |

## Website

Static website materials live in `index.html`, `support.html`, `privacy.html`,
`licenses.html`, `zh/` and `site/`. They are designed for GitHub Pages at:

- https://wbs21.github.io/assemview/
- https://wbs21.github.io/assemview/support.html
- https://wbs21.github.io/assemview/privacy.html
- https://wbs21.github.io/assemview/licenses.html

Preview locally with:

```bash
python3 -m http.server 8080
```

Then open `http://localhost:8080/`.

## Build

```bash
# 1. Restore OCCT 8.0.2 and build the iOS xcframework (first time only)
./scripts/bootstrap-occt.sh
./scripts/build-occt-ios.sh

# 2. Build and test the Three.js viewer, then copy it into the iOS bundle
cd viewer && npm test && cd ..
./scripts/build-viewer.sh

# 3. Generate the Xcode project
cd ios
xcodegen generate
open AssemView.xcodeproj

# Or build for the simulator from the command line
./scripts/build-ios.sh
```

For App Store archives, set `DEVELOPMENT_TEAM`; the script assigns a unique
numeric `CFBundleVersion` and lints the privacy manifest in the source tree,
archived app, and exported IPA:

```bash
DEVELOPMENT_TEAM=ABCDE12345 ./scripts/archive-ios.sh
```

See [ios/README.md](ios/README.md) for details.

## Docs

- [docs/PLAN.md](docs/PLAN.md) — product and technical plan
- [docs/COMPETITOR-COMPARISON.md](docs/COMPETITOR-COMPARISON.md) — MöbiusCAD vs tegos
- [docs/OCCT-AVAILABILITY.md](docs/OCCT-AVAILABILITY.md) — OCCT 8.0.2 build check
- [docs/MOBILE-STRATEGY.md](docs/MOBILE-STRATEGY.md) — iOS-first / Android-second plan
- [docs/PRE-DEVELOPMENT-CHECKLIST.md](docs/PRE-DEVELOPMENT-CHECKLIST.md) — pre-coding checklist
- [docs/PERFORMANCE.md](docs/PERFORMANCE.md) — iPad mini large-file benchmark and optimization notes


## Release

- License: GPL-3.0-only for the app; see `LICENSE`.
- Support: `https://wbs21.github.io/assemview/support.html`
- Privacy: `https://wbs21.github.io/assemview/privacy.html`
- Licenses: `https://wbs21.github.io/assemview/licenses.html`
- Third-party notices: `THIRD-PARTY-NOTICES.md`.
- App Store/TestFlight checklist: `docs/APP-STORE.md`.
- Privacy policy: `docs/PRIVACY.md` / `docs/privacy.html`.
- Screenshots: run `./scripts/capture-screenshots.sh` (output in `docs/screenshots/`).
- Open-source/relinking package: run `./scripts/package-compliance-sources.sh`; see [compliance notes](docs/OPEN-SOURCE-COMPLIANCE.md).
- Contribution/licensing policy: `CONTRIBUTING.md`; signed [CLA](CLA.md) required before merge.
- Stable GPL corresponding-source page: https://github.com/wbs21/assemview/blob/main/GPL-SOURCE-OFFER.md
- Privacy manifest: `ios/AssemView/Resources/PrivacyInfo.xcprivacy`.
- Archive build: `DEVELOPMENT_TEAM=... ./scripts/archive-ios.sh`.
