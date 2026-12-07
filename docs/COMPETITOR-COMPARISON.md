# MöbiusCAD vs tegos/cad-3d-viewer 详细对比

> 调研日期：2026-12-04  
> 调研对象：`kothf/step-viewer`（MöbiusCAD）、`tegos/cad-3d-viewer`  
> 调研方式：README、CHANGELOG、package.json、源码、测试目录、GitHub API；两款项目均做了浅克隆，阅读了导入、拾取、测量、爆炸、结构树等关键实现。  
> 版本：MöbiusCAD `1.817.0`（commit `f4cbbfd`）；tegos viewer `0.1.0`（commit `8375654`）。

---

## 0. 一句话结论

| 项目 | 本质 | 强项 | 短板 |
| --- | --- | --- | --- |
| **MöbiusCAD** | 浏览器里的**CAD 工作站**（查看 + 测量 + 剖面 + 建模 + 仿真 + 图纸 + PCB + PDM） | 功能深度、测量 UX、大文件工程化、测试体系 | 体量大、50 MB 内核、自由曲面距离仍是网格、单人维护、英文/俄文 |
| **tegos viewer** | 极简的**STEP 查看器参考实现** | 代码小、结构清晰、导入/拾取/树/爆炸的基本盘正确 | 只有两点测距、无精确 B-Rep、40 MB 装配会 OOM、无取消/搜索/隔离 |
| **AssemView（目标）** | 专注的**评审与沟通工具** | 全 B-Rep 精确测量、英文优先 + 中文、一键动画爆炸、桌面/可嵌入 | 从零开始，需要验证面 ID 映射与大文件性能 |

> 一句话：**MöbiusCAD 是“什么都有”的答案，tegos 是“最小可用”的答案，AssemView 应该做“最专注、最准、最好用”的答案。**

---

## 1. 项目快照

| 维度 | MöbiusCAD | tegos/cad-3d-viewer |
| --- | --- | --- |
| 仓库 | `kothf/step-viewer` | `tegos/cad-3d-viewer` |
| 定位 | STEP/IGES/BREP/Gerber 查看 + 建模 + 仿真 + 图纸 + PDM | 浏览器 STEP/IGES/BREP 查看器 |
| 首次发布 | 2026-10-30 | 2026-05-26 |
| 最近提交 | 2026-12-04 | 2026-12-01 |
| 版本 | `1.817.0`（迭代极快，单日多版） | `0.1.0`（早期） |
| Star / Fork | 1 / 0 | 11 / 1 |
| Open issues | 13 | 2 |
| 代码量（约） | **195,000 行** TS/MJS（src + scripts + tests） | **1,850 行** TS |
| 应用代码许可 | MIT（LICENSE 末尾附第三方说明） | MIT |
| GitHub 许可识别 | `NOASSERTION`（因 LICENSE 追加说明） | `MIT` |
| 技术栈 | TypeScript、Vite、Three.js、three-mesh-bvh、occt-import-js、opencascade.js、jsPDF | TypeScript、Vite、Babylon.js、Comlink、occt-import-js |
| 精确内核 | opencascade.js 2.0 beta（完整版约 **50 MB** WASM） | 无（只有 occt-import-js，约 **7.6 MB**） |
| 渲染 | Three.js | Babylon.js 9 |
| 结构树 | 有，支持过滤、显隐、隔离、颜色/透明度 | 有，支持显隐、点击聚焦 |
| 测量 | 智能测量 + 吸附 + 标注 + CSV/PDF；解析几何精确，自由曲面网格近似 | 仅两点距离，取网格拾取点 |
| 爆炸图 | 按装配层级计算，滑杆 + 单件拖动 | 仅顶层零件径向滑杆 |
| 剖面 | 最多 3 个面、实心封盖、剖面测量、DXF/SVG 导出 | 无 |
| 质量属性 | 体积、质量、面积、质心、包围盒 | 无 |
| 导出 | STEP、STL、OBJ、GLB、PNG、PDF | PNG 截图 |
| 其他格式 | STL/OBJ/3MF、Gerber/Excellon | 仅 STEP/IGES/BREP |
| 国际化 | 英文 / 俄文 | 英文 |
| 离线/PWA | 有 Service Worker、离线缓存、版本更新提示 | 无 PWA，纯静态页 |
| 桌面版 | 无（只做 Web/PWA） | 无 |
| 可嵌入 | 无官方 SDK | 无 |
| 测试 | 单元、冒烟、真人脚本、大量 bench、性能回归 | 少量 Vitest（名称解码、几何空结果、构建校验） |
| 维护模式 | 单人、极高强度、功能面极广 | 单人、低强度、范围克制 |

