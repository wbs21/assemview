# AssemView iOS

SwiftUI app with a WKWebView 3D viewport and a native OCCT 8.0.2 kernel.

## Requirements

- macOS with Xcode 27+
- `xcodegen` (`brew install xcodegen`)
- Node 20+ / npm
- OCCT 8.0.2 source in `../OCCT-8_0_2`

## Build and run

```bash
# 1. Build the iOS OCCT xcframework (first time only, takes a while)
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
- SwiftUI shell: iPhone bottom toolbar, iPad sidebar + detail.
- WKWebView + Three.js viewport, selection, display modes, tree, explode slider, section plane, face-picked/three-point section, exact section profile area/perimeter.
- Native OCCT: STEP open, nested XCAF product tree, progressive per-part tessellation, exact B-Rep distance/angle + face info + edge length + vertex snapping with hover preview, STEP part colors.
- Unified measurement modes: Smart / Distance / Angle / Edge / Face.
- Angle mode supports face-face, edge-edge and edge-face (planar) measurement; results include acute angle, supplement and directed reference sign.
- Adaptive edge picking, vertex/edge preview, persistent annotations, measurement history (re-select, delete, clear, PDF).
- One-tap viewport screenshot via the camera button.
- PDF inspection report: model information cards (parts, assemblies, measurements, display, section, explode, units, app version), structured measurement table, optional grouped or hierarchical BOM with native material/volume/weight, optional viewport snapshot.
- Section display: axis, picked face, B-Rep tangent plane, three-point plane, caps, exact area/perimeter/loops.
- File-level mesh cache keyed by SHA-256; reopening the same STEP reuses tessellation.
- English base language; Simplified Chinese follows system/app language.

## Debug launch arguments

- `-OpenSample` — open the bundled `as1_pe_203.stp`
- `-OpenColoredSample` — open a colored AP214 sample
- `-OpenTree` — open the tree sheet on iPhone
- `-DemoExplode` — open the sample and animate the exploded view
- `-HidePart` — open the sample and hide the first part
- `-TestMeasure` — request an exact OCCT measurement
- `-TestAngle` — measure an angle between two faces
- `-TestEdgeAngle` — measure an angle between two B-Rep edges
- `-TestAngleReference` — pick a B-Rep face as the directed reference
- `-TestInspect` — show face type/area/radius
- `-TestEdge` — show an exact edge length
- `-TestVertex` — measure between two B-Rep vertices
- `-MeasureModes` — show the measurement mode picker
- `-TestScreenshot` — capture the viewport and open the share sheet
- `-ExportHistory` — write the inspection PDF to the app temp directory
- `-FocusHistory` — focus the newest history annotation
- `-OpenHistory` — open the inspection report sheet
- `-SlowLoad` — delay between parts to inspect loading UI
- `-CancelLoad` — cancel a slow load after 1.5 s
- `-DemoSection` — open with a section plane
- `-DemoSectionFace` — section from a mesh face
- `-DemoSectionBRepFace` — section from an exact planar B-Rep face
- `-DemoSectionCurvedFace` — section from a curved B-Rep face
- `-DemoSectionThreePoints` — section from three points
- `-DemoSectionProfile` — section and measure the profile
- `-OpenSectionPanel` — open section controls

## Known limits

- Product assemblies expand through nested XCAF references; unnamed SOLID/COMPOUND subshapes are kept as one part.
- Exact distance/angle, face info, edge length and vertex snapping use the native OCCT bridge; touch picking still needs device QA.
- Curved edges use the tangent at the edge midpoint and are marked approximate; edge-face angles only apply to planar faces.
- Edge hover preview is throttled to 20 fps; very large assemblies may still feel heavy.
- Measurement history and annotations are session-only and capped at 100 records.
- The PDF report uses fixed title/header styling; no logo, custom font, template, CSV or section-feature/GD&T pages.
- Section exports (SVG/DXF) and the diameter DIMENSION regression sample were removed.
- Measurement presets and iCloud preset sync were removed.
- Material density table, per-part/quantity overrides, BOM import/export and BOM table were removed; BOM material/volume/weight comes only from the STEP/XCAF data.
- Annotation labels use a simple stacking pass; dense clusters may push labels far from geometry.
- The PDF snapshot captures the current web viewport with no automatic reframing; black background bands are expected on portrait snapshots.
- Section caps use a stencil pass; complex overlapping parts may need refinement.
- Loading is progressive and cancellable during tessellation; STEP parsing itself is synchronous.
- Old cache entries are evicted after a successful load; only the current model copy is kept.

## Next

1. Multi-file cache LRU and large-assembly performance tuning.
2. Device QA for touch picking, annotations and section caps.
3. TestFlight, privacy manifest and App Store signing.
