# App Store screenshots

Generated with `./scripts/capture-screenshots.sh` from the simulator build.

- `en-iphone-measure.png` — iPhone, English, edge/angle measurement.
- `en-iphone-section.png` — iPhone, English, section profile and export.
- `en-iphone-history.png` — iPhone, English, measurement history.
- `en-ipad-tree.png` — iPad, English, sidebar tree and viewport.
- `zh-iphone-measure.png` — iPhone, Simplified Chinese, measurement.

The script boots `iPhone 18 Pro Max` and `iPad Pro 13-inch (M5)`, installs the
current simulator build, and captures the screenshots after the debug launch
actions finish. Re-run it after UI changes.

## Dimensions

- iPhone screenshots: 1320 x 2868 (6.9-inch App Store size).
- iPad screenshot: 2064 x 2752 (13-inch iPad Pro App Store size).

The script forces the simulator appearance to dark before capture so the
viewport and translucent controls are consistent.