> Star 数只代表社区曝光，不代表工程质量；这两个项目都还是“作者型项目”，不能按商业产品的维护能力来预期。

---

## 2. 产品定位差异

### 2.1 MöbiusCAD：从查看器长成了 CAD 工作站

README 里的功能已经远超“STEP viewer”：

- STEP AP203/214/242、IGES、BREP；
- STL/OBJ/3MF 网格；
- Gerber RS-274X / X2、Excellon、整包 zip、2D/3D PCB；
- 装配树、显隐、隔离、颜色/透明度；
- 智能测量、吸附、标注、PDF 检验报告；
- 剖面、剖面封盖、剖面测量、DXF/SVG 剖切线导出；
- 质量属性、材料密度、质心；
- 爆炸图、单件拖动；
- 参数化建模：草图、拉伸、旋转、切除、圆角、倒角；
- 工程图、BOM、GD&T；
- 结构/热/流体仿真；
- PDM、版本、文件夹、账户；
- STEP/STL/OBJ/GLB/PDF 导出。

这是一条“浏览器里做完整 CAD”的路线。对 AssemView 的启示不是“照着做”，而是：

> 查看、测量、剖面、爆炸这些“评审动作”已经被验证是高频需求；建模/仿真/PDM 是另一个产品，不该混进 MVP。

### 2.2 tegos：一个干净的“最小查看器”

tegos 的功能列表只有 7 条：

- STEP/IGES/BREP 拖拽打开；
- 逐面拾取；
- 运行时爆炸滑杆；
- 两点距离；
- 装配树显隐 / 点击聚焦；
- 修复 windows-1251 零件名；
- PNG 截图。

它的价值在于**代码可读性**：1,850 行，模块划分清楚，注释解释了“为什么这样做”，非常适合作为导入、树、拾取、爆炸的第一版参考。

### 2.3 AssemView 的生态位

| 需求 | MöbiusCAD | tegos | AssemView 机会 |
| --- | --- | --- | --- |
| 打开就看 | 功能多但 UI 重 | 轻，但能力少 | 3 秒出图 + 极简三栏 |
| 量准 | 解析几何准，自由曲面网格 | 网格两点 | **任意实体 B-Rep 最短距离** |
| 看懂结构 | 树 + 过滤 + 隔离 | 树 + 显隐 | 树 + 三态 + 幽灵 + 搜索 |
| 讲清装配 | 层级爆炸 + 滑杆 | 顶层径向滑杆 | **一键动画 + 5 种模式 + 滑杆** |
| 中文用户 | 无 | 无 | **英文优先 + 中文支持** |
| 桌面/嵌入 | 无 | 无 | **Tauri + Web Component** |
| 轻量 | 50 MB 内核 | 7.6 MB | 7.6 MB 先出图，精确内核按需 |

---

## 3. 功能矩阵

图例：✅ 完整支持；⚠️ 部分/有限；❌ 不支持；🎯 AssemView 计划。

