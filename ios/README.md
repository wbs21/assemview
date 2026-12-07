# AssemView iOS

SwiftUI app with a WKWebView 3D viewport and a native OCCT 8.0.2 kernel.

## Requirements

- macOS with Xcode 27+
- `xcodegen` (`brew install xcodegen`)
- Node 20+ / npm
- OCCT 8.0.2 source in `../OCCT-8_0_2` (restore with `../scripts/bootstrap-occt.sh`)

## Architecture

- `DocumentSession` owns OCCT document lifecycle, hash/cache, tessellation and cancellation; all file and cache I/O runs off the main actor and stale opens are rejected by sequence number.
- `MeasurementStore` owns measurement presentation state and history; `MeasurementService` turns viewer requests into kernel calls and results.
- `ViewerEvent` decodes WebView messages into typed events, so `AppModel` never walks string-keyed dictionaries.
- `BOMBuilder` is a pure tree-to-BOM transform with unit tests.
- `ReportService` builds/writes the PDF from measurements and BOM, returning typed results.
- `ViewerCommand` + `ViewerBridge.handleCommand` replace ad-hoc JavaScript string calls with typed JSON commands.
- `DebugAutomation` isolates launch-argument test hooks from the production view.
- `LegacyDataCleanup` removes settings/files left by removed features.
- `KernelClient` keeps cancellation independent from the tessellation lock.

## Build and run

```bash
# 1. Restore and build the iOS OCCT xcframework (first time only, takes a while)
./scripts/bootstrap-occt.sh
./scripts/build-occt-ios.sh

# 2. Build the Three.js viewer and copy it into the app bundle
./scripts/build-viewer.sh

# 3. Generate the Xcode project and build for the simulator
./scripts/build-ios.sh
```

Or open `AssemView.xcodeproj` after `xcodegen generate` and set your
`DEVELOPMENT_TEAM` for a device build.

## Layout

- `AssemView/App/` — app entry, shell, model, `KernelClient`, localization
- `AssemView/Features/` — viewport and structure tree
- `AssemView/Viewer/` — WKWebView host, JS bridge, `assemview://` scheme
- `AssemView/en.lproj/`, `AssemView/zh-Hans.lproj/` — localization
- `AssemView/Resources/viewer/` — built Three.js bundle (generated)
- `project.yml` — XcodeGen spec
- `../core/` — C++ OCCT kernel, C ABI, xcframework

## Current status

- Swift 6 strict concurrency, iOS 17+, iPhone + iPad.
- SwiftUI shell: iPhone bottom toolbar; the structure tree is hidden by default and slides in as a translucent left-edge drawer on iPhone and iPad.
- WKWebView + Three.js viewport, part selection with hide/show/isolate/ghost actions, tree hide/show/isolate/ghost, shaded display with edge overlay, explode slider, XYZ section plane with offset/flip.
- Native OCCT: STEP open, nested XCAF product tree, progressive per-part tessellation, exact B-Rep distance/angle + face info + edge length + vertex snapping, STEP part colors.
- Unified measurement modes: Distance / Angle / Edge / Face.
- Angle mode supports face-face, edge-edge and edge-face (planar) basic acute-angle measurements.
- Adaptive edge picking, vertex snapping, measurement history (re-select, delete, clear, PDF).
- One-tap viewport screenshot via the camera button.
- PDF inspection report: fixed title, file/date, parts/assemblies count, measurement table and a basic flat BOM (`No. / Part / Parent / Qty`).
- Section display: X/Y/Z plane, offset and flip.
- File-level BinXCAF + mesh + edge cache keyed by SHA-256; the 38.8 MB / 101-part test assembly reopens from cache in 1.61 s on iPad mini.
- Duplicate instances share local geometry and edge data: the 101-part test assembly exports only 31 geometries and reuses 70 instances.
- Multi-model LRU keeps up to five cached assemblies; edge sidecars are loaded only when measurement mode is requested.
- Seven interface languages: English, Simplified Chinese, Traditional Chinese, French, German, Spanish and Japanese.

## Debug launch arguments

- `-OpenSample` — open the bundled `as1_pe_203.stp`
- `-OpenColoredSample` — open a colored AP214 sample
- `-OpenTree` — open the tree sheet on iPhone
- `-DemoExplode` — open the sample and animate the exploded view
- `-HidePart` — open the sample and hide the first part
- `-TestMeasure` — request an exact OCCT measurement
- `-TestAngle` — measure an angle between two faces
- `-TestEdgeAngle` — measure an angle between two B-Rep edges
- `-TestEdge` — show an exact edge length
- `-TestVertex` — measure between two B-Rep vertices
- `-MeasureModes` — show the measurement mode picker
- `-TestScreenshot` — capture the viewport and open the share sheet
- `-TestGhost` — ghost the first part to verify transparency
- `-TestSelect` — select the first part to verify the viewport action card
- `-ExportHistory` — write the inspection PDF to the app temp directory
- `-OpenHistory` — open the inspection report sheet
- `-SlowLoad` — delay between parts to inspect loading UI
- `-CancelLoad` — cancel a slow load after 1.5 s
- `-DemoSection` — open with a section plane
- `-OpenSectionPanel` — open section controls

## Known limits

- Product assemblies expand through nested XCAF references; unnamed SOLID/COMPOUND subshapes are kept as one part.
- Exact distance/angle, face info, edge length and vertex snapping use the native OCCT bridge; touch picking still needs device QA.
- Curved edges use the tangent at the edge midpoint and are marked approximate; edge-face angles only apply to planar faces.
- Measurement history is session-only and capped at 100 records.
- The PDF report uses a fixed title and fixed sections: parts/assemblies count, measurement table and a flat BOM. No model cards, snapshot, branding, templates, GD&T or CSV.
- Section exports (SVG/DXF) and the diameter regression sample were removed.
- Measurement presets and iCloud preset sync were removed.
- Material density table, per-part/quantity overrides, BOM editing/import/export and BOM table were removed.
- Angle supplements, directed angles and reference picking were removed.
- Face-picked, curved-face and three-point sections were removed.
- Loading is progressive and cancellable during tessellation; STEP parsing itself is synchronous.
- Up to five model caches are retained with LRU eviction. Only the current imported STEP copy is kept.

## Tests

```bash
cd viewer
npm test

cd ../ios
xcodebuild test -project AssemView.xcodeproj -scheme AssemView \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  CODE_SIGNING_ALLOWED=NO
```

XCTest covers BOM grouping and pagination, measurement store/history, viewer
event decoding, ghost/visibility/isolate cascades, typed viewer commands, the
required-reason privacy manifest declaration, and a real OCCT-backed STEP-open
integration test. Vitest covers viewer measurement-pick precedence, including
vertex snapping.

## Next

1. Further cold-load tuning for first-time STEP parsing and unique-geometry tessellation.
2. Device QA for touch picking and measurement flow.
3. Device QA for external file opening, PDF sharing and large assemblies.
4. TestFlight and App Store signing.
