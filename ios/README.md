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
- One-tap viewport screenshot via the camera button; captures the current model, section plane, explode state and CSS annotation labels, then opens the system share sheet
- PDF inspection report: model information cards (parts, assemblies, display, section, explode, units, app version, bounds, SHA-256, default density), structured measurement table (#, type, value, angle, supplement, directed, accuracy, time), optional grouped or hierarchical BOM (quantity, material, volume, weight, hierarchy path), section feature dimensions with geometric, size-nominal and GD&T validation for position/profile/straightness/flatness/circularity, datum A/B/C frames, true-position results, 3D mesh-surface flatness/profile with a local datum A/B/C frame, editable report title/company, logo files, dual-logo layout with independent positions/sizes, configurable logo position/header color/header background/title color/background pattern, classic/centered/minimal layouts, system/serif/rounded/monospaced or imported custom-font headers with adjustable title size repeated on continuation pages, conflict-aware compressed importable/exportable report templates with embedded subset fonts, PDF preview, and a full-page current-viewport snapshot
- 3D surface GD&T from the Face Info card: parses the selected face's mesh range, fits a least-squares local plane, reports flatness/profile/RMS and an orthonormal A/B/C frame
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
- `-ReportBranding` — set a custom report title/company, default density and hierarchical BOM before exporting
- `-ReportLogo` — apply a generated demo logo with the centered header template
- `-TestBOMExport` / `-TestBOMImport` — export or import BOM quantity and material overrides
- `-TestReportTemplate` — save, mutate and re-apply a report template
- `-TestReportPreview` — write a report preview PDF to the app temp directory
- `-TestSectionFeatures` — log section feature count, max deviation and tolerance result; write the feature CSV
- `-TestLongReport` — append 36 synthetic measurements to test multi-page continuation headers
- `-TestNominal` — set a deliberately out-of-tolerance nominal on the first section feature and log/write the feature CSV and PDF
- `-TestHeaderFont` — switch the report header to Serif 27 pt
- `-TestTemplateRoundTrip` — save, export, rename and re-import a report template
- `-TestBOMCSV` — export the BOM override CSV and import it back
- `-TestGDT` — create an out-of-tolerance position frame, write the feature CSV and GD&T preview PDF
- `-TestGDTForm` — apply straightness and circularity frames and log their numeric results
- `-TestDualLogo` — render a dual-logo report with title color and header background
- `-TestSurfaceGDT` — inspect a face and log mesh-surface flatness/profile/RMS
- `-TestHeaderStyle` — apply a blue left-logo rounded header at 26 pt
- `-TestCustomFont` — import `Documents/TestFont.ttf`, register it and render a custom-font PDF
- `-TestReportReset` — save a template, reset report settings and log the restored defaults
- `-DemoDiameterSection` — open a cylinder sample and create a Z-section for diameter DIMENSION regression
- `-TestInspect` — open the sample and show face type/area/radius
- `-TestEdge` — open the sample and show an exact edge length
- `-TestVertex` — open the sample and measure between two B-Rep vertices
- `-MeasureModes` — open the sample and show the measurement mode picker
- `-TestScreenshot` — capture the viewport and open the share sheet
- `-SlowLoad` — add a delay between parts to inspect the loading UI
- `-CancelLoad` — cancel a slow load after 1.5 s
- `-DemoSection` — open the sample with a section plane
- `-DemoSectionFace` — open the sample with a mesh face-derived section plane
- `-DemoSectionBRepFace` — open the sample with a section plane derived from an exact planar B-Rep face
- `-DemoSectionCurvedFace` — open the sample with a tangent plane derived from an exact curved B-Rep face
- `-DemoSectionThreePoints` — open the sample with a three-point section plane
- `-DemoSectionProfile` — open the sample, section it, measure the profile, and write SVG/DXF exports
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
- The PDF BOM can be grouped or hierarchical; grouped rows show the first hierarchy path. Assembly rows aggregate quantity, volume and weight across their descendants. Material/weight come from XCAF material data, a per-part material override, or the manual default density when density is absent. Volume is converted from mm³ to cm³. The BOM Hierarchy screen uses an expandable assembly outline and lets a part choose a material from the density table.
- Report settings (title, company, logo files, dual-logo layout/positions/sizes, header color/background/title color/pattern, header layout/font/title size, default density, tolerance, grouped/hierarchical BOM, model info/BOM/snapshot toggles) persist in `UserDefaults`; the report can be exported with zero measurements. Logos are stored as PNG files under Application Support instead of `UserDefaults`; templates embed their logos for portability. Named report templates store the full settings set and support apply/save/rename/delete/import/export; import resolves conflicts by Keep Newest, Replace All or Keep Local. The preview renders the actual PDF (including the viewport snapshot when enabled). Reset restores defaults but keeps saved templates. Custom `.ttf`/`.otf` fonts are copied into Application Support and registered with CoreText. Template export is zlib-compressed (`.avtemplates`) and embeds a best-effort TrueType subset for report glyphs; CFF/OTTO fonts fall back to the full data. Header background patterns are solid/dots/grid/diagonal and dual-logo positions/sizes are independent.
- BOM quantity/material overrides export to hash-tagged JSON or CSV and can be imported back; JSON/CSV model hashes are validated, unsupported CSV format versions are rejected, unknown materials are created from the file density, and quantity overrides flow into grouped and hierarchical BOM totals. CSV v2 export includes `FormatVersion`, `ModelHash` and a SHA-256 `MetadataSignature` over the model/version metadata; v1 files are accepted as legacy and v2 signatures are verified on import. The signature covers metadata only, so quantity/material rows remain editable. The **BOM Table** screen supports batch quantity/material editing, clipboard paste (TSV/CSV), and resetting all overrides for the current model. CSV import shows a column-mapping sheet with source preview and optional Node ID/Name/Path/Quantity/Material/Material ID/Density columns.
- Section feature analysis lists each line/arc/circle/ellipse/polyline primitive with its dimension, center, geometric deviation, optional size nominal/upper/lower tolerance, and optional GD&T feature-control frame. Position frames use datum A as origin, datum B as rotation, and optional datum C as a secondary origin shift; true position is compared with the frame tolerance under RFS/MMC/LMC modifiers. Profile uses the primitive-to-sampled-profile deviation, straightness/flatness use the least-squares line residual range (flatness is a 2D section surrogate and only applies to line features), and circularity uses the radial range around the arc/circle center. Position/size failures are red, geometric/form failures orange, and passes green across the UI, CSV and PDF. A dedicated PDF GD&T Frames page draws each frame. Datums A/B/C are editable in the Section panel, with C optionally included in the position frame. Nominals/frames are stored per model hash and feature index. The Face Info card can run a mesh-based 3D surface analysis: flatness/profile/RMS are computed from the selected face tessellation and a local least-squares plane, with an orthonormal A/B/C frame shown for reference.
- Circle features export as DXF diameter `DIMENSION` entities (type 35) and arcs as radius `DIMENSION` entities (type 36); the bundled `diameter_sample.stp` covers the diameter path.
- Annotation labels use a simple vertical stacking pass; dense clusters can still push labels far from their geometry or off-screen.
- History focus centers the annotation label anchor, not the exact picked point, and pulls the camera back 20% for context.
- The PDF snapshot captures the current web viewport (including CSS labels) with no automatic reframing; black background bands are expected on portrait snapshots.
- The screenshot button captures the WKWebView viewport and CSS labels, not the SwiftUI measurement card/toolbars; output resolution follows the device.
- A curved-face section uses the tangent plane at the projected pick point; it may clip other parts far from the picked face.
- DXF ellipses cover trimmed and full ellipse edges; splines cover planar BSpline edges. Trimmed periodic splines and Bezier/hyperbola/parabola curves fall back to polyline.
- DXF layers: `SECTION_LINE`, `SECTION_ARC`, `SECTION_CIRCLE`, `SECTION_ELLIPSE`, `SECTION_SPLINE`, `SECTION_POLYLINE`, `DIMENSIONS`, `FEATURE_DIMENSIONS`, `ANNOTATION`. Overall W/H dimensions, radial features and diameter features are true R12 `DIMENSION` entities with anonymous blocks and a `STANDARD` DIMSTYLE.
- Circle/arc features get `R`/`%%c` leader labels and center marks; duplicate split arcs are deduplicated by center+radius.
- SVG dimensions use line/arrow markers + text, not associative CAD dimensions.
- Polyline primitives are emitted for every unsupported edge, so DXF exports do not drop curve-only loops.
- CSV/PDF exports use localized type names and timestamps. CSV includes `Angle`, `Supplement` and `Directed` columns; the PDF uses separate angle/supplement/directed columns.
- Mixed vertex/face measurements fall back to mesh distance and are marked approximate.
- Section caps are drawn with a stencil pass; overlapping/complex parts may need refinement.
- Picking any face now uses the exact local B-Rep surface normal and projected point, including cylindrical/spherical faces; mesh normals remain as a fallback.
- Section DXF export emits exact LINE/ARC/CIRCLE/ELLIPSE/SPLINE entities with layers, overall W/H dimension lines, arrowheads and area/perimeter/loop annotations; unsupported curves fall back to POLYLINE.
- Section SVG uses exact `A` arc commands and `<circle>` elements for lines/arcs/circles; ellipse/spline loops use the sampled profile polyline.
- Section SVG includes grouped profile/dimension/feature-dimension/annotation layers, overall W/H dimension lines with arrow markers, radius/diameter leaders with center marks, and area/perimeter/loop text.
- Loading is progressive and cancellable during tessellation; STEP parsing itself is still synchronous.
- Reopening a file still parses STEP for exact B-Rep measurement, but reuses the cached tessellation.
- Old cache entries are evicted after a successful load; only the current model copy is kept.

## Next

1. Full measurement presets for distance/edge/face modes and model-hash validation.
2. Section profile import into other tools and DXF arc entities.
3. Nominal CAD-surface profile and full 3D datum constraint solving.
4. Multi-file cache LRU and TestFlight, privacy manifest, App Store signing.