| 功能 | MöbiusCAD | tegos | AssemView（目标） |
| --- | --- | --- | --- |
| STEP AP203/214/242 | ✅ | ✅ | 🎯 |
| IGES / BREP | ✅ | ✅ | 🎯 V1 |
| STL / OBJ / 3MF | ✅ | ❌ | 🎯 P2 |
| Gerber / PCB | ✅ | ❌ | ❌（非目标） |
| 装配结构树 | ✅ | ✅ | 🎯 |
| 树搜索 / 过滤 | ✅（名称、`size>`、`vol<`） | ❌ | 🎯 |
| 显隐 / 三态 | ✅ | ✅（checkbox） | 🎯 |
| 隔离 / 全部显示 | ✅ | ❌ | 🎯 |
| 颜色 / 透明度 | ✅ | ❌（仅原色） | 🎯 V1 |
| 面级隐藏 | ❌ | ❌ | 🎯 P2 |
| 两点距离 | ✅ | ✅ | 🎯 |
| 最短距离（点/边/面） | ⚠️ 网格 BVH + 解析特例 | ❌ | 🎯 B-Rep |
| 边长 / 弧长 | ✅ 精确 | ❌ | 🎯 |
| 半径 / 直径 | ✅ 解析 | ❌ | 🎯 |
| 角度 | ✅ 解析 | ❌ | 🎯 |
| 包围盒 | ✅ 精确 | ⚠️ 网格 | 🎯 |
| 体积 / 面积 / 质心 | ✅ | ❌ | 🎯 V1 |
| 吸附（顶点/中点/圆心/面心） | ✅ 很完整 | ❌ | 🎯 |
| 3D 尺寸线 / 标注 | ✅ | ✅ 简单 | 🎯 |
| 标注固定 / 按文件保存 | ✅ | ❌ | 🎯 |
| 测量 CSV / PDF 报告 | ✅ | ❌ | 🎯 V1 |
| 剖面 / 封盖 | ✅ 3 面 | ❌ | 🎯 V1 |
| 剖面测量 | ✅ | ❌ | 🎯 V1 |
| 爆炸图 | ✅ 层级 + 滑杆 + 拖动 | ⚠️ 顶层径向 + 滑杆 | 🎯 5 模式 |
| 爆炸动画（一键） | ❌（滑杆直接设值） | ❌（滑杆直接设值） | 🎯 **差异化** |
| 单零件文件爆炸提示 | ⚠️ 未明确 | ✅ 禁用滑杆 | 🎯 |
| 显示模式 | ✅ 着色+边、着色、线框、隐藏线、X-Ray | ⚠️ 基础着色 | 🎯 4 种 |
| 视图立方 / 标准视图 | ✅ 26 视角 | ❌ | 🎯 |
| 正交 / 透视 | ✅ | ❌ | 🎯 |
| 截图 | ✅ 2–4× | ✅ | 🎯 |
| STEP / STL / GLB 导出 | ✅ | ❌ | 🎯 P2（GLB） |
| 质量属性 / 材料 | ✅ | ❌ | 🎯 V1 |
| 建模 / 草图 / 工程图 | ✅ | ❌ | ❌（非目标） |
| 结构/热/流体仿真 | ✅ | ❌ | ❌（非目标） |
| PDM | ✅ | ❌ | ❌（非目标） |
| 中文界面 | ❌（EN/RU） | ❌（EN） | 🎯 |
| 离线 / PWA | ✅ | ❌ | 🎯 |
| 桌面安装包 | ❌ | ❌ | 🎯 Tauri |
| 嵌入第三方系统 | ❌ | ❌ | 🎯 Web Component |
| 公开测试 / 基准 | ✅ 很完整 | ⚠️ 少量 | 🎯 目标完整 |

---

## 4. 架构对比

### 4.1 MöbiusCAD：双内核 + 精确值回填

```text
STEP 文件
  ├─ occt-import-js（7.6 MB）→ 结构树 + 三角网格 + 面范围/颜色 → 首屏
  └─ opencascade.js（~50 MB）→ 后台读同一文件 → 体积/面积/边长/半径/曲面类型
                                   ↓
                           PartData 精确字段回填
                                   ↓
                     测量、质量属性、剖面、导出使用精确值
```

关键实现（来自源码）：

- **首屏与精确分离**：`occt-import-js` 先出网格；完整 OCCT 在后台启动，状态栏显示 `Exact geometry: loading… / ready / partial / error`。
- **精确值回填**：`kernel/client.ts` 把网格面的“探针”发给内核，内核匹配 B-Rep 面/边，返回 `PartPatch`，`applyPatch` 写回 `PartData`。这样 UI 层不用切换数据源，测量中的解析量、质量属性、剖面、导出直接使用精确字段。
- **磁盘缓存**：按“文件 + 网格质量”做 key，把精确 patch 存起来；再次打开时先读缓存，B-Rep 等到真正需要（STEP 导出、工程图）再懒加载。
- **Worker 生命周期**：完整内核约 50 MB，初始化 3–5 秒；worker 堆超过 1 GB 就在下一次打开时回收；保留“备用 worker”，用空间换打开速度。
- **多核拆分**：8 MB 以上 STEP 按实体切成最多 4 份并行读取，再按原顺序合并，保证树、名称、颜色、精确值匹配。官方数据：108 MB / 2000 零件从 81–98 秒降到 38 秒。
- **内存治理**：大文件关闭后重启持有大内存的 worker；文档记录了“21 MB / 2500 孔板把内存推到 2 GB 以上”的案例。
- **PWA**：Service Worker 离线缓存、版本更新提示、旧标签页兼容。

