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

- Swift 6 strict concurrency, iOS 17+, iPhone + iPad
- SwiftUI shell: iPhone bottom toolbar, iPad sidebar + detail
- WKWebView + Three.js viewport, selection, display modes, tree, explode slider, section plane, face-picked/three-point section, exact section profile area/perimeter with SVG/DXF export
- Native OCCT: STEP open, nested XCAF product tree, progressive per-part tessellation, exact B-Rep distance/angle + face info + edge length + vertex snapping with hover preview, STEP part colors
- Unified measurement modes: Smart / Distance / Angle / Edge / Face, with mode-specific hints and picking
- Angle mode supports face-face, edge-edge and edge-face (planar) measurement through the native entity API; results include the acute 0–90° angle, the 0–180° supplement for face-face/edge-edge, and a directed sign from the camera view or a picked reference edge/face
- Adaptive edge picking: view-scale-derived tolerance, touch 26 px / mouse 12–16 px, blue hover preview in Edge mode
- Persistent measurement annotations with a history sheet: re-select, swipe-delete, clear all, CSV export, up to 100 records
- Screen-space label de-overlap with dashed leader lines back to the measured geometry
- Smart mode previews both B-Rep vertices and edges: vertex priority with an on-canvas Vertex/Edge type chip, edge preview when no vertex is within tolerance
- Tapping a history record focuses the camera on its annotation with a short eased move
- PDF measurement report: paginated table with document name, totals, exact/approx counts, per-row angle/accuracy/time, plus a full-page current-viewport snapshot
- File-level mesh cache keyed by SHA-256; reopening the same STEP reuses tessellation
- Files: document picker, STEP/STP document types, sample STEP for debug
- English base language; Simplified Chinese follows system/app language
- Custom `assemview://viewer/...` scheme for bundled assets and `mesh/...` for native meshes

## Debug launch arguments

- `-OpenSample` — open the bundled `as1_pe_203.stp`
- `-OpenColoredSample` — open a colored AP214 sample
- `-OpenTree` — open the tree sheet on iPhone
- `-DemoExplode` — open the sample and animate the exploded view
- `-HidePart` — open the sample and hide the first part
- `-TestMeasure` — open the sample and request an exact OCCT measurement
- `-TestAngle` — open the sample, switch to Angle mode, and measure the angle between two faces
- `-TestEdgeAngle` — open the sample and measure the angle between two B-Rep edges
- `-TestAngleReference` — after an edge angle, pick a B-Rep face as the directed reference
- `-TestReferencePreset` — save and re-apply a named reference preset
- `-TestReferencePresetManager` — open the reference preset manager after saving
- `-ExportReferencePresets` — write the reference-preset JSON to the app temp directory
- `-ApplyFirstPreset` — apply the first saved full angle preset after loading the sample
- `-TestPresetMerge` — merge a simulated cloud preset and open the manager
- `-TestInspect` — open the sample and show face type/area/radius
- `-TestEdge` — open the sample and show an exact edge length
- `-TestVertex` — open the sample and measure between two B-Rep vertices
- `-MeasureModes` — open the sample and show the measurement mode picker
- `-SlowLoad` — add a delay between parts to inspect the loading UI
- `-CancelLoad` — cancel a slow load after 1.5 s
- `-DemoSection` — open the sample with a section plane
- `-DemoSectionFace` — open the sample with a mesh face-derived section plane
- `-DemoSectionBRepFace` — open the sample with a section plane derived from an exact planar B-Rep face
- `-DemoSectionCurvedFace` — open the sample with a tangent plane derived from an exact curved B-Rep face
- `-DemoSectionThreePoints` — open the sample with a three-point section plane
- `-DemoSectionProfile` — open the sample, section it, measure the profile, and write SVG/DXF exports
- `-OpenSectionHistory` — open the section panel and its saved-profile history
- `-ExportSectionHistory` — write the section-history ZIP to the app temp directory and log its path
- `-RestoreSectionHistory` — measure a section, change the plane, then restore the saved record
- `-ExportSectionPDF` — write the section-history PDF to the app temp directory and log its path
- `-SectionReportTitle` — set a custom section-report title before exporting
- `-OpenSectionPanel` — open the section controls
- `-OpenHistory` — open the measurement history sheet
- `-FocusHistory` — open the sample, measure, and focus the newest history annotation
- `-ExportHistory` — write the measurement CSV and PDF to the app temp directory and log their paths

## Known limits

