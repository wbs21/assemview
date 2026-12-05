import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import { CSS2DObject, CSS2DRenderer } from 'three/addons/renderers/CSS2DRenderer.js';
import './style.css';

const injectedLocale = (window as unknown as { __ASSEMVIEW_LOCALE__?: string }).__ASSEMVIEW_LOCALE__;
const locale = String(injectedLocale ?? navigator.language ?? 'en');
const isChinese = locale.toLowerCase().startsWith('zh');
const text = (en: string, zh: string): string => (isChinese ? zh : en);

const T = {
  demoAssembly: text('Demo Assembly', '示例装配'),
  frame: text('Frame', '机架'),
  drive: text('Drive', '传动组'),
  brackets: text('Brackets', '支架组'),
  basePlate: text('Base Plate', '底板'),
  topPlate: text('Top Plate', '顶板'),
  shaft: text('Shaft', '主轴'),
  bearing: text('Bearing Housing', '轴承座'),
  pulley: text('Pulley', '带轮'),
  bracketLeft: text('Left Bracket', '左支架'),
  bracketRight: text('Right Bracket', '右支架'),
  post: (index: number) => text(`Post ${index}`, `立柱 ${index}`),
  hint: text('Drag to orbit · Pinch to zoom', '单指旋转 · 双指缩放/平移'),
  measureHint: text('Tap two points to measure', '点选两个点测量距离'),
  edgeHint: text('Tap an edge to measure its length', '点选一条边测量长度'),
  faceHint: text('Tap a face to inspect', '点选一个面查看信息'),
  angleHint: text('Tap two faces or edges to measure the angle', '点选两个面或边测量夹角'),
  vertexSnap: text('Vertex', '顶点'),
  edgeSnap: text('Edge', '边'),
  pickSecond: text('Pick the second point', '选择第二个点'),
  meshNote: text(
    'Mesh distance · exact value after the native kernel is connected',
    '网格距离（精确值将在原生内核接入后显示）',
  ),
  demoLoaded: text('Demo assembly loaded', '示例装配已加载'),
  modeShadedEdges: text('Shaded + Edges', '着色 + 边线'),
  modeWireframe: text('Wireframe', '线框'),
};

document.documentElement.lang = isChinese ? 'zh-Hans' : 'en';

type NodeKind = 'assembly' | 'part';

interface TreeNode {
  id: string;
  name: string;
  kind: NodeKind;
  children?: TreeNode[];
}

interface PartRecord {
  id: string;
  name: string;
  group: THREE.Group;
  meshes: THREE.Mesh[];
  edges: THREE.LineSegments[];
  edgePoints: Map<number, THREE.Vector3[]>;
  snapPoints: THREE.Vector3[];
  home: THREE.Vector3;
  center: THREE.Vector3;
  direction: THREE.Vector3;
  explodeScale: number;
}

function materialsOf(mesh: THREE.Mesh): THREE.MeshStandardMaterial[] {
  const material = mesh.material;
  return (Array.isArray(material) ? material : [material]) as THREE.MeshStandardMaterial[];
}

const app = document.querySelector<HTMLDivElement>('#app');
if (!app) throw new Error('missing #app');

const scene = new THREE.Scene();
scene.background = new THREE.Color(0x0b0e13);

const camera = new THREE.PerspectiveCamera(42, 1, 0.1, 5_000_000);
camera.position.set(260, 210, 300);

const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: false });
renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.05;
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.localClippingEnabled = true;
app.appendChild(renderer.domElement);

const labelRenderer = new CSS2DRenderer();
labelRenderer.domElement.style.position = 'absolute';
labelRenderer.domElement.style.inset = '0';
labelRenderer.domElement.style.pointerEvents = 'none';
app.appendChild(labelRenderer.domElement);

const hud = document.createElement('div');
hud.className = 'hud';
hud.innerHTML = `
  <div class="hint" id="hint">${T.hint}</div>
  <div class="crosshair" id="crosshair"></div>
  <div class="mode-toast" id="toast"></div>
  <div class="snap-type" id="snapType"></div>
`;
app.appendChild(hud);

const hintEl = hud.querySelector<HTMLElement>('#hint')!;
const crosshairEl = hud.querySelector<HTMLElement>('#crosshair')!;
const toastEl = hud.querySelector<HTMLElement>('#toast')!;
const snapTypeEl = hud.querySelector<HTMLElement>('#snapType')!;

const controls = new OrbitControls(camera, renderer.domElement);
controls.enableDamping = true;
controls.dampingFactor = 0.08;
controls.target.set(0, 28, 0);
controls.minDistance = 0.5;
controls.maxDistance = 5_000_000;
controls.maxPolarAngle = Math.PI * 0.98;
controls.update();

scene.add(new THREE.HemisphereLight(0xbfd4ff, 0x20242c, 1.35));

const keyLight = new THREE.DirectionalLight(0xfff2df, 2.7);
keyLight.position.set(280, 420, 260);
keyLight.castShadow = true;
keyLight.shadow.mapSize.set(2048, 2048);
keyLight.shadow.camera.near = 1;
keyLight.shadow.camera.far = 1600;
keyLight.shadow.camera.left = -420;
keyLight.shadow.camera.right = 420;
keyLight.shadow.camera.top = 420;
keyLight.shadow.camera.bottom = -420;
keyLight.shadow.bias = -0.0004;
scene.add(keyLight);

const fillLight = new THREE.DirectionalLight(0x7fa6ff, 0.75);
fillLight.position.set(-260, 140, -200);
scene.add(fillLight);

const rimLight = new THREE.DirectionalLight(0xff9a5a, 0.9);
rimLight.position.set(-120, 260, 320);
scene.add(rimLight);

const grid = new THREE.GridHelper(900, 45, 0x2a3442, 0x171d26);
grid.position.y = -8.5;
(scene as THREE.Scene).add(grid);

const root = new THREE.Group();
root.name = 'AssemView Demo Assembly';
scene.add(root);

const partMap = new Map<string, PartRecord>();
const allParts: PartRecord[] = [];
let modelDiagonal = 1;