**测量实现的重要细节：**

- 面的面积、边的长度、半径、曲面类型、曲率来自 B-Rep（`BRepGProp`、`BRepAdaptor_*`），是精确的。
- 但“最短距离”主路径是 **three-mesh-bvh**：
  - 面-面：`closestPointToGeometry`；
  - 边-边：线段-线段最近距离；
  - 边-面：BVH 逐段查询；
  - 平行平面：用解析平面间距修正。
- 点到面等少数路径会调用 `BRepExtrema_DistShapeShape` 做投影/求距，但没有把“任意两实体最短距离”整体交给 B-Rep。
- README 也明确写了：**自由曲面之间的距离按网格测量，平面/圆柱/圆/直线是精确的。**

这不是“做不到”，而是“性能与复杂度的取舍”：B-Rep 任意面-面最短距离在复杂自由曲面上可能很慢，且需要处理大量退化情况。MöbiusCAD 选择了“先保证交互流畅，再对解析几何修正”。

### 4.2 tegos：单内核 + 最小闭环

```text
File.arrayBuffer
  → Comlink → classic worker（importScripts）
  → occt-import-js ReadStepFile
  → JSON { root, meshes }
  → Babylon TransformNode 树 + 每面一个 SubMesh
  → 渲染 / 拾取 / 两点测距 / 顶层爆炸
```

关键实现：

- **经典 Worker + `importScripts`**：避开 Vite 对 UMD/ESM worker 的兼容问题；`locateFile` 显式传 WASM 路径。
- **不需要 COOP/COEP**：单线程 Emscripten 构建，部署简单。
- **逐面 SubMesh**：每个 B-Rep 面对应一个 Babylon `SubMesh`，`PickingInfo.subMeshId` 直接索引 `FaceRef`，面拾取非常直接。
- **顶点色高亮**：悬停/选中直接把颜色写进顶点色缓冲，不额外建高亮网格。
- **变换已烘焙**：OCCT 在三角化时把实例变换写进顶点，节点树只用于 UI 和爆炸，没有独立 transform。
- **爆炸**：只移动顶层子节点，沿“装配中心 → 子节点中心”方向，滑杆直接设值，无动画。
- **测量**：`pick.pickedPoint` 就是三角形上的点，两点欧氏距离，`toFixed(2)` 显示；没有吸附、没有 B-Rep 投影。
- **工程细节**：`decode-names.ts` 修复 windows-1251 名称；`geometry-check.ts` 检测“OCCT 报 success 但所有网格为空”的 OOM 情况；`verify-dist.mjs` 校验 WASM 资源真的进了构建产物。

### 4.3 架构对比表

| 维度 | MöbiusCAD | tegos |
| --- | --- | --- |
| 内核数量 | 2（导入 + 精确） | 1（导入） |
| 首屏 | 7.6 MB 导入器先出图 | 7.6 MB 导入器，懒加载 |
| 精确能力 | 体积/面积/长度/半径/曲面类型；部分距离 | 无 |
| 数据流 | 网格 + `PartPatch` 回填 | JSON → Babylon 网格 |
| 拾取 | Three.js + BVH + 面范围 | Babylon SubMesh |
| 大文件 | 多核拆分、缓存、worker 回收 | 单线程、90 MB 上限、无取消 |
| 测试 | 单元 + 冒烟 + 真人 + bench | 少量单元 + 构建校验 |
| 代码规模 | 195k 行 | 1.8k 行 |
| 可读性 | 高但面积太大 | 很高，适合学习 |
| 可维护性 | 单人 + 极高迭代，风险高 | 单人 + 低迭代，风险可控 |

---

## 5. 测量能力深度对比

### 5.1 测量类型

