# Performance notes

## iPad mini baseline

Device: iPad mini (5th generation), iPad11,1, iOS 26.7.3  
Fixture: `step/装配组合.STEP` (38.8 MB, STEP AP214, 101 parts, 6 assemblies)

Measured with a signed Debug build. Timings include real device GPU/CPU and
cache I/O. The first load was performed from an empty app data container.

| Scenario | Before optimization | Current |
| --- | ---: | ---: |
| Cold load | ~100–110 s | 33.92 s |
| Cached reopen | ~39 s | 1.61 s |
| STEP open/tree complete (cold) | ~35 s | 18.83 s |
| Whole-model parallel mesh complete (cold) | Not present | 29.04 s |
| All instanced mesh handoff complete (cold) | ~44 s combined | 33.92 s |
| Background edge generation | Included in load / 8.56 s | 1.53 s |
| Mesh cache payload | 34.2 MB / 101 files | 6.27 MB / 31 files |
| Edge cache payload | 73.9 MB / 101 files | 4.92 MB / 31 files |
| Geometry reused by instances | none | 70 of 101 parts |

The cold-load checkpoints were cumulative:

- file hash: 0.18 s
- STEP open and tree build: 18.83 s
- whole-model parallel mesh pass: 29.04 s
- all instance meshes delivered to the viewport: 33.92 s
- background edge generation: 1.53 s after the model became visible

The cache contains one 11.3 MB BinXCAF document, one 25 KB tree manifest,
31 local meshes, 31 local edge sidecars, and a 19 KB cache manifest. A cached
reopen reached the first interactive model state in 1.61 s.

The UI is no longer blocked by edge-data transfer. Edge JSON files are generated
after the model is visible and delivered only when measurement mode requests
them.

## Implemented optimizations

- BinXCAF document cache avoids reparsing STEP on cache hits.
- Whole-model OCCT mesh pass reuses triangulations across instance parts.
- Parts with identical geometry now export one local mesh and one local edge
  sidecar; the viewer applies each instance transform instead of storing 101
  duplicate world-space copies.
- Adaptive linear deflection based on model diagonal for large assemblies.
- STEP transfer skips unused layers, properties, PMI, materials and views.
- Tree generation no longer computes unused bounds, volume, mass and density.
- Binary property-list cache manifest replaces JSON.
- Edge data is stored in per-geometry sidecar files instead of one large
  manifest.
- Line edges use two points; curved edges use seven points.
- Edge JSON precision is reduced to 0.001 mm-scale visual data; exact values
  still come from the native B-Rep measurement API.
- Multi-model LRU keeps up to five caches, including mesh and edge sidecars.
- Edge delivery uses WebKit backpressure and only starts when measuring.

## Remaining bottlenecks

Cold loading is still dominated by first-time STEP parsing and tessellating the
31 unique geometries. The next large gains would require:

- streaming cached meshes before reopening the native measurement document;
- caching a parsed intermediate format during file import;
- reducing STEP entity transfer further;
- parallelizing independent STEP subtrees where OCCT permits it;
- hardware profiling of memory and WebGL frame time on older devices.