type SectionAxis = 'x' | 'y' | 'z';
const sectionState: {
  enabled: boolean;
  axis: SectionAxis;
  offset: number;
  flipped: boolean;
} = {
  enabled: false,
  axis: 'x',
  offset: 0.5,
  flipped: false,
};
const sectionBox = new THREE.Box3();
const sectionPlane = new THREE.Plane(new THREE.Vector3(1, 0, 0), 0);
let sectionHelper: THREE.PlaneHelper | null = null;
function addPart(
  id: string,
  name: string,
  geometry: THREE.BufferGeometry,
  color: number,
  position: THREE.Vector3,
  rotation?: THREE.Euler,
): PartRecord {
  const group = new THREE.Group();
  group.name = name;
  group.position.copy(position);
  if (rotation) group.rotation.copy(rotation);

  const material = new THREE.MeshStandardMaterial({
    color,
    metalness: 0.22,
    roughness: 0.52,
    envMapIntensity: 0.7,
  });
  const mesh = new THREE.Mesh(geometry, material);
  mesh.castShadow = true;
  mesh.receiveShadow = true;
  mesh.userData.partId = id;
  group.add(mesh);

  const edgeGeometry = new THREE.EdgesGeometry(geometry, 32);
  const edge = new THREE.LineSegments(
    edgeGeometry,
    new THREE.LineBasicMaterial({
      color: 0x05070a,
      transparent: true,
      opacity: 0.62,
      depthWrite: false,
    }),
  );
  edge.userData.isEdge = true;
  group.add(edge);

  root.add(group);

  const record: PartRecord = {
    id,
    name,
    group,
    meshes: [mesh],
    edges: [edge],
    edgePoints: new Map(),
    snapPoints: [],
    home: group.position.clone(),
    center: new THREE.Vector3(),
    direction: new THREE.Vector3(0, 1, 0),
    explodeScale: 0,
  };
  partMap.set(id, record);
  allParts.push(record);
  return record;
}

// --- Demo assembly -------------------------------------------------------

const steel = 0x727d8c;
const darkSteel = 0x4b5563;
const brass = 0xc7a15a;
const orange = 0xd9793a;
const blue = 0x4f8fa8;

addPart('base-plate', T.basePlate, new THREE.BoxGeometry(190, 8, 120), steel, new THREE.Vector3(0, -4, 0));

const postPositions: Array<[number, number]> = [
  [-78, -46],
  [78, -46],
  [-78, 46],
  [78, 46],
];
postPositions.forEach(([x, z], index) => {
  addPart(
    `post-${index + 1}`,
    T.post(index + 1),
    new THREE.BoxGeometry(10, 60, 10),
    darkSteel,
    new THREE.Vector3(x, 26, z),
  );
});

addPart('top-plate', T.topPlate, new THREE.BoxGeometry(190, 8, 120), steel, new THREE.Vector3(0, 60, 0));

addPart(
  'shaft',
  T.shaft,
  new THREE.CylinderGeometry(7, 7, 184, 36),
  brass,
  new THREE.Vector3(0, 26, 0),
  new THREE.Euler(0, 0, Math.PI / 2),
);

addPart(
  'bearing',
  T.bearing,
  new THREE.CylinderGeometry(23, 23, 30, 36),
  orange,
  new THREE.Vector3(0, 26, 0),
  new THREE.Euler(Math.PI / 2, 0, 0),
);

addPart('bracket-left', T.bracketLeft, new THREE.BoxGeometry(26, 26, 58), blue, new THREE.Vector3(0, 26, -42));
addPart('bracket-right', T.bracketRight, new THREE.BoxGeometry(26, 26, 58), blue, new THREE.Vector3(0, 26, 42));

addPart(
  'pulley',
  T.pulley,
  new THREE.CylinderGeometry(27, 27, 14, 40),
  darkSteel,
  new THREE.Vector3(66, 26, 0),
  new THREE.Euler(0, 0, Math.PI / 2),
);

const demoTree: TreeNode = {
  id: 'demo-root',
  name: T.demoAssembly,
  kind: 'assembly',
  children: [
    {
      id: 'frame',
      name: T.frame,
      kind: 'assembly',
      children: [
        { id: 'base-plate', name: T.basePlate, kind: 'part' },
        { id: 'post-1', name: T.post(1), kind: 'part' },
        { id: 'post-2', name: T.post(2), kind: 'part' },
        { id: 'post-3', name: T.post(3), kind: 'part' },
        { id: 'post-4', name: T.post(4), kind: 'part' },
        { id: 'top-plate', name: T.topPlate, kind: 'part' },
      ],
    },
    {
      id: 'drive',
      name: T.drive,
      kind: 'assembly',
      children: [
        { id: 'shaft', name: T.shaft, kind: 'part' },
        { id: 'bearing', name: T.bearing, kind: 'part' },
        { id: 'pulley', name: T.pulley, kind: 'part' },
      ],
    },
    {
      id: 'brackets',
      name: T.brackets,
      kind: 'assembly',
      children: [
        { id: 'bracket-left', name: T.bracketLeft, kind: 'part' },
        { id: 'bracket-right', name: T.bracketRight, kind: 'part' },
      ],
    },
  ],
};

const nodeIndex = new Map<string, TreeNode>();
function indexTree(node: TreeNode): void {
  nodeIndex.set(node.id, node);
  node.children?.forEach(indexTree);
}
indexTree(demoTree);

function collectPartIds(node: TreeNode, result: string[] = []): string[] {
  if (node.kind === 'part') result.push(node.id);
  node.children?.forEach((child) => collectPartIds(child, result));
  return result;
}

function computeExplodeVectors(): void {
  const modelBox = new THREE.Box3();
  for (const part of allParts) modelBox.expandByObject(part.group);
  const modelCenter = modelBox.getCenter(new THREE.Vector3());
  const modelSize = modelBox.getSize(new THREE.Vector3());
  modelDiagonal = Math.max(modelSize.length(), 1);
  sectionBox.copy(modelBox);

  for (const part of allParts) {
    const box = new THREE.Box3().setFromObject(part.group);
    part.center.copy(box.getCenter(new THREE.Vector3()));
    const direction = part.center.clone().sub(modelCenter);
    if (direction.lengthSq() < 1e-7) direction.set(0, 1, 0);
    part.direction.copy(direction.normalize());
    const normalizedDistance = part.center.distanceTo(modelCenter) / modelDiagonal;
    part.explodeScale = modelDiagonal * (0.22 + 0.5 * normalizedDistance);
  }
}

computeExplodeVectors();

// --- Visibility ---------------------------------------------------------

const hiddenParts = new Set<string>();
const ghostedParts = new Set<string>();

function applyVisibility(): void {
  for (const part of allParts) {
    part.group.visible = !hiddenParts.has(part.id);
  }
}

function setVisibility(id: string, visible: boolean): void {
  const node = nodeIndex.get(id);
  const ids = node ? collectPartIds(node) : [id];
  for (const partId of ids) {
    if (visible) hiddenParts.delete(partId);
    else hiddenParts.add(partId);
  }
  applyVisibility();
}

function isolate(id: string): void {
  const node = nodeIndex.get(id);
  const keep = new Set(node ? collectPartIds(node) : [id]);
  hiddenParts.clear();
  for (const part of allParts) {
    if (!keep.has(part.id)) hiddenParts.add(part.id);
  }
  applyVisibility();
}

function showAll(): void {
  hiddenParts.clear();
  applyVisibility();
}

// --- Section ------------------------------------------------------------

