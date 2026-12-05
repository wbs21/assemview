# App Store / TestFlight Checklist

## App identity

- Name: **AssemView**
- Bundle ID: `com.assemview.app`
- Primary category: Productivity (secondary: Graphics & Design)
- Price: Free
- License: MIT (app code); OCCT is LGPL-2.1 with exception
- Minimum iOS: 17.0
- Devices: iPhone and iPad

## Positioning

AssemView is a native iOS STEP viewer for assemblies. It uses Open CASCADE
Technology for exact B-Rep geometry, while the Three.js viewport stays fast on
mobile. Users can inspect the product tree, hide parts, explode the assembly,
section it, measure exact distance/angle/edge length, snap to vertices, and
export section profiles as SVG/DXF or measurements as CSV/PDF.

No account, cloud upload, or analytics is required. Models stay on the device.

## Suggested App Store text

### Promotional text

Open STEP assemblies on iPhone and iPad, inspect the product tree, section and
measure exact B-Rep geometry, and export clean SVG/DXF profiles.

### Description (English)

AssemView is a free, open-source STEP viewer built for iPhone and iPad.

- Open STEP/STP assemblies with a nested product tree.
- Hide or isolate parts and animate a one-tap exploded view.
- Section by X/Y/Z plane, picked face, curved B-Rep face, or three points.
- Measure exact B-Rep distance, angle, edge length, face area, radius and
  diameter.
- Snap to vertices, preview edges, and keep measurements as viewport
  annotations with a history list.
- Export section profiles as SVG or DXF with layers, overall dimensions and
  radius/diameter leaders.
- Export measurement history as CSV or a paginated PDF report with a viewport
  snapshot.
- English and Simplified Chinese.

AssemView runs on-device. No account, no upload, no tracking.

### Description (Simplified Chinese)

AssemView 是一款面向 iPhone 和 iPad 的免费开源 STEP 查看器。

- 打开 STEP/STP 装配体，查看嵌套产品结构树。
- 隐藏/隔离零件，一键爆炸视图。
- 支持 X/Y/Z 轴向、拾取面、曲面 B-Rep 面或三点剖切。
- 精确测量 B-Rep 距离、角度、边长、面积、半径和直径。
- 顶点吸附、边预览，测量结果可保留为视口标注和历史记录。
- 剖切轮廓导出 SVG/DXF，包含图层、总尺寸和半径/直径引线。
- 测量历史导出 CSV，或生成包含模型信息、分组/层级 BOM 与装配汇总（材质/体积/重量）、可导入的 BOM 覆盖、逐零件材质覆盖、剖面特征尺寸的几何/名义/GD&T 位置度/轮廓度/直线度/平面度/圆度校验，以及 3D 网格曲面平面度/轮廓度与局部基准坐标系、红绿超差标识；可复用 zlib 压缩报告模板（标题/公司/Logo 文件/子集自定义字体/双 Logo 独立位置与尺寸/标题与页眉颜色/背景图案，支持冲突处理的导入导出）、带签名的 BOM CSV 版本/哈希校验、列映射、剪贴板粘贴与批量表格编辑、测量表格、包围盒/哈希和视口截图的 PDF 检验报告。
- 支持英文和简体中文。

所有处理均在设备本地完成，无需账号、不上传模型、不做跟踪。

### Keywords

STEP, STP, CAD, viewer, assembly, B-Rep, measure, section, DXF, SVG, OCCT,
3D, engineering, 装配, 测量, 剖切

## Privacy

Privacy policy URL (replace with your GitHub Pages URL before submitting):

```text
https://<your-org>.github.io/AssemView/privacy.html
```

The policy source is `docs/PRIVACY.md` and `docs/privacy.html`.

- No data collected.
- No tracking.
- No third-party analytics or advertising SDKs.
- Saved measurement presets can sync through the user's private iCloud key-value store when the app is signed with the iCloud entitlement.
- Models are read from the document picker or bundled samples and cached in
  the app container.
- `PrivacyInfo.xcprivacy` declares no tracking, no collected data and no
  required-reason API access.

Update the App Store privacy answers to "Data Not Collected".

## Export compliance

`ITSAppUsesNonExemptEncryption` is set to `false`. The app uses only system
networking/WebKit primitives and no custom cryptography.

## TestFlight checklist

1. Set `DEVELOPMENT_TEAM` and run `./scripts/archive-ios.sh`.
2. Upload the exported IPA with Xcode Organizer or Transporter.
3. Test on at least one iPhone and one iPad:
   - open `as1_pe_203.stp`;
   - tree, hide/isolate, explode;
   - Smart/Distance/Angle/Edge/Face measurement;
   - vertex and edge snapping;
   - section by axis/face/curved face/three points;
   - SVG/DXF/CSV/PDF share sheets;
   - section feature dimensions, nominal/GD&T frames, datum editing, form/position results and pass/fail colors;
   - 3D surface flatness/profile from the Face Info card and local datum frame;
   - BOM quantity/material export/import as JSON and CSV with signed version/hash validation, column mapping and clipboard paste, plus the BOM Table batch editor;
   - save, rename, export, import (Keep Newest/Replace All/Keep Local), apply, preview and reset report templates;
   - logo file import, dual-logo independent position/size, title/header/background colors, background patterns, built-in/custom font and title-size variants, plus page headers on multi-page PDF reports;
   - English and Simplified Chinese;
   - dark/light system appearance and rotation.
4. Verify the privacy manifest is present in the archive.
5. Add internal testers and collect crash/performance feedback.

## Screenshots

Capture the current set with:

```bash
./scripts/capture-screenshots.sh
```

Files are written to `docs/screenshots/` (iPhone 1320×2868, iPad 2064×2752):

- `en-iphone-measure.png` — edge/angle measurement on iPhone.
- `en-iphone-section.png` — section profile and export card.
- `en-iphone-history.png` — measurement history sheet.
- `en-ipad-tree.png` — iPad sidebar tree + viewport.
- `zh-iphone-measure.png` — Simplified Chinese measurement UI.

## Known limitations before a 1.0

- Per-face materials/textures are not supported (per-face colors are).
- Curved-face sections use a local tangent plane.
- DXF overall W/H dimensions are true R12 DIMENSION entities; feature radius/diameter leaders are LINE/TEXT. SVG dimensions are not associative.
- SVG ellipse/spline loops fall back to polylines.
- No Android build yet.
- No multi-file cache LRU.
