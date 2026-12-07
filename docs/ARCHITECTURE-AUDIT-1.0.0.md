# AssemView 1.0.0 Architecture Audit

## Scope

This audit covers the iOS presentation layer, document lifecycle, OCCT kernel
bridge, measurement persistence, WebView command/event boundary, rendering
state, and build/cache behavior.

## Layer boundaries

- `AppModel` owns user-visible application state and coordinates services.
- `DocumentSession` owns document loading, cancellation, cache generation, and
  mesh/edge preparation.
- `KernelClient` serialises all OCCT access and owns native document lifetime.
- `MeasurementStore` owns measurement drafts and saved history.
- `MeasurementService` owns asynchronous native measurement requests.
- `ViewerBridge`, `ViewerCommand`, and `ViewerEvent` form the typed native/WebView
  boundary.
- `viewer/src/main.ts` owns scene rendering and transient interaction state.

## Fixed in the 1.0.0 audit

1. Document changes now form a transaction: measurement mode is stopped before
   opening, but the active file name and measurement log are committed only
   after the new tree loads successfully.
2. Opening a document clears stale native document state, and cancellation now
   cancels loading, edge preparation, and edge delivery tasks.
3. Measurement history has one write path: explicit named save. Draft updates
   can no longer create or mutate saved records implicitly.
4. Measurement logs are keyed by content fingerprint rather than source path,
   with legacy path-based logs migrated on first load. Legacy records without
   names or dates remain decodable.
5. Log write failures are surfaced instead of reporting a successful save.
6. Cached models now reject incomplete caches when any mesh or edge-data file is
   missing, preventing measurement modes from silently losing selectable edges.
7. Edge selection uses the fast raycast path first and only runs the
   screen-space projected-edge fallback when needed.
8. STEP color handling uses linear RGB consistently, prioritises instance color,
   resolves transformed subshape colors, and corrects paired housing exports
   with inconsistent white appearance assignments.
9. Marketing version is fixed at `1.0.0`.

## Release invariants

- A failed document open must not replace the active document's history.
- Only an explicit save operation may append measurement history.
- A document transition must leave no active measurement overlay behind.
- Missing edge cache data invalidates the model cache.
- All native OCCT access remains serialised by `KernelClient`.
- WebView communication uses typed commands/events rather than ad-hoc strings in
  `AppModel`.

## Deferred structural work

`viewer/src/main.ts` and `core/src/assemview.cpp` remain large. Splitting them
mechanically now would create disproportionate regression risk for a feature
frozen 1.0.0 release. The safe next step is incremental extraction behind the
existing API boundaries: viewer measurement/selection controllers first, then
STEP color/style import from native document opening.