function applySectionToParts(): void {
  const planes = sectionState.enabled ? [sectionPlane] : [];
  for (const part of allParts) {
    for (const mesh of part.meshes) {
      for (const material of materialsOf(mesh)) {
        material.clippingPlanes = planes;
        material.clipShadows = true;
        material.needsUpdate = true;
      }
    }
    for (const edge of part.edges) {
      const material = edge.material as THREE.LineBasicMaterial;
      material.clippingPlanes = planes;
      material.needsUpdate = true;
    }
  }
}

function removeSectionHelper(): void {
  if (sectionHelper) {
    scene.remove(sectionHelper);
    sectionHelper.geometry.dispose();
    (sectionHelper.material as THREE.Material).dispose();
    sectionHelper = null;
  }
}

function updateSectionPlane(): void {
  removeSectionHelper();
  if (sectionBox.isEmpty()) {
    applySectionToParts();
    return;
  }

  const point = new THREE.Vector3();
  const normal = new THREE.Vector3();
  const min = sectionBox.min;
  const max = sectionBox.max;
  point.copy(sectionBox.getCenter(new THREE.Vector3()));
  if (sectionState.axis === 'x') point.x = min.x + (max.x - min.x) * sectionState.offset;
  if (sectionState.axis === 'y') point.y = min.y + (max.y - min.y) * sectionState.offset;
  if (sectionState.axis === 'z') point.z = min.z + (max.z - min.z) * sectionState.offset;
  normal.set(
    sectionState.axis === 'x' ? 1 : 0,
    sectionState.axis === 'y' ? 1 : 0,
    sectionState.axis === 'z' ? 1 : 0,
  );
  if (sectionState.flipped) normal.negate();
  sectionPlane.setFromNormalAndCoplanarPoint(normal, point);
  applySectionToParts();

  if (sectionState.enabled) {
    const size = sectionBox.getSize(new THREE.Vector3()).length() * 0.55;
    sectionHelper = new THREE.PlaneHelper(sectionPlane, size, 0xff8a3d);
    const material = sectionHelper.material as THREE.LineBasicMaterial;
    material.transparent = true;
    material.opacity = 0.2;
    material.depthWrite = false;
    sectionHelper.renderOrder = 2;
    scene.add(sectionHelper);

  }
}

function setSection(enabled: boolean, axis: string, offset: number, flipped: boolean): void {
  sectionState.enabled = enabled;
  sectionState.axis = axis === 'y' || axis === 'z' ? axis : 'x';
  sectionState.offset = Math.max(0, Math.min(1, offset));
  sectionState.flipped = flipped;
  updateSectionPlane();
}

// --- Selection ----------------------------------------------------------

let selectedId: string | null = null;

function applySelection(): void {
  for (const part of allParts) {
    const selected = part.id === selectedId;
    for (const mesh of part.meshes) {
      for (const material of materialsOf(mesh)) {
        if (selected) {
          material.emissive.setHex(0x3a1b08);
          material.emissiveIntensity = 1.0;
        } else {
          material.emissive.setHex(0x000000);
          material.emissiveIntensity = 0;
        }
        material.needsUpdate = true;
      }
    }
    for (const edge of part.edges) {
      const material = edge.material as THREE.LineBasicMaterial;
      material.color.setHex(selected ? 0xff8a3d : 0x05070a);
      material.opacity = selected ? 0.95 : 0.62;
    }
  }
}

function selectPart(id: string | null): void {
  selectedId = id;
  applySelection();
  if (id) {
    const part = partMap.get(id);
    post('selection', { id, name: part?.name ?? id });
  } else {
    post('selection', { id: null, name: null });
  }
}

// --- Explode ------------------------------------------------------------

let explodeFactor = 0;
let explodeAnimation: number | null = null;

function setExplode(factor: number): void {
  if (explodeAnimation !== null) {
    cancelAnimationFrame(explodeAnimation);
    explodeAnimation = null;
  }
  explodeFactor = Math.max(0, Math.min(1, factor));
  for (const part of allParts) {
    part.group.position
      .copy(part.home)
      .addScaledVector(part.direction, part.explodeScale * explodeFactor);
  }
}

function animateExplode(target: number): void {
  if (explodeAnimation !== null) cancelAnimationFrame(explodeAnimation);
  const from = explodeFactor;
  const to = Math.max(0, Math.min(1, target));
  const start = performance.now();
  const duration = 620;

  const tick = (now: number): void => {
    const t = Math.min(1, (now - start) / duration);
    const eased = t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2;
    setExplode(from + (to - from) * eased);
    if (t < 1) {
      explodeAnimation = requestAnimationFrame(tick);
    } else {
      explodeAnimation = null;
      post('explode', { value: to });
    }
  };
  explodeAnimation = requestAnimationFrame(tick);
}

// --- Display ------------------------------------------------------------

type DisplayMode = 'shadedEdges' | 'wireframe';

function applyPartGhost(part: PartRecord): void {
  const ghosted = ghostedParts.has(part.id);
  for (const mesh of part.meshes) {
    for (const material of materialsOf(mesh)) {
      material.transparent = ghosted;
      material.opacity = ghosted ? 0.26 : 1;
      material.depthWrite = !ghosted;
      material.needsUpdate = true;
    }
  }
  for (const edge of part.edges) {
    const material = edge.material as THREE.LineBasicMaterial;
    material.transparent = true;
    material.opacity = ghosted ? 0.28 : 0.6;
    material.needsUpdate = true;
  }
}

function setPartGhost(partId: string, enabled: boolean): void {
  if (enabled) {
    ghostedParts.add(partId);
  } else {
    ghostedParts.delete(partId);
  }
  const part = partMap.get(partId);
  if (part) applyPartGhost(part);
}

function setDisplayMode(mode: DisplayMode): void {
  for (const part of allParts) {
    for (const mesh of part.meshes) {
      for (const material of materialsOf(mesh)) {
        material.wireframe = mode === 'wireframe';
        material.transparent = false;
        material.opacity = 1;
        material.depthWrite = true;
        material.needsUpdate = true;
      }
    }
    const showEdges = mode === 'shadedEdges';
    for (const edge of part.edges) edge.visible = showEdges;
    applyPartGhost(part);
  }
  showToast(mode === 'shadedEdges' ? T.modeShadedEdges : T.modeWireframe);
}

// --- Measurement --------------------------------------------------------