| 测量 | MöbiusCAD | tegos | AssemView 目标 |
| --- | --- | --- | --- |
| 两点距离（含 ΔX/ΔY/ΔZ） | ✅ 拾取点/吸附点 | ✅ 网格点 | 🎯 吸附点 + 曲面投影 |
| 点到边/面最短距离 | ⚠️ 网格 BVH | ❌ | 🎯 `BRepExtrema` |
| 边到边最短距离 | ⚠️ 线段近似 | ❌ | 🎯 `BRepExtrema` |
| 面到面最短距离 | ⚠️ 网格 + 平行平面解析修正 | ❌ | 🎯 `BRepExtrema` |
| 边长/弧长 | ✅ B-Rep | ❌ | 🎯 |
| 半径/直径 | ✅ 解析 | ❌ | 🎯 |
| 两平面/两边夹角 | ✅ 解析 | ❌ | 🎯 |
| 孔距/轴线距离 | ✅ 中心/轴线 | ❌ | 🎯 V1 |
| 包围盒 | ✅ 精确 | ⚠️ 网格 | 🎯 |
| 体积/面积/质心 | ✅ | ❌ | 🎯 V1 |
| 自由曲面距离 | ❌ 网格 | ❌ | 🎯 数值精确 |
| 吸附 | ✅ 顶点/中点/圆心/面心等 | ❌ | 🎯 |
| 测量标注 | ✅ 固定 + 报告 | ✅ 单次 | 🎯 |
| 单位切换 | ✅ | ⚠️ 仅导入单位 | 🎯 |

### 5.2 为什么“自由曲面精确距离”值得做

MöbiusCAD 的 README 把这条写成限制：

> Distances between curved freeform faces are measured on the tessellation (choose Fine mesh for tighter results). Planes, cylinders, circles and lines are exact.

这恰好是 AssemView 可以建立技术差异化的地方：

- 工程上经常要量“两个曲面之间的最小间隙”“叶轮叶片到壳体”的距离；
- 网格近似会随弦高变化，用户无法判断结果是否可信；
- `BRepExtrema_DistShapeShape` 直接在 B-Rep 上求数值最小值，结果与网格质量无关；
- 代价是复杂自由曲面可能耗时数百毫秒甚至更久，需要异步 + 进度 + 可取消。

### 5.3 推荐的测量 UX：先快后准

从 MöbiusCAD 学到的关键一点：**不要让用户等精确内核才看到结果。**

```text
用户点两个实体
  → 立即用网格 BVH 给出近似值（< 50 ms）
  → 结果卡片显示 “≈ 12.34 mm · 计算精确值…”
  → 后台 B-Rep 计算完成
  → 卡片更新为 “12.337 mm · exact”，并显示最近点
  → 若精确值与近似值差异 > 网格弦高，提示“网格近似偏差较大”
```

这样既保留交互流畅，又能在工程上给出可信值。AssemView 的方案里应把这个写进 MVP，而不是等 V1。

---

## 6. 大文件与性能

| 维度 | MöbiusCAD | tegos | AssemView 目标 |
| --- | --- | --- | --- |
| 导入器 WASM | 7.6 MB | 7.6 MB | 7.6 MB |
| 精确内核 | ~50 MB，后台加载 | 无 | 按需加载（30–50 MB） |
| 50 MB 装配 | 可打开；108 MB/2000 件 38 s | 40 MB/2873 件 OOM | 50 MB/2000 件 ≤ 20 s |
| 多核解析 | ✅ 最多 4 份并行 | ❌ | V1.1 |
| 取消 | ✅ terminate worker | ❌ | 🎯 |
| 内存回收 | ✅ 1 GB 阈值回收 worker | ❌ | 🎯 |
| 磁盘缓存 | ✅ 精确 patch + 构建缓存 | ❌ | 🎯 V1 |
| OOM 检测 | ✅ 有状态/错误处理 | ✅ 空网格检测 | 🎯 |
| 边线降级 | ✅ 多种显示模式 | ⚠️ 基础 | 🎯 |
| PWA 离线 | ✅ | ❌ | 🎯 |

**MöbiusCAD 最值得抄的工程点：**

1. **“精确 pass”状态机**：`off / loading / ready / partial / error`，UI 明确告诉用户当前数字来自网格还是 B-Rep。
2. **缓存 key = 文件 + 网格质量**：换质量参数不会命中错误缓存。
3. **worker 堆阈值回收**：WASM 内存不会自动归还，必须在合适的时机 `terminate()`。
4. **多核拆分后按原顺序合并**：保证树、名称、颜色、面 ID 与单次读取一致。
5. **关闭大文件后重启 worker**：比试图 `malloc_trim` 现实得多。

**tegos 最值得抄的工程点：**

