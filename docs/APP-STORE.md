# App Store / TestFlight Checklist

## App identity

- Name: **AssemView**
- Version: **1.0.0 (202612070001)**
- Bundle ID: `com.assemview.app`
- Apple App ID: `527657787G`
- SKU: `assemview-ios-001`
- Primary locale: `en-US`
- Primary category: Productivity (secondary: Graphics & Design)
- Subtitle: `STEP viewer with exact B-Rep`
- Age rating: 4+
- In-App Purchases: none
- Price: Free
- License: GPL-3.0-only (app code); OCCT is LGPL-2.1-only with the Open CASCADE Exception 1.0
- Minimum iOS: 17.0
- Devices: iPhone and iPad
- Marketing URL: `https://wbs21.github.io/assemview/`
- Support URL: `https://wbs21.github.io/assemview/support.html`
- Privacy URL: `https://wbs21.github.io/assemview/privacy.html`

## Positioning

AssemView is a native iOS STEP viewer for assemblies. It uses Open CASCADE
Technology for exact B-Rep geometry, while the Three.js viewport stays fast on
mobile. Users can inspect the product tree, hide parts, explode the assembly,
section it, measure exact distance/angle/edge length, snap to vertices, and
export a PDF inspection report with a measurement table and basic BOM.

No account, cloud upload, or analytics is required. Models stay on the device.

## Suggested App Store text

### Promotional text

Open STEP assemblies on iPhone and iPad, inspect the product tree, section and
measure exact B-Rep geometry, and export a clean PDF inspection report.

### Description (English)

AssemView is a free, open-source STEP viewer built for iPhone and iPad.

- Open STEP/STP assemblies with a nested product tree.
- Select a part in the viewport or tree to hide, show, isolate or ghost it; animate a one-tap exploded view.
- Section by X/Y/Z plane with offset and flip.
- Measure exact B-Rep distance, angle, edge length, face area, radius and
  diameter.
- Snap to vertices, preview edges, and keep a measurement history for review
  and PDF export.
- Export a paginated PDF inspection report with a measurement table and a basic
  flat BOM.
- English, Simplified Chinese, Traditional Chinese, French, German, Spanish and Japanese.

AssemView runs on-device. No account, no upload, no tracking.

### Description (Simplified Chinese)

AssemView 是一款面向 iPhone 和 iPad 的免费开源 STEP 查看器。

- 打开 STEP/STP 装配体，查看嵌套产品结构树。
- 在视口或结构树中选择零件后隐藏/显示/隔离/半透明，一键爆炸视图。
- 支持 X/Y/Z 轴向剖切、偏移和翻转。
- 精确测量 B-Rep 距离、角度、边长、面积、半径和直径。
- 顶点吸附、边预览，测量结果保留在历史记录中并可导出 PDF。
- 生成包含测量表格和基础 BOM 的 PDF 检验报告。
- 支持英语、简体中文、繁体中文、法语、德语、西班牙语和日语。

所有处理均在设备本地完成，无需账号、不上传模型、不做跟踪。

### Keywords

STEP, STP, CAD, viewer, assembly, B-Rep, measure, section, PDF, OCCT,
3D, engineering, 装配, 测量, 剖切

## App Review notes

- No account or login is required.
- On launch, a sample assembly is visible. Tap **Open Sample** on the sample card to load the bundled real STEP model through the native OCCT kernel.
- Use **Measure** to test exact B-Rep distance and angle measurement.
- Use **Tree**, **Section**, **Explode** and **Export** to test the other review features.
- The bundled sample is included only so reviewers can test the app without importing an external file.
- Models remain on the device. There is no server-side processing.

## Privacy

Support and privacy URLs:

```text
https://wbs21.github.io/assemview/support.html
https://wbs21.github.io/assemview/privacy.html
```

The policy source is `docs/PRIVACY.md` and `docs/privacy.html`.

- No data collected.
- No tracking.
- No third-party analytics or advertising SDKs.
- Models are read from the document picker or bundled samples and cached in
  the app container.
- `PrivacyInfo.xcprivacy` declares no tracking and no collected data. It
  declares app-owned UserDefaults access under required reason `CA92.1`.

Update the App Store privacy answers to "Data Not Collected".

## Export compliance

`ITSAppUsesNonExemptEncryption` is set to `false`. The app uses only system
networking/WebKit primitives and no custom cryptography.

## GPL source and App Store distribution

- Repository source is GPL-3.0-only.
- Stable GPL corresponding-source URL: https://github.com/wbs21/assemview/blob/main/GPL-SOURCE-OFFER.md
- Every uploaded build must have a matching, immutable source package linked from that page.
- The copyright holder may distribute the App Store binary under separate terms while keeping the repository under GPL-3.0-only.
- External contributions require the signed CLA at https://github.com/wbs21/assemview/blob/main/CLA.md.
- Confirm the final distribution strategy with counsel before the first public upload.

## TestFlight checklist

1. Set `DEVELOPMENT_TEAM` and run `./scripts/archive-ios.sh`. The script assigns a unique build number and lints the privacy manifest in the source tree, archived app, and exported IPA.
2. Upload the exported IPA with Xcode Organizer or Transporter. Never reuse `CFBundleVersion` for a repackaged build.
3. Test on at least one iPhone and one iPad:
   - open `as1_pe_203.stp` from the in-app picker and from Files “Open With”;
   - tree hide/show/isolate/ghost, explode;
   - Distance/Angle/Edge/Face measurement;
   - vertex and edge snapping;
   - XYZ section with offset/flip;
   - inspection PDF and share sheet;
   - basic flat BOM;
   - English, Simplified Chinese, Traditional Chinese, French, German, Spanish and Japanese;
   - dark appearance and rotation.
4. Verify the privacy manifest is present and `plutil -lint` passes in the source, archive, and IPA.
5. Add internal testers and collect crash/performance feedback.
6. Publish the matching GPL source/relinking package from `./scripts/package-compliance-sources.sh` to an immutable GitHub Release and add it to `GPL-SOURCE-OFFER.md`.
7. Record the stable GPL source page in App Store Connect: `https://github.com/wbs21/assemview/blob/main/GPL-SOURCE-OFFER.md`.
8. Verify the CLA/relicensing process before accepting external contributions.

## Screenshots

Capture the current set with:

```bash
./scripts/capture-screenshots.sh
```

Files are written to `docs/screenshots/` (iPhone 1320×2868, iPad 2064×2752):

- `en-iphone-measure.png` — edge/angle measurement on iPhone.
- `en-iphone-section.png` — section plane controls.
- `en-iphone-history.png` — measurement history sheet.
- `en-ipad-tree.png` — iPad sidebar tree + viewport.
- `zh-iphone-measure.png` — Simplified Chinese measurement UI.

## Known limitations

- Per-face materials/textures are not supported (per-face colors are).
- Curved-face sections use a local tangent plane.
- No Android build yet.
- No section SVG/DXF export, measurement presets, BOM material/quantity overrides, report templates/logo/fonts or GD&T in the current build.