const measureGroup = new THREE.Group();
scene.add(measureGroup);
const snapMarker = new THREE.Mesh(
  new THREE.SphereGeometry(1, 16, 16),
  new THREE.MeshBasicMaterial({
    color: 0x58a6ff,
    transparent: true,
    opacity: 0.95,
    depthTest: false,
  }),
);
snapMarker.visible = false;
snapMarker.renderOrder = 11;
scene.add(snapMarker);
let edgeHighlight: THREE.Line | null = null;
let edgePreview: THREE.Line | null = null;
let lastEdgePreviewAt = 0;
let measureMode = false;
type MeasureKind = 'distance' | 'angle' | 'edge' | 'face';
let measureKind: MeasureKind = 'distance';
const measurePoints: THREE.Vector3[] = [];
const measureRefs: Array<{ nodeId: string; faceIndex: number }> = [];
const measureKinds: Array<'vertex' | 'face'> = [];
type AngleEntityKind = 'face' | 'edge';
interface AngleEntityRef {
  nodeId: string;
  kind: AngleEntityKind;
  index: number;
}
const anglePoints: THREE.Vector3[] = [];
const angleRefs: AngleEntityRef[] = [];
let pendingDot: THREE.Mesh | null = null;
let pendingMeasurementStart: number | null = null;

function disposeMeasurementObject(object: THREE.Object3D): void {
  object.traverse((child) => {
    if (child instanceof THREE.Mesh || child instanceof THREE.Line) {
      child.geometry.dispose();
      const material = child.material;
      if (Array.isArray(material)) material.forEach((item) => item.dispose());
      else material.dispose();
    }
    if (child instanceof CSS2DObject) child.element.remove();
  });
}

function beginPendingMeasurement(): void {
  pendingMeasurementStart = measureGroup.children.length;
}

function finishPendingMeasurement(): void {
  pendingMeasurementStart = null;
}

function clearMeasurement(): void {
  while (measureGroup.children.length) {
    const child = measureGroup.children.pop();
    if (!child) continue;
    measureGroup.remove(child);
    disposeMeasurementObject(child);
  }
  measurePoints.length = 0;
  measureRefs.length = 0;
  measureKinds.length = 0;
  anglePoints.length = 0;
  angleRefs.length = 0;
  pendingDot = null;
  pendingMeasurementStart = null;
}

function discardPendingMeasurement(): void {
  if (pendingMeasurementStart !== null) {
    const objects = measureGroup.children.slice(pendingMeasurementStart);
    for (const object of objects) {
      measureGroup.remove(object);
      disposeMeasurementObject(object);
    }
  }
  measurePoints.length = 0;
  measureRefs.length = 0;
  measureKinds.length = 0;
  anglePoints.length = 0;
  angleRefs.length = 0;
  pendingDot = null;
  pendingMeasurementStart = null;
}

function clearEdgeHighlight(): void {
  if (!edgeHighlight) return;
  scene.remove(edgeHighlight);
  edgeHighlight.geometry.dispose();
  (edgeHighlight.material as THREE.Material).dispose();
  edgeHighlight = null;
}

function highlightEdge(partId: string, edgeIndex: number): void {
  clearEdgeHighlight();
  const part = partMap.get(partId);
  const points = part?.edgePoints.get(edgeIndex);
  if (!points || points.length < 2) return;
  edgeHighlight = new THREE.Line(
    new THREE.BufferGeometry().setFromPoints(points),
    new THREE.LineBasicMaterial({
      color: 0xff8a3d,
      depthTest: false,
      transparent: true,
    }),
  );
  edgeHighlight.renderOrder = 12;
  edgeHighlight.frustumCulled = false;
  scene.add(edgeHighlight);
}

function clearEdgePreview(): void {
  if (!edgePreview) return;
  scene.remove(edgePreview);
  edgePreview.geometry.dispose();
  (edgePreview.material as THREE.Material).dispose();
  edgePreview = null;
}

function previewEdge(partId: string, edgeIndex: number): void {
  clearEdgePreview();
  const points = partMap.get(partId)?.edgePoints.get(edgeIndex);
  if (!points || points.length < 2) return;
  edgePreview = new THREE.Line(
    new THREE.BufferGeometry().setFromPoints(points),
    new THREE.LineBasicMaterial({
      color: 0x58a6ff,
      depthTest: false,
      transparent: true,
      opacity: 0.85,
    }),
  );
  edgePreview.renderOrder = 11;
  edgePreview.frustumCulled = false;
  scene.add(edgePreview);
}

function updateEdgePreview(
  clientX: number,
  clientY: number,
  radius: number,
  suppressed = false,
): void {
  if (!measureMode || (measureKind !== 'edge' && measureKind !== 'angle') || suppressed) {
    clearEdgePreview();
    if (!suppressed) hideSnapType();
    return;
  }
  const now = performance.now();
  if (now - lastEdgePreviewAt < 50) return;
  lastEdgePreviewAt = now;
  const hit = pick(clientX, clientY, radius);
  if (hit && hit.edgeIndex !== null) {
    previewEdge(hit.partId, hit.edgeIndex);
    showSnapType(T.edgeSnap, clientX, clientY);
  } else {
    clearEdgePreview();
    hideSnapType();
  }
}

function makeDot(point: THREE.Vector3): THREE.Mesh {
  const radius = Math.max(modelDiagonal * 0.0035, 0.45);
  const dot = new THREE.Mesh(
    new THREE.SphereGeometry(radius, 16, 16),
    new THREE.MeshBasicMaterial({ color: 0xff8a3d, depthTest: false }),
  );
  dot.position.copy(point);
  dot.renderOrder = 10;
  measureGroup.add(dot);
  return dot;
}

function makeLabel(point: THREE.Vector3, text: string): CSS2DObject {
  const element = document.createElement('div');
  element.className = 'measure-label';
  element.textContent = text;
  const label = new CSS2DObject(element);
  label.position.copy(point);
  measureGroup.add(label);
  return label;
}

function buildSnapPoints(edgePoints: Map<number, THREE.Vector3[]>): THREE.Vector3[] {
  const unique = new Map<string, THREE.Vector3>();
  for (const points of edgePoints.values()) {
    for (const point of [points[0], points[points.length - 1]]) {
      if (!point) continue;
      const key = `${point.x.toFixed(3)},${point.y.toFixed(3)},${point.z.toFixed(3)}`;
      if (!unique.has(key)) unique.set(key, point.clone());
    }
  }
  return [...unique.values()];
}

function findSnapPoint(
  clientX: number,
  clientY: number,
  threshold = 16,
): { point: THREE.Vector3; partId: string } | null {
  const rect = renderer.domElement.getBoundingClientRect();
  let best: { point: THREE.Vector3; partId: string; distance: number } | null = null;
  for (const part of allParts) {
    if (!part.group.visible) continue;
    for (const point of part.snapPoints) {
      const projected = point.clone().project(camera);
      if (projected.z < -1 || projected.z > 1) continue;
      const screenX = (projected.x * 0.5 + 0.5) * rect.width + rect.left;
      const screenY = (-projected.y * 0.5 + 0.5) * rect.height + rect.top;
      const distance = Math.hypot(screenX - clientX, screenY - clientY);
      if (distance <= threshold && (!best || distance < best.distance)) {
        best = { point, partId: part.id, distance };
      }
    }
  }
  return best ? { point: best.point, partId: best.partId } : null;
}