1. **空网格检测**：OCCT 在 OOM 时仍可能返回 `success: true`，必须检查三角形总数并给出人话错误。
2. **构建产物校验**：`verify-dist.mjs` 确保 WASM 没被 bundler 丢掉。
3. **经典 worker + `importScripts`**：少踩 Vite/UMD 的坑。
4. **`locateFile` 显式路径**：不要让 Emscripten 猜。
5. **名称解码**：老 STEP 文件的 windows-1251 乱码是真实问题。

---

## 7. UX / UI 对比

### 7.1 MöbiusCAD

- 专业工程软件布局：顶部菜单/工具条、左侧模型树、右侧属性/测量、底部状态栏；
- 快捷键密集（D/M/R/C/L/A/N/B 等），有 F1 帮助、首次使用提示；
- 测量结果卡片带“Pin”，可固定、导出 CSV/PDF；
- 剖面有拖拽 gizmo、数值输入、剖切封盖；
- 语言：英/俄，`?lang=ru`；
- 信息密度高，第一次使用需要学习；对“只想看一眼”的用户偏重。

### 7.2 tegos

- 单侧栏：品牌、拖拽区、截图/测量/爆炸、装配树、选中信息；
- 极简，打开即用；
- 树用原生 `<details>`，键盘可达，带 aria-label；
- 选中面用顶点色高亮，信息面板显示面/零件；
- 没有搜索、隔离、主题、单位切换、快捷键体系。

### 7.3 AssemView 的 UX 机会

| 机会 | 具体做法 |
| --- | --- |
| 中文术语本地化 | 英文优先，中文用国内工程习惯（“爆炸图”“剖切”“隔离”“包围盒”），不是机翻 |
| 3 秒出图 | 导入器先渲染，精确内核后台准备，不阻塞 |
| 一键爆炸 | 600 ms 动画 + 5 种模式 + 滑杆，比两个竞品的“直接设值”更好讲 |
| 测量可信 | exact/approx 徽标 + 近似值先出 + 精确值回填 |
| 不迷路 | 结构树搜索、三态显隐、隔离、幽灵模式 |
| 评审输出 | 截图带标注、测量卡片可复制、V1 报告 |
| 轻量 | 不像 MöbiusCAD 那样把建模/仿真/PCB 塞进首屏 |

---

## 8. 代码质量与维护风险

### 8.1 MöbiusCAD

优点：

- 真实解决了大量工程细节：worker 回收、缓存、OOM、多核拆分、PWA 更新、旧标签页；
- 测试和 bench 很多，CHANGELOG 记录到“为什么”和性能数字；
- 模块划分到 `viewer / kernel / tools / asm / model / drawing / sim / flow / gerber`，不是全部堆在一个文件；
- 版本号已到 `1.817.0`，单日多版，说明功能落地速度极快。

风险：

- **195k 行、单人维护**： bus factor = 1；任何核心模块出问题都只能等作者；
- **功能面过宽**：查看器 + 建模 + 仿真 + PCB + PDM，回归成本极高；
- **50 MB 内核 + 首屏精确 pass**：低端设备/弱网体验压力大；
- **版本号飞涨**：单日多版，API/行为稳定性需要观察；
- **UI 密度高**：对新用户不友好；
- **英文/俄文**：中文用户有门槛；
- **GitHub 许可识别为 Other**：虽然代码是 MIT，但 LICENSE 追加了第三方说明，企业法务可能会多问一句。

### 8.2 tegos

优点：

- 1,850 行，读一下午能理解全部；
- 注释解释“为什么”，不是只写“做什么”；
- 关键坑都有记录：worker、locateFile、UMD、空网格、windows-1251、SubMesh 拾取；
- 代码风格一致，类型清晰；
- 构建校验、少量单测、Dependabot。

风险：

- 功能太薄，无法直接满足“精确测量 + 结构树 + 隐藏 + 爆炸”的完整产品目标；
- 40 MB 装配 OOM 是硬限制；
- 无取消、无搜索、无隔离、无精确值；
- 测试覆盖薄，主要靠手工浏览器验证；
- 单人、低活跃，长期维护不确定。

### 8.3 对 AssemView 的启示

- **代码规模控制在 2–3 万行**，不要走 MöbiusCAD 的“全能”路线；
- **核心链路必须有测试**：导入、面映射、测量黄金值、爆炸偏移、显隐三态；
- **性能基准进 CI**：至少记录导入耗时、内存、帧率；
- **错误信息说人话**：OOM、空网格、破面、单位异常都要有专门文案；
- **保持单核可读性**：每个模块只做一件事，避免 4,000 行 `main.ts`。