- Product assemblies expand through nested XCAF references; assemblies represented only by unnamed SOLID/COMPOUND subshapes are kept as one part.
- Exact distance/angle, face info (type, area, radius), edge length and vertex snapping are wired through the C ABI; touch picking still needs device QA.
- Angle mode reports the acute angle (0–90°): face-face uses analytic axes, edge-edge uses edge tangents, edge-face uses the line/plane angle. Face-face and edge-edge also report the supplement (0–180°) and a directed angle (-180°…180°). The directed reference defaults to the camera view; **Pick Reference** lets the user choose an edge/face axis instead. Reference directions can be saved as named presets and re-applied from the **Presets** menu; presets persist in `UserDefaults`. Angle presets also store both entity references and the measurement mode, so a full angle measurement can be recreated after relaunching the same STEP file. The preset manager supports rename (tap), delete (swipe), JSON import/export, and iCloud key-value sync. Local and cloud lists merge by name/configuration; the newest `updatedAt` wins, and the list stays sorted by name. iCloud sync requires the `com.apple.developer.ubiquity-kvstore-identifier` entitlement and an iCloud-signed build; unsigned simulators show "Sign in to iCloud to sync presets."
- Curved edges use the tangent at the edge midpoint and are marked approximate; edge-face angles are only reported for planar faces.
- Edge hover preview is throttled to 20 fps and raycasts the visible model; very large assemblies may still feel heavy while hovering.
- Measurement history and annotations are session-only; they are not persisted across app launches. History is capped at 100 records.
- Annotation labels use a simple vertical stacking pass; dense clusters can still push labels far from their geometry or off-screen.
- History focus centers the annotation label anchor, not the exact picked point, and pulls the camera back 20% for context.
- The PDF snapshot captures the current web viewport (including CSS labels) with no automatic reframing; black background bands are expected on portrait snapshots.
- A curved-face section uses the tangent plane at the projected pick point; it may clip other parts far from the picked face.
- Section history is session-only (up to 50 records). ZIP export uses store-only entries (no compression) and is generated on demand.
- Restoring an axis record re-applies axis/offset/flip; restoring a custom face record re-applies the exact saved normal/point.
- Section PDF pages draw native line/arc/circle paths; ellipse/spline loops use sampled polylines. Contents lists up to 16 sections per page with 34 pt thumbnails, and page numbers match the section pages. The end Index rows are clickable; the front Contents page remains a visual summary. The custom title is session-only.
- DXF ellipses cover trimmed and full ellipse edges; splines cover planar BSpline edges. Trimmed periodic splines and Bezier/hyperbola/parabola curves fall back to polyline.
- DXF layers: `SECTION_LINE`, `SECTION_ARC`, `SECTION_CIRCLE`, `SECTION_ELLIPSE`, `SECTION_SPLINE`, `SECTION_POLYLINE`, `DIMENSIONS`, `FEATURE_DIMENSIONS`, `ANNOTATION`. Overall W/H dimensions are true R12 `DIMENSION` entities with anonymous blocks and a `STANDARD` DIMSTYLE; feature leaders remain LINE/TEXT.
- Circle/arc features get `R`/`%%c` leader labels and center marks; duplicate split arcs are deduplicated by center+radius.
- SVG dimensions use line/arrow markers + text, not associative CAD dimensions. DXF feature leaders are also LINE/TEXT, not DIMENSION entities.
- Polyline primitives are emitted for every unsupported edge, so DXF exports do not drop curve-only loops.
- CSV/PDF exports use localized type names and timestamps. CSV includes `Angle`, `Supplement` and `Directed` columns; the PDF shows `acute / supplement / directed` in the angle column.
- Mixed vertex/face measurements fall back to mesh distance and are marked approximate.
- Section caps are drawn with a stencil pass; overlapping/complex parts may need refinement.
- Picking any face now uses the exact local B-Rep surface normal and projected point, including cylindrical/spherical faces; mesh normals remain as a fallback.
- Section DXF export emits exact LINE/ARC/CIRCLE/ELLIPSE/SPLINE entities with layers, overall W/H dimension lines, arrowheads and area/perimeter/loop annotations; unsupported curves fall back to POLYLINE.
- Section history keeps up to 50 measured profiles with unique SVG/DXF files, re-select (restoring the plane), share and delete.
- Batch ZIP export packages all saved section SVG/DXF files plus `sections.csv`.
- Section history PDF report: cover summary, paginated Contents page with profile thumbnails/labels/areas/page numbers, one page per section with profile drawing/W-H dimensions/radius-diameter leaders, and a clickable Index at the end. Index rows use CoreGraphics destinations and jump to the matching section page. The report title is editable and appears on the cover and every footer.
- Section SVG uses exact `A` arc commands and `<circle>` elements for lines/arcs/circles; ellipse/spline loops use the sampled profile polyline.
- Section SVG includes grouped profile/dimension/feature-dimension/annotation layers, overall W/H dimension lines with arrow markers, radius/diameter leaders with center marks, and area/perimeter/loop text.
- Loading is progressive and cancellable during tessellation; STEP parsing itself is still synchronous.
- Reopening a file still parses STEP for exact B-Rep measurement, but reuses the cached tessellation.
- Old cache entries are evicted after a successful load; only the current model copy is kept.

## Next

1. Per-feature DXF DIMENSION entities and a clickable front Contents page.
2. Full measurement presets for distance/edge/face modes and model-hash validation.
3. Section profile import into other tools and DXF arc entities.
4. Multi-file cache LRU and TestFlight, privacy manifest, App Store signing.