function showSnapType(text: string, clientX: number, clientY: number): void {
  snapTypeEl.textContent = text;
  snapTypeEl.style.left = `${Math.min(clientX + 16, window.innerWidth - 90)}px`;
  snapTypeEl.style.top = `${clientY + 18}px`;
  snapTypeEl.classList.add('on');
}

function hideSnapType(): void {
  snapTypeEl.classList.remove('on');
}

function updateSnapMarker(clientX: number, clientY: number, threshold = 16): boolean {
  if (!measureMode) {
    snapMarker.visible = false;
    return false;
  }
  const snap = findSnapPoint(clientX, clientY, threshold);
  if (!snap) {
    snapMarker.visible = false;
    hideSnapType();
    return false;
  }
  snapMarker.position.copy(snap.point);
  snapMarker.scale.setScalar(Math.max(modelDiagonal * 0.004, 0.5));
  snapMarker.visible = true;
  showSnapType(T.vertexSnap, clientX, clientY);
  return true;
}

function addMeasureVertex(point: THREE.Vector3, partId: string | null): void {
  clearEdgeHighlight();
  snapMarker.visible = false;
  if (measurePoints.length === 0) {
    beginPendingMeasurement();
    measurePoints.push(point.clone());
    measureKinds.push('vertex');
    pendingDot = makeDot(point);
    post('status', { message: T.pickSecond });
    return;
  }

  measurePoints.push(point.clone());
  measureKinds.push('vertex');
  makeDot(point);
  const [a, b] = measurePoints as [THREE.Vector3, THREE.Vector3];
  const line = new THREE.Line(
    new THREE.BufferGeometry().setFromPoints([a, b]),
    new THREE.LineBasicMaterial({ color: 0xff8a3d, depthTest: false, transparent: true }),
  );
  line.renderOrder = 9;
  measureGroup.add(line);
  const distance = a.distanceTo(b);
  const midpoint = a.clone().add(b).multiplyScalar(0.5);
  makeLabel(midpoint, `${distance.toFixed(2)} mm`);
  const exact = measureKinds[0] === 'vertex';
  finishPendingMeasurement();
  post('measurement', {
    mode: measureKind,
    value: distance,
    unit: 'mm',
    points: [a.toArray(), b.toArray()],
    exact,
  });
  measurePoints.length = 0;
  measureKinds.length = 0;
  pendingDot = null;
}

function addMeasurePoint(point: THREE.Vector3, partId: string | null, faceIndex: number, nodeId: string | null): void {
  clearEdgeHighlight();
  if (measurePoints.length === 0) {
    beginPendingMeasurement();
    measurePoints.push(point.clone());
    measureRefs.push({ nodeId: nodeId ?? partId ?? '', faceIndex });
    measureKinds.push('face');
    pendingDot = makeDot(point);
    post('inspectRequest', {
      a: { nodeId: nodeId ?? partId ?? '', faceIndex },
    });
    post('status', { message: T.pickSecond });
    return;
  }

  measurePoints.push(point.clone());
  measureRefs.push({ nodeId: nodeId ?? partId ?? '', faceIndex });
  measureKinds.push('face');
  makeDot(point);
  const [a, b] = measurePoints as [THREE.Vector3, THREE.Vector3];
  const lineGeometry = new THREE.BufferGeometry().setFromPoints([a, b]);
  const line = new THREE.Line(
    lineGeometry,
    new THREE.LineBasicMaterial({ color: 0xff8a3d, depthTest: false, transparent: true }),
  );
  line.renderOrder = 9;
  measureGroup.add(line);

  const distance = a.distanceTo(b);
  const midpoint = a.clone().add(b).multiplyScalar(0.5);
  makeLabel(midpoint, `${distance.toFixed(2)} mm`);
  finishPendingMeasurement();

  const [refA, refB] = measureRefs;
  const hasNativeRequest = measureKinds[0] === 'face' && !!refA && !!refB && !!refA.nodeId && !!refB.nodeId;
  post('measurement', {
    mode: measureKind === 'angle' ? 'angle' : 'distance',
    value: distance,
    unit: 'mm',
    points: [a.toArray(), b.toArray()],
    exact: false,
    pending: hasNativeRequest,
  });

  if (hasNativeRequest) {
    post('measureRequest', {
      mode: measureKind === 'angle' ? 'angle' : 'distance',
      a: { nodeId: refA.nodeId, faceIndex: refA.faceIndex },
      b: { nodeId: refB.nodeId, faceIndex: refB.faceIndex },
    });
  } else {
    post('status', { message: T.meshNote });
  }
  measurePoints.length = 0;
  measureRefs.length = 0;
  pendingDot = null;
}

function addAngleEntity(
  point: THREE.Vector3,
  partId: string,
  kind: AngleEntityKind,
  index: number,
): void {
  clearEdgeHighlight();
  clearEdgePreview();
  hideSnapType();
  if (anglePoints.length === 0) {
    beginPendingMeasurement();
    anglePoints.push(point.clone());
    angleRefs.push({ nodeId: partId, kind, index });
    makeDot(point);
    post('status', { message: T.pickSecond });
    return;
  }

  anglePoints.push(point.clone());
  angleRefs.push({ nodeId: partId, kind, index });
  makeDot(point);
  const [a, b] = anglePoints as [THREE.Vector3, THREE.Vector3];
  const line = new THREE.Line(
    new THREE.BufferGeometry().setFromPoints([a, b]),
    new THREE.LineBasicMaterial({ color: 0xff8a3d, depthTest: false, transparent: true }),
  );
  line.renderOrder = 9;
  measureGroup.add(line);

  const midpoint = a.clone().add(b).multiplyScalar(0.5);
  makeLabel(midpoint, '—');
  finishPendingMeasurement();
  post('measurement', {
    mode: 'angle',
    value: a.distanceTo(b),
    unit: 'mm',
    points: [a.toArray(), b.toArray()],
    exact: false,
    pending: true,
  });

  const [refA, refB] = angleRefs;
  if (refA && refB) {
    post('entityMeasureRequest', {
      mode: 'angle',
      reference: camera.getWorldDirection(new THREE.Vector3()).toArray(),
      a: { nodeId: refA.nodeId, kind: refA.kind, index: refA.index },
      b: { nodeId: refB.nodeId, kind: refB.kind, index: refB.index },
    });
  }
  anglePoints.length = 0;
  angleRefs.length = 0;
}

function debugVertexMeasure(): void {
  const part = partMap.get('root/0/0');
  if (!part || part.snapPoints.length < 2) return;
  addMeasureVertex(part.snapPoints[0]!, part.id);
  addMeasureVertex(part.snapPoints[1]!, part.id);
}

function debugEdgeMeasure(): void {
  highlightEdge('root/0/0', 0);
  post('edgeMeasureRequest', {
    a: { nodeId: 'root/0/0', edgeIndex: 0 },
  });
}