---

## 9. 许可与合规

| 项 | MöbiusCAD | tegos | 建议 |
| --- | --- | --- | --- |
| 应用代码 | MIT | MIT | AssemView 用 GPL-3.0-only |
| OCCT | LGPL-2.1 + exception | 同左 | 动态加载 WASM，保留许可 |
| occt-import-js | LGPL-2.1 | 同左 | 单独目录 + LICENSE |
| opencascade.js | LGPL-2.1 | 未使用 | 单独目录 + LICENSE |
| 第三方清单 | `THIRD-PARTY-LICENSES.txt` + `credits.json` | `ATTRIBUTION.md` + license 文件 | 两者都学 |
| GitHub 识别 | `NOASSERTION`（LICENSE 追加说明） | `MIT` | AssemView 使用标准 GPL-3.0-only 文本，第三方说明放单独文件 |

**关键结论：**

- 两款项目都采用“**应用 MIT + OCCT 作为独立 WASM 动态加载 + 随包附许可证**”的模式，这是可行且被实践验证的；
- AssemView 采用标准 GPL-3.0-only 文本，以禁止闭源分叉分发；第三方许可放 `THIRD-PARTY-NOTICES.md`，避免污染主许可证文本；
- 如果未来要做闭源静态链接或上架限制严格的商店，再考虑 OCCT 商业许可。

---

## 10. 借鉴清单

### 10.1 直接采用（P0）

| 来源 | 做法 | 用在哪 |
| --- | --- | --- |
| tegos | 经典 Worker + `importScripts` + `locateFile` | 导入 Worker |
| tegos | 每面一个 SubMesh / 面区间拾取 | 面选择 |
| tegos | `geometry-check` 空网格检测 | OOM 错误处理 |
| tegos | windows-1251 名称解码 | 老 STEP 兼容 |
| tegos | 构建后校验 WASM 资源 | CI |
| MöbiusCAD | `Exact geometry: loading/ready/partial/error` 状态 | 状态栏 |
| MöbiusCAD | 精确值回填到 `PartData` | 测量/属性 |
| MöbiusCAD | 近似值先出、精确值后到 | 测量 UX |

### 10.2 第二阶段（V1）

| 来源 | 做法 | 价值 |
| --- | --- | --- |
| MöbiusCAD | 精确 patch 磁盘缓存 | 二次打开快 |
| MöbiusCAD | worker 堆阈值回收 | 大文件不炸 |
| MöbiusCAD | 多核 STEP 拆分合并 | 100 MB 级文件 |
| MöbiusCAD | PWA 离线 + 版本提示 | 现场/断网 |
| MöbiusCAD | 测量固定 + CSV/PDF | 评审输出 |
| MöbiusCAD | 剖面封盖 + 剖面测量 | 内部结构 |
| tegos | 无障碍树（button、aria-label） | 可访问性 |

### 10.3 不要照抄

- ❌ 建模 / 草图 / 工程图 / 仿真 / PCB / PDM：范围爆炸，单人维护不了；
- ❌ 50 MB 内核默认全量加载：首屏太重；
- ❌ 4,000 行 `main.ts` 式单体：难测试、难协作；
- ❌ 只做顶层爆炸：多级装配讲不清；
- ❌ 只做网格测距：工程用户不信任；
- ❌ 无取消、无进度、无 OOM 提示：大文件体验灾难；
- ❌ 单日多版的版本节奏：对外发布应稳定、可预期。

---

## 11. 对 AssemView 方案的修订建议

结合这次对比，建议在 `docs/PLAN.md` 基础上补 6 条：

1. **测量改为“两段式”**：网格近似立即返回 + B-Rep 精确值异步回填；结果卡片显示 `≈` / `exact`。
2. **增加“精确 pass”状态机**：`off / loading / ready / partial / error`，状态栏可见；精确内核按需启动，不阻塞首屏。
3. **OOM 防御**：导入后检查三角形总数；空网格给出明确错误；worker 堆超阈值回收；支持取消。
4. **V1 增加精确结果缓存**：文件指纹 + 网格质量作为 key，二次打开直接回填。
5. **V1.1 评估多核拆分**：8 MB 以上文件按实体拆分并行读取，按原顺序合并；这是 100 MB 级装配的关键。
6. **测试语料补两个真实极端案例**：40 MB / 2873 件（tegos OOM 案例）、108 MB / 2000 件（MöbiusCAD 拆分案例）。

