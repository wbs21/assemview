# AssemView

Free, open-source, fully local 3D STEP viewer.

- **iOS first, Android second, no desktop**
- STEP AP203 / AP214 / AP242 via OpenCascade (OCCT)
- Assembly tree, hide/isolate, one-tap exploded view, section with caps, face/3-point section, exact section area/perimeter + SVG/DXF export (mm, layer, POLYLINE)
- Progressive, cancellable per-part loading with SHA-256 file cache and model-copy cleanup
- B-Rep accurate measurement (distance, angle, face type/area/radius, edge length, vertex snapping) with Smart/Distance/Angle/Edge/Face modes
- STEP part colors
- Files never leave the device; offline on iPhone / iPad / Android
- **English is the base language, with Simplified Chinese localization**

> Planning docs: [PLAN](docs/PLAN.md), [competitor analysis](docs/COMPETITOR-COMPARISON.md), [OCCT availability](docs/OCCT-AVAILABILITY.md), [mobile strategy](docs/MOBILE-STRATEGY.md), [pre-development checklist](docs/PRE-DEVELOPMENT-CHECKLIST.md).

## Current iOS scaffold

The first iOS milestone is in `ios/`:

- SwiftUI app, Swift 6 strict concurrency, iOS 17+
- iPhone bottom toolbar + iPad three-column layout
- WKWebView 3D viewport with Three.js, per-part selection, display modes, tree, explode, section with caps, face/3-point section, exact section area/perimeter + SVG/DXF export (mm, layer, POLYLINE)
- Native OCCT 8.0.2 kernel: STEP open, nested XCAF product tree, per-part tessellation, STEP colors, exact measurement + face info + edge length bridge (with edge highlight, vertex snapping with hover preview, unified measurement modes, adaptive edge picking, persistent annotations and history, structured PDF inspection report with model info, grouped/hierarchical BOM with assembly rollups, BOM override import/export, per-part material overrides, section feature geometric/nominal/GD&T checks plus 3D mesh-surface flatness/profile with local datum frames, reusable zlib-compressed report template import/export with logo files and subset custom fonts, dual logo position/size, title/header colors and background patterns, signed BOM CSV metadata, column mapping, clipboard paste and batch table editing, bounds/hash and viewport snapshot, label de-overlap and leader lines, smart vertex/edge preview, history focus, edge-edge/edge-face angles with supplements, reference-directed signs, full measurement presets with entities, reference, mode and iCloud sync, one-tap viewport screenshots, exact B-Rep local surface normals for sections, DXF/SVG layers, true W/H/radial/diameter DXF dimensions, exact arcs/ellipses/splines)
- English base language, Simplified Chinese localization
- Custom `assemview://` scheme for bundled assets and native mesh files
- File picker + STEP/STP document types; bundled sample for debug

## Stack

| Layer | Choice |
| --- | --- |
| iOS | SwiftUI + WKWebView (3D viewport) |
| Android | Jetpack Compose + WebView (later) |
| Geometry | OpenCascade Technology 8.0.2 native C++ (xcframework / .so) |
| 3D | Three.js + three-mesh-bvh |
| Native bridge | Swift/ObjC++, Kotlin/JNI |
| Tests | XCTest + Compose UI Test + Vitest |

## Build

```bash
# 1. Build the iOS OCCT xcframework (first time only)
./scripts/build-occt-ios.sh

# 2. Build the Three.js viewer and copy it into the iOS bundle
./scripts/build-viewer.sh

# 3. Generate the Xcode project
cd ios
xcodegen generate
open AssemView.xcodeproj

# Or build for the simulator from the command line
./scripts/build-ios.sh
```

See [ios/README.md](ios/README.md) for details.

## Docs

- [docs/PLAN.md](docs/PLAN.md) — product and technical plan
- [docs/COMPETITOR-COMPARISON.md](docs/COMPETITOR-COMPARISON.md) — MöbiusCAD vs tegos
- [docs/OCCT-AVAILABILITY.md](docs/OCCT-AVAILABILITY.md) — OCCT 8.0.2 build check
- [docs/MOBILE-STRATEGY.md](docs/MOBILE-STRATEGY.md) — iOS-first / Android-second plan
- [docs/PRE-DEVELOPMENT-CHECKLIST.md](docs/PRE-DEVELOPMENT-CHECKLIST.md) — pre-coding checklist


## Release

- License: MIT for the app; see `LICENSE`.
- Third-party notices: `THIRD-PARTY-NOTICES.md`.
- App Store/TestFlight checklist: `docs/APP-STORE.md`.
- Privacy policy: `docs/PRIVACY.md` / `docs/privacy.html`.
- Screenshots: run `./scripts/capture-screenshots.sh` (output in `docs/screenshots/`).
- Privacy manifest: `ios/AssemView/Resources/PrivacyInfo.xcprivacy`.
- Archive build: `DEVELOPMENT_TEAM=... ./scripts/archive-ios.sh`.