function debugEdgeAnglePick(): void {
  const part = partMap.get('root/0/0');
  if (!part) return;
  const first = part.edgePoints.get(0);
  const second = part.edgePoints.get(1);
  if (!first || !second || first.length === 0 || second.length === 0) return;
  const a = first[Math.floor(first.length / 2)] ?? first[0]!;
  const b = second[Math.floor(second.length / 2)] ?? second[0]!;
  addAngleEntity(a, part.id, 'edge', 0);
  addAngleEntity(b, part.id, 'edge', 1);
}

function debugInspect(): void {
  post('inspectRequest', {
    a: { nodeId: 'root/0/0', faceIndex: 3 },
  });
}

function debugMeasure(): void {
  post('measureRequest', {
    mode: measureKind === 'angle' ? 'angle' : 'distance',
    a: { nodeId: 'root/0/0', faceIndex: 0 },
    b: { nodeId: 'root/0/1', faceIndex: 0 },
  });
}

const raycaster = new THREE.Raycaster();
const pointer = new THREE.Vector2();
let pointerDownAt: { x: number; y: number } | null = null;

function pick(clientX: number, clientY: number, edgeRadiusPx = 0): {
  point: THREE.Vector3;
  partId: string;
  faceIndex: number;
  normal: THREE.Vector3 | null;
  edgeIndex: number | null;
} | null {
  const rect = renderer.domElement.getBoundingClientRect();
  pointer.x = ((clientX - rect.left) / rect.width) * 2 - 1;
  pointer.y = -((clientY - rect.top) / rect.height) * 2 + 1;
  const cameraDistance = camera.position.distanceTo(controls.target);
  const worldPerPixel =
    (2 * Math.tan((camera.fov * Math.PI) / 360) * cameraDistance) / Math.max(rect.height, 1);
  raycaster.params.Line.threshold = edgeRadiusPx > 0 ? worldPerPixel * edgeRadiusPx : 0;
  raycaster.setFromCamera(pointer, camera);
  const hits = raycaster.intersectObjects(root.children, true);
  for (const hit of hits) {
    const partId = hit.object.userData.partId as string | undefined;
    if (!partId || !hit.point) continue;

    if (hit.object.userData.isPickEdge) {
      const edgeIds = hit.object.userData.edgeIds as number[] | undefined;
      const edgeIndex = edgeIds && hit.index !== undefined ? edgeIds[hit.index] ?? -1 : -1;
      if (edgeIndex >= 0) {
        return { point: hit.point.clone(), partId, faceIndex: -1, normal: null, edgeIndex };
      }
    }

    let faceIndex = -1;
    const ranges = hit.object.userData.faceRanges as Uint32Array | undefined;
    const stride = (hit.object.userData.faceStride as number | undefined) ?? 3;
    const triangleIndex = hit.faceIndex ?? -1;
    if (ranges && triangleIndex >= 0) {
      for (let i = 0; i < ranges.length; i += stride) {
        const first = ranges[i] ?? 0;
        const count = ranges[i + 1] ?? 0;
        if (triangleIndex >= first && triangleIndex < first + count) {
          faceIndex = ranges[i + 2] ?? -1;
          break;
        }
      }
    }
    const normal = hit.face && hit.object
      ? hit.face.normal.clone().transformDirection(hit.object.matrixWorld).normalize()
      : null;
    return { point: hit.point.clone(), partId, faceIndex, normal, edgeIndex: null };
  }
  return null;
}

renderer.domElement.addEventListener('pointerdown', (event) => {
  pointerDownAt = { x: event.clientX, y: event.clientY };
  if (event.pointerType === 'touch') {
    const snapped = updateSnapMarker(event.clientX, event.clientY, 26);
    updateEdgePreview(event.clientX, event.clientY, 26, snapped);
  } else {
    snapMarker.visible = false;
    hideSnapType();
  }
});

renderer.domElement.addEventListener('pointerleave', () => {
  snapMarker.visible = false;
  clearEdgePreview();
  hideSnapType();
});

renderer.domElement.addEventListener('pointerup', (event) => {
  if (!pointerDownAt) return;
  const moved = Math.hypot(event.clientX - pointerDownAt.x, event.clientY - pointerDownAt.y);
  pointerDownAt = null;
  clearEdgePreview();
  hideSnapType();
  if (moved > 6) return;

  const edgeRadius = measureMode && (measureKind === 'edge' || measureKind === 'angle')
    ? (event.pointerType === 'mouse' ? 12 : 26)
    : 0;
  const hit = pick(event.clientX, event.clientY, edgeRadius);
  if (!hit) {
    if (!measureMode) selectPart(null);
    return;
  }
  if (measureMode) {
    if (measureKind === 'edge') {
      if (hit.edgeIndex !== null) {
        highlightEdge(hit.partId, hit.edgeIndex);
        post('edgeMeasureRequest', {
          a: { nodeId: hit.partId, edgeIndex: hit.edgeIndex },
        });
      }
      return;
    }

    if (measureKind === 'face') {
      if (hit.faceIndex >= 0) {
        post('inspectRequest', {
          a: { nodeId: hit.partId, faceIndex: hit.faceIndex },
        });
      }
      return;
    }

    if (measureKind === 'distance') {
      addMeasurePoint(hit.point, hit.partId, hit.faceIndex, hit.partId);
      return;
    }

    if (measureKind === 'angle') {
      if (hit.edgeIndex !== null) {
        addAngleEntity(hit.point, hit.partId, 'edge', hit.edgeIndex);
      } else if (hit.faceIndex >= 0) {
        addAngleEntity(hit.point, hit.partId, 'face', hit.faceIndex);
      }
      return;
    }

    const snap = findSnapPoint(event.clientX, event.clientY, event.pointerType === 'mouse' ? 16 : 26);
    if (snap) {
      addMeasureVertex(snap.point, snap.partId);
      return;
    }
    if (hit.edgeIndex !== null) {
      highlightEdge(hit.partId, hit.edgeIndex);
      post('edgeMeasureRequest', {
        a: { nodeId: hit.partId, edgeIndex: hit.edgeIndex },
      });
    } else {
      addMeasurePoint(hit.point, hit.partId, hit.faceIndex, hit.partId);
    }
  } else {
    selectPart(hit.partId);
  }
});

renderer.domElement.addEventListener('pointercancel', () => {
  pointerDownAt = null;
  snapMarker.visible = false;
  clearEdgePreview();
  hideSnapType();
});

// --- Camera -------------------------------------------------------------

function visibleModelBox(): THREE.Box3 | null {
  const box = new THREE.Box3();
  for (const part of allParts) {
    if (!part.group.visible) continue;
    box.expandByObject(part.group);
  }
  return box.isEmpty() ? null : box;
}