同时保留 AssemView 的三个差异化：

- **全 B-Rep 精确距离**（MöbiusCAD 没做，tegos 做不到）；
- **一键动画爆炸 + 5 模式**（两者都只有滑杆）；
- **英文优先 + 中文支持 + 桌面/可嵌入**（两者都没有）。

---

## 12. 结论：怎么选，怎么打

### 如果用户要“一个软件全搞定”

选 **MöbiusCAD**。它已经覆盖查看、测量、剖面、质量属性、建模、仿真、PCB、PDM，且 MIT、可离线。代价是学习成本、50 MB 内核、英文/俄文界面和单人维护风险。

### 如果用户要“看个 STEP，量两点，炸开看看”

选 **tegos**。它轻、干净、部署简单，适合作为内部小工具或代码参考。代价是精度和规模都有限。

### AssemView 应该怎么打

不要比“功能数量”，比“评审动作的完成度”：

| 维度 | AssemView 的打法 |
| --- | --- |
| 精度 | 任意实体 B-Rep 最短距离 + 拾取点投影 + exact/approx 标识 |
| 速度 | 7.6 MB 先出图，精确内核后台；50 MB/2000 件 ≤ 20 s |
| 结构 | 树 + 搜索 + 三态 + 隔离 + 幽灵 |
| 爆炸 | 一键动画 + 径向/X/Y/Z/层级 + 滑杆 + 单件拖动（V1） |
| 语言 | 英文优先，简体中文术语本地化 |
| 形态 | Web/PWA + Tauri 桌面 + Web Component 嵌入 |
| 范围 | 只做“看、量、藏、炸、截图、报告”，不做建模/仿真 |

**最大竞争风险**：MöbiusCAD 迭代速度极快，理论上可以在几周内补上“动画爆炸/中文/精确距离”。因此 AssemView 的护城河不能只是功能，而要是：

1. **更专注的 UX**（打开即用、3 步学会）；
2. **中文工程语境**（术语、帮助、报告）；
3. **可嵌入/可集成**（PLM、MES、官网）；
4. **稳定的性能与质量**（大文件、错误处理、测试）；
5. **社区与文档**（示例、教程、开放 roadmap）。

---

## 附录：调研来源

### MöbiusCAD

- README：功能、限制、技术栈、许可
- `package.json`：`three@0.170`、`three-mesh-bvh@0.8`、`occt-import-js@0.0.23`、`opencascade.js@2.0.0-beta`
- `src/kernel/client.ts`：双内核、精确 patch、缓存、worker 回收
- `src/kernel/model.ts`：`BRepGProp`、`BRepAdaptor_*`、`BRepExtrema` 使用
- `src/tools/measure.ts`：网格 BVH 最短距离、平行平面解析修正、智能测量
- `src/viewer/Viewer.ts`：层级爆炸向量、`setExplode`
- `src/main.ts`：爆炸滑杆、UI 绑定
- `CHANGELOG.md`：1.806 缓存/内存、1.811 多核拆分、1.817 功能演进
- `docs/`：FRS、仿真 spike、图纸 handover
- `tests/`：unit、human、smoke；`bench/`：大量性能基准
- GitHub API：stars/forks/issues/版本/许可识别

### tegos

- README：功能、限制、实现笔记、许可
- `package.json`：`@babylonjs/core@9`、`comlink`、`occt-import-js@0.0.23`
- `src/builder.ts`：TransformNode 树、每面 SubMesh、顶点色
- `src/features/picking.ts`：SubMesh 拾取、颜色高亮
- `src/features/measure.ts`：`pickedPoint` 两点距离
- `src/features/explode.ts`：顶层径向偏移
- `src/features/tree.ts`：原生 details 树、显隐、聚焦
- `src/loader.worker.ts`：经典 worker、`importScripts`、`locateFile`
- `src/utils/geometry-check.ts`：空网格检测
- `src/utils/decode-names.ts`：windows-1251
- `tools/verify-dist.mjs`：WASM 资源校验
- GitHub API：stars/forks/issues/版本

> 说明：以上数据来自 2026-12-04 的公开仓库与源码；项目迭代很快，具体功能与数字可能随版本变化。Star/Fork/Issue 数只反映调研时点。
