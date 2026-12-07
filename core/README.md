# AssemView Core

Native C++ geometry kernel shared by the iOS app and future Android client.

## Implemented

- OCCT 8.0.2 static xcframework for iOS device and simulator
- STEP AP203/AP214 import through `STEPCAFControl_Reader` and XCAF
- Nested product tree, names, colors and bounds
- Whole-model parallel OCCT meshing plus progressive per-part export
- BinXCAF document cache and adaptive large-model deflection
- Exact B-Rep distance, angle, face information, edge length and vertex/edge data
- XYZ section profiles
- Cooperative cancellation and C ABI in `include/assemview.h`

## Build

```bash
./scripts/bootstrap-occt.sh
./scripts/build-occt-ios.sh
```

The generated `AssemViewOCCT.xcframework` is intentionally excluded from Git.
See `docs/OPEN-SOURCE-COMPLIANCE.md` for release packaging and relinking notes.

## License

GPL-3.0-only. See the repository root `LICENSE` for the full text.