function frameAll(): void {
  const box = visibleModelBox();
  if (!box) return;
  const center = box.getCenter(new THREE.Vector3());
  const size = box.getSize(new THREE.Vector3());
  const maxDimension = Math.max(size.x, size.y, size.z, 1);
  camera.near = Math.max(maxDimension * 0.001, 0.1);
  camera.far = Math.max(maxDimension * 20, 1000);
  camera.updateProjectionMatrix();
  const fitHeight = maxDimension / (2 * Math.tan((camera.fov * Math.PI) / 360));
  const fitWidth = fitHeight / Math.max(camera.aspect, 0.1);
  const distance = Math.max(fitHeight, fitWidth) * 1.35;
  const direction = camera.position.clone().sub(controls.target);
  if (direction.lengthSq() < 1e-6) direction.set(1, 0.7, 1);
  direction.normalize();
  camera.position.copy(center).addScaledVector(direction, distance);
  controls.target.copy(center);
  controls.update();
}

function resetView(): void {
  camera.position.set(260, 210, 300);
  controls.target.set(0, 28, 0);
  controls.update();
}

// --- Native STEP mesh ----------------------------------------------------

function disposeGroup(group: THREE.Object3D): void {
  group.traverse((object) => {
    if (object instanceof THREE.Mesh || object instanceof THREE.LineSegments) {
      object.geometry.dispose();
      const material = object.material;
      if (Array.isArray(material)) material.forEach((item) => item.dispose());
      else material.dispose();
    }
    if (object instanceof CSS2DObject) object.element.remove();
  });
}

function clearModel(): void {
  while (root.children.length > 0) {
    const child = root.children[0];
    root.remove(child);
    disposeGroup(child);
  }
  allParts.length = 0;
  partMap.clear();
  hiddenParts.clear();
  ghostedParts.clear();
  nodeIndex.clear();
  selectedId = null;
  measurePoints.length = 0;
  clearMeasurement();
  removeSectionHelper();
  clearEdgeHighlight();
  explodeFactor = 0;
}

function parseAssemViewMesh(buffer: ArrayBuffer): {
  positions: Float32Array;
  indices: Uint32Array;
  faceRanges: Uint32Array;
  faceStride: number;
  vertexCount: number;
  faceCount: number;
} {
  const view = new DataView(buffer);
  const magic = String.fromCharCode(
    view.getUint8(0), view.getUint8(1), view.getUint8(2), view.getUint8(3),
  );
  if (magic !== 'AVM1') throw new Error(`Unexpected mesh format: ${magic}`);
  const version = view.getUint32(4, true);
  if (version !== 1 && version !== 2) throw new Error(`Unsupported mesh version: ${version}`);
  const vertexCount = view.getUint32(8, true);
  const indexCount = view.getUint32(12, true);
  const faceCount = view.getUint32(16, true);
  const headerSize = 24;
  const positions = new Float32Array(buffer, headerSize, vertexCount * 3);
  const indicesOffset = headerSize + vertexCount * 3 * 4;
  const indices = new Uint32Array(buffer, indicesOffset, indexCount);
  const facesOffset = indicesOffset + indexCount * 4;
  const faceStride = version >= 2 ? 4 : 3;
  const faceRanges = new Uint32Array(buffer, facesOffset, faceCount * faceStride);
  return { positions, indices, faceRanges, faceStride, vertexCount, faceCount };
}

interface NativeMeshDef {
  id: string;
  name: string;
  url: string;
  color?: number[];
  edges?: string;
}

interface NativeEdge {
  i: number;
  length: number;
  points: number[][];
}

function createPartGroup(
  id: string,
  name: string,
  parsed: ReturnType<typeof parseAssemViewMesh>,
  color: THREE.Color,
  edgesJSON?: string,
): PartRecord {
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.BufferAttribute(parsed.positions, 3));
  geometry.setIndex(new THREE.BufferAttribute(parsed.indices, 1));
  geometry.computeVertexNormals();
  geometry.computeBoundingBox();
  geometry.computeBoundingSphere();

  const baseMaterial = new THREE.MeshStandardMaterial({
    color,
    metalness: 0.18,
    roughness: 0.56,
    side: THREE.DoubleSide,
  });
  const materials: THREE.MeshStandardMaterial[] = [baseMaterial];
  const materialByColor = new Map<number, number>();
  const stride = parsed.faceStride;
  for (let i = 0; i < parsed.faceCount; i += 1) {
    const offset = i * stride;
    const first = parsed.faceRanges[offset] ?? 0;
    const count = parsed.faceRanges[offset + 1] ?? 0;
    if (count === 0) continue;
    const packed = stride >= 4 ? (parsed.faceRanges[offset + 3] ?? 0) : 0;
    let materialIndex = 0;
    if (packed !== 0) {
      let existing = materialByColor.get(packed);
      if (existing === undefined) {
        const r = ((packed >>> 24) & 0xff) / 255;
        const g = ((packed >>> 16) & 0xff) / 255;
        const b = ((packed >>> 8) & 0xff) / 255;
        const faceMaterial = new THREE.MeshStandardMaterial({
          color: new THREE.Color(r, g, b).convertSRGBToLinear(),
          metalness: 0.18,
          roughness: 0.56,
          side: THREE.DoubleSide,
        });
        existing = materials.length;
        materials.push(faceMaterial);
        materialByColor.set(packed, existing);
      }
      materialIndex = existing;
    }
    geometry.addGroup(first * 3, count * 3, materialIndex);
  }

  const mesh = new THREE.Mesh(geometry, materials.length > 1 ? materials : baseMaterial);
  mesh.castShadow = true;
  mesh.receiveShadow = true;
  mesh.userData.partId = id;
  mesh.userData.faceRanges = parsed.faceRanges;
  mesh.userData.faceStride = stride;

  const group = new THREE.Group();
  group.name = name;
  group.add(mesh);

  const edgePoints = new Map<number, THREE.Vector3[]>();
  if (edgesJSON) {
    try {
      const edgeData = JSON.parse(edgesJSON) as { edges: NativeEdge[] };
      const positions: number[] = [];
      const edgeIds: number[] = [];
      for (const edge of edgeData.edges) {
        edgePoints.set(
          edge.i,
          edge.points.map((point) => new THREE.Vector3(point[0]!, point[1]!, point[2]!)),
        );
        for (let j = 0; j < edge.points.length - 1; j += 1) {
          const a = edge.points[j]!;
          const b = edge.points[j + 1]!;
          positions.push(a[0]!, a[1]!, a[2]!, b[0]!, b[1]!, b[2]!);
          edgeIds.push(edge.i);
        }
      }
      if (positions.length > 0) {
        const pickGeometry = new THREE.BufferGeometry();
        pickGeometry.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
        const pickLine = new THREE.LineSegments(
          pickGeometry,
          new THREE.LineBasicMaterial({
            transparent: true,
            opacity: 0,
            depthWrite: false,
            depthTest: false,
          }),
        );
        pickLine.userData.isPickEdge = true;
        pickLine.userData.partId = id;
        pickLine.userData.edgeIds = edgeIds;
        pickLine.frustumCulled = false;
        group.add(pickLine);
      }
    } catch (error) {
      console.debug('[assemview] edge data skipped', error);
    }
  }

  const triangleCount = parsed.indices.length / 3;
  if (triangleCount <= 120_000) {
    const edge = new THREE.LineSegments(
      new THREE.EdgesGeometry(geometry, 32),
      new THREE.LineBasicMaterial({
        color: 0x05070a,
        transparent: true,
        opacity: 0.6,
        depthWrite: false,
      }),
    );
    edge.userData.isEdge = true;
    group.add(edge);
  }

  root.add(group);
  const record: PartRecord = {
    id,
    name,
    group,
    meshes: [mesh],
    edges: group.children.filter(
      (child): child is THREE.LineSegments =>
        child instanceof THREE.LineSegments && child.userData.isEdge === true,
    ),
    edgePoints,
    snapPoints: buildSnapPoints(edgePoints),
    home: group.position.clone(),
    center: new THREE.Vector3(),
    direction: new THREE.Vector3(0, 1, 0),
    explodeScale: 0,
  };
  partMap.set(id, record);
  allParts.push(record);
  return record;
}

let pendingPartLoads: Promise<void>[] = [];

function beginModel(treeJSON: string): void {
  try {
    const tree = JSON.parse(treeJSON) as TreeNode;
    clearModel();
    indexTree(tree);
    root.name = tree.name || 'Model';
    pendingPartLoads = [];
  } catch (error) {
    post('error', { message: error instanceof Error ? error.message : String(error) });
  }
}

async function addModelPart(json: string): Promise<void> {
  const load = (async () => {
    const def = JSON.parse(json) as NativeMeshDef;
    const response = await fetch(def.url);
    if (!response.ok) throw new Error(`HTTP ${response.status} for ${def.name}`);
    const buffer = await response.arrayBuffer();
    const parsed = parseAssemViewMesh(buffer);
    const palette = [0x7d8b9b, 0x91a1b1, 0x6f8495, 0x9b8c79, 0x7d918b, 0x8b7f95];
    const color = def.color && def.color.length === 3
      ? new THREE.Color(def.color[0], def.color[1], def.color[2]).convertSRGBToLinear()
      : new THREE.Color(palette[allParts.length % palette.length]!);
    createPartGroup(def.id, def.name, parsed, color, def.edges);
  })();
  pendingPartLoads.push(load.catch((error) => {
    post('error', {
      message: error instanceof Error ? error.message : String(error),
    });
  }));
  await load;
}

async function endModel(): Promise<void> {
  await Promise.all(pendingPartLoads);
  pendingPartLoads = [];
  computeExplodeVectors();
  updateSectionPlane();
  frameAll();
  post('modelLoaded', {
    parts: allParts.length,
    triangles: allParts.reduce(
      (sum, part) => sum + part.meshes.reduce(
        (meshSum, mesh) => meshSum + ((mesh.geometry.index?.count ?? 0) / 3),
        0,
      ),
      0,
    ),
  });
}

// --- Bridge / API -------------------------------------------------------

function post(type: string, payload: Record<string, unknown> = {}): void {
  const handler = (window as unknown as {
    webkit?: { messageHandlers?: { assemview?: { postMessage: (value: unknown) => void } } };
  }).webkit?.messageHandlers?.assemview;
  handler?.postMessage({ type, ...payload });
  console.debug('[assemview]', type, payload);
}

function showToast(message: string): void {
  toastEl.textContent = message;
  toastEl.classList.add('on');
  window.setTimeout(() => toastEl.classList.remove('on'), 1200);
}

function setMeasureMode(enabled: boolean, mode: string = 'distance'): void {
  measureMode = enabled;
  measureKind = mode === 'distance' || mode === 'angle' || mode === 'edge' || mode === 'face' ? mode : 'distance';
  crosshairEl.classList.toggle('on', enabled);
  if (enabled) {
    hintEl.textContent = measureKind === 'distance'
      ? T.measureHint
      : measureKind === 'angle'
        ? T.angleHint
        : measureKind === 'edge'
          ? T.edgeHint
          : T.faceHint;
  } else {
    hintEl.textContent = T.hint;
  }
  hintEl.classList.toggle('hidden', enabled);
  if (!enabled) {
    discardPendingMeasurement();
    clearEdgeHighlight();
    clearEdgePreview();
    snapMarker.visible = false;
    hideSnapType();
  }
}

function handleCommand(json: string): void {
  try {
    const command = JSON.parse(json) as { command?: string; args?: unknown[] };
    if (!command.command) return;
    const target = (api as Record<string, unknown>)[command.command];
    if (typeof target === "function") {
      (target as (...args: unknown[]) => void)(...(command.args ?? []));
    } else {
      post("error", { message: `Unknown viewer command: ${command.command}` });
    }
  } catch (error) {
    post("error", { message: error instanceof Error ? error.message : String(error) });
  }
}

const api = {
  setVisibility,
  isolate,
  showAll,
  setExplode,
  animateExplode,
  frameAll,
  resetView,
  setDisplayMode,
  setMeasureMode,
  handleCommand,
  clearMeasurement,
  select: selectPart,
  beginModel,
  addModelPart,
  endModel,
  debugMeasure,
  debugInspect,
  debugEdgeMeasure,
  debugVertexMeasure,
  debugEdgeAnglePick,
  setSection,
  setPartGhost,
};

declare global {
  interface Window {
    assemview: typeof api;
  }
}

window.assemview = api;

// --- Render loop --------------------------------------------------------

function resize(): void {
  const width = window.innerWidth;
  const height = window.innerHeight;
  camera.aspect = width / Math.max(height, 1);
  camera.updateProjectionMatrix();
  renderer.setSize(width, height);
  labelRenderer.setSize(width, height);
}

window.addEventListener('resize', resize);
resize();

function render(): void {
  try {
    controls.update();
    renderer.render(scene, camera);
    labelRenderer.render(scene, camera);
  } catch (error) {
    post('error', { message: `render: ${error instanceof Error ? error.message : String(error)}` });
  }
  requestAnimationFrame(render);
}

renderer.domElement.addEventListener('webglcontextlost', (event) => {
  event.preventDefault();
  post('error', { message: 'WebGL context lost' });
});

requestAnimationFrame(render);

// Wait a frame so the WebView has painted before the native side builds its tree.
requestAnimationFrame(() => {
  frameAll();
  post('ready', {
    tree: demoTree,
    units: 'mm',
    demo: true,
    triangleCount: renderer.info.render.triangles,
    locale,
  });
  post('status', { message: T.demoLoaded });
});
