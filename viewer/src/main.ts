import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import { CSS2DObject, CSS2DRenderer } from 'three/addons/renderers/CSS2DRenderer.js';
import './style.css';
import { edgeIndexForLineHit, resolveMeasurementPick, type MeasureKind } from './measurement';
import { isEffectivelyVisible } from './visibility';
import { buildSectionCapGeometry } from './sectionCap';
import { localizedText, resolveLocale } from './locale';

const injectedLocale = (window as unknown as { __ASSEMVIEW_LOCALE__?: string }).__ASSEMVIEW_LOCALE__;
const locale = String(injectedLocale ?? navigator.language ?? 'en');
const resolvedLocale = resolveLocale(locale);
const text = (
  en: string,
  zhHans: string,
  zhHant: string = zhHans,
  fr: string = en,
  de: string = en,
  es: string = en,
  ja: string = en,
): string => localizedText(
  resolvedLocale,
  en,
  zhHans,
  zhHant,
  fr,
  de,
  es,
  ja,
);

const T = {
  demoAssembly: text('Sample Assembly', '示例装配', '範例裝配', 'Assemblage exemple', 'Beispiel-Baugruppe', 'Conjunto de ejemplo', 'サンプルアセンブリ'),
  frame: text('Frame', '机架', '機架', 'Châssis', 'Rahmen', 'Bastidor', 'フレーム'),
  drive: text('Drive', '传动组', '傳動組', 'Transmission', 'Antrieb', 'Accionamiento', '駆動部'),
  brackets: text('Brackets', '支架组', '支架組', 'Supports', 'Halterungen', 'Soportes', 'ブラケット'),
  basePlate: text('Base Plate', '底板', '底板', 'Plaque de base', 'Grundplatte', 'Placa base', 'ベースプレート'),
  topPlate: text('Top Plate', '顶板', '頂板', 'Plaque supérieure', 'Deckplatte', 'Placa superior', 'トッププレート'),
  shaft: text('Shaft', '主轴', '主軸', 'Arbre', 'Welle', 'Eje', 'シャフト'),
  bearing: text('Bearing Housing', '轴承座', '軸承座', 'Carter de roulement', 'Lagergehäuse', 'Carcasa de rodamiento', 'ベアリングハウジング'),
  pulley: text('Pulley', '带轮', '帶輪', 'Poulie', 'Riemenscheibe', 'Polea', 'プーリー'),
  bracketLeft: text('Left Bracket', '左支架', '左支架', 'Support gauche', 'Linker Halter', 'Soporte izquierdo', '左ブラケット'),
  bracketRight: text('Right Bracket', '右支架', '右支架', 'Support droit', 'Rechter Halter', 'Soporte derecho', '右ブラケット'),
  post: (index: number) => text(`Post ${index}`, `立柱 ${index}`, `立柱 ${index}`, `Poteau ${index}`, `Ständer ${index}`, `Poste ${index}`, `ポスト ${index}`),
  hint: text('Drag to orbit · Pinch to zoom', '单指旋转 · 双指缩放/平移', '單指旋轉 · 雙指縮放/平移', 'Faites glisser pour pivoter · Pincez pour zoomer', 'Ziehen zum Drehen · Zum Zoomen kneifen', 'Arrastra para orbitar · Pellizca para ampliar', 'ドラッグで回転 · ピンチでズーム'),
  measureHint: text(
    'Drag the circles to set endpoints · Tap Save to name and save',
    '拖动圆点设置端点 · 点击 Save 命名保存',
    '拖動圓點設定端點 · 點擊 Save 命名儲存',
    'Faites glisser les cercles pour définir les extrémités · Touchez Enregistrer pour nommer et sauvegarder',
    'Ziehen Sie die Kreise für die Endpunkte · Tippen Sie auf Speichern zum Benennen und Sichern',
    'Arrastra los círculos para definir los extremos · Toca Guardar para nombrar y guardar',
    '円をドラッグして端点を設定 · 保存をタップして名前を付けて保存',
  ),
  edgeHint: text('Tap an edge to measure its length', '点选一条边测量长度', '點選一條邊測量長度', 'Touchez une arête pour mesurer sa longueur', 'Tippen Sie auf eine Kante, um ihre Länge zu messen', 'Toca una arista para medir su longitud', 'エッジをタップして長さを測定'),
  faceHint: text('Tap a face to inspect', '点选一个面查看信息', '點選一個面查看資訊', 'Touchez une face pour l’inspecter', 'Tippen Sie auf eine Fläche zur Prüfung', 'Toca una cara para inspeccionarla', '面をタップして情報を表示'),
  angleHint: text('Tap two faces or edges to measure the angle', '点选两个面或边测量夹角', '點選兩個面或邊測量夾角', 'Touchez deux faces ou arêtes pour mesurer l’angle', 'Tippen Sie auf zwei Flächen oder Kanten, um den Winkel zu messen', 'Toca dos caras o aristas para medir el ángulo', '2つの面またはエッジをタップして角度を測定'),
  vertexSnap: text('Vertex', '顶点', '頂點', 'Sommet', 'Eckpunkt', 'Vértice', '頂点'),
  edgeSnap: text('Edge', '边', '邊', 'Arête', 'Kante', 'Arista', 'エッジ'),
  faceSnap: text('Face', '面', '面', 'Face', 'Fläche', 'Cara', '面'),
  autoSnap: text('Auto', '自动', '自動', 'Auto', 'Auto', 'Auto', '自動'),
  nearestSnap: text('Nearest', '最近点', '最近點', 'Le plus proche', 'Nächster', 'Más cercano', '最近点'),
  endpointSnap: text('Endpoint', '端点', '端點', 'Extrémité', 'Endpunkt', 'Extremo', '端点'),
  midpointSnap: text('Midpoint', '中点', '中點', 'Milieu', 'Mittelpunkt', 'Punto medio', '中点'),
  centerSnap: text('Center', '圆心', '圓心', 'Centre', 'Zentrum', 'Centro', '中心'),
  freePoint: text('Free point', '自由点', '自由點', 'Point libre', 'Freier Punkt', 'Punto libre', 'フリーポイント'),
  pickFirst: text('Pick the first point', '选择第一个点', '選擇第一個點', 'Choisissez le premier point', 'Ersten Punkt wählen', 'Elige el primer punto', '1点目を選択'),
  pickSecond: text('Pick the second point', '选择第二个点', '選擇第二個點', 'Choisissez le second point', 'Zweiten Punkt wählen', 'Elige el segundo punto', '2点目を選択'),
  singleDistanceHint: text(
    'One measurement line is active. Drag its circles, save it, or cancel measuring.',
    '当前只有一条测量线。请拖动圆点、命名保存，或取消测量。',
    '當前只有一條測量線。請拖動圓點、命名儲存，或取消測量。',
    'Une seule ligne de mesure est active. Faites glisser ses cercles, enregistrez-la ou annulez la mesure.',
    'Es ist nur eine Messlinie aktiv. Ziehen Sie die Kreise, speichern Sie sie oder brechen Sie die Messung ab.',
    'Solo hay una línea de medición activa. Arrastra sus círculos, guárdala o cancela la medición.',
    '有効な測定線は1本だけです。円をドラッグするか、保存するか、測定をキャンセルしてください。',
  ),
  meshNote: text(
    'Mesh distance · exact value after the native kernel is connected',
    '网格距离（精确值将在原生内核接入后显示）',
    '網格距離（精確值將在原生內核接入後顯示）',
    'Distance maillage · valeur exacte après connexion au noyau natif',
    'Netzabstand · exakter Wert nach Verbindung mit dem nativen Kern',
    'Distancia de malla · valor exacto tras conectar el kernel nativo',
    'メッシュ距離 · ネイティブカーネル接続後に正確な値',
  ),
  demoLoaded: text('Sample assembly loaded', '示例装配已加载', '已載入範例裝配', 'Assemblage exemple chargé', 'Beispiel-Baugruppe geladen', 'Conjunto de ejemplo cargado', 'サンプルアセンブリを読み込みました'),
};

document.documentElement.lang = resolvedLocale;

type NodeKind = 'assembly' | 'part';

interface TreeNode {
  id: string;
  name: string;
  kind: NodeKind;
  children?: TreeNode[];
}

type SnapMode = 'auto' | 'nearest' | 'endpoint' | 'midpoint' | 'center';
type SnapKind = Exclude<SnapMode, 'auto'>;

interface SnapTarget {
  point: THREE.Vector3;
  kind: SnapKind;
  edgeIndex: number;
}

interface PartRecord {
  id: string;
  name: string;
  group: THREE.Group;
  meshes: THREE.Mesh[];
  edges: THREE.LineSegments[];
  edgePoints: Map<number, THREE.Vector3[]>;
  snapTargets: SnapTarget[];
  localTransform: THREE.Matrix4;
  home: THREE.Vector3;
  center: THREE.Vector3;
  direction: THREE.Vector3;
  radius: number;
  explodeScale: number;
}

function materialsOf(mesh: THREE.Mesh): THREE.MeshStandardMaterial[] {
  const material = mesh.material;
  return (Array.isArray(material) ? material : [material]) as THREE.MeshStandardMaterial[];
}

function depthPriority(id: string): number {
  let hash = 2166136261;
  for (let i = 0; i < id.length; i += 1) {
    hash ^= id.charCodeAt(i);
    hash = Math.imul(hash, 16777619);
  }
  return (hash >>> 0) % 8;
}

function enableDepthBias(material: THREE.MeshStandardMaterial): void {
  material.polygonOffset = true;
  material.depthFunc = THREE.LessEqualDepth;
}

const depthBiasForward = new THREE.Vector3();
const depthBiasCenter = new THREE.Vector3();
let depthBiasFrame: number | null = null;

function scheduleDepthBiasUpdate(): void {
  if (depthBiasFrame !== null) return;
  depthBiasFrame = requestAnimationFrame(() => {
    depthBiasFrame = null;
    updatePartDepthBias();
  });
}

function updatePartDepthBias(): void {
  if (allParts.length === 0) return;
  camera.getWorldDirection(depthBiasForward);
  const entries = allParts.map((part) => {
    depthBiasCenter.copy(part.center)
      .addScaledVector(part.direction, part.explodeScale * explodeFactor);
    const viewDepth = depthBiasCenter.sub(camera.position).dot(depthBiasForward);
    return { part, nearestDepth: viewDepth };
  });
  let minDepth = Infinity;
  let maxDepth = -Infinity;
  for (const entry of entries) {
    minDepth = Math.min(minDepth, entry.nearestDepth);
    maxDepth = Math.max(maxDepth, entry.nearestDepth);
  }
  const span = maxDepth - minDepth;
  for (const entry of entries) {
    const nearness = span > 1e-9 ? 1 - (entry.nearestDepth - minDepth) / span : 0.5;
    const tieBreak = (depthPriority(entry.part.id) - 3.5) * 0.005;
    const bias = Math.min(Math.max(nearness + tieBreak, 0), 1);
    for (const mesh of entry.part.meshes) {
      for (const material of materialsOf(mesh)) {
        material.polygonOffsetFactor = -bias;
        material.polygonOffsetUnits = -bias * 3;
      }
    }
    // Coincident surfaces cannot be ordered by depth alone. Move each part by
    // an imperceptible fraction of the model diagonal toward the camera based
    // on its body/front relation. This also works when logarithmic depth writes
    // gl_FragDepth and ignores polygon-offset depth.
    entry.part.group.position
      .copy(entry.part.home)
      .addScaledVector(entry.part.direction, entry.part.explodeScale * explodeFactor)
      .addScaledVector(depthBiasForward, -bias * modelDiagonal * 1e-3);
  }
}

const app = document.querySelector<HTMLDivElement>('#app');
if (!app) throw new Error('missing #app');

const scene = new THREE.Scene();
scene.background = null;

const camera = new THREE.PerspectiveCamera(42, 1, 0.1, 5_000_000);
camera.position.set(260, 210, 300);

const renderer = new THREE.WebGLRenderer({
  antialias: true,
  alpha: true,
  logarithmicDepthBuffer: true,
});
renderer.setClearColor(0x000000, 0);
renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.16;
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
  <div class="measure-picker" id="measurePicker"></div>
  <div class="measure-result" id="measureResult"></div>
  <div class="snap-type" id="snapType"></div>
  <div class="snap-loupe" id="snapLoupe">
    <canvas id="snapLoupeCanvas"></canvas>
    <div class="snap-loupe-crosshair"></div>
    <span class="snap-loupe-label" id="snapLoupeLabel"></span>
  </div>
`;
app.appendChild(hud);

const hintEl = hud.querySelector<HTMLElement>('#hint')!;
const measurePickerEl = hud.querySelector<HTMLElement>('#measurePicker')!;
const measureResultEl = hud.querySelector<HTMLElement>('#measureResult')!;
const snapTypeEl = hud.querySelector<HTMLElement>('#snapType')!;
const snapLoupeEl = hud.querySelector<HTMLElement>('#snapLoupe')!;
const snapLoupeCanvas = hud.querySelector<HTMLCanvasElement>('#snapLoupeCanvas')!;
const snapLoupeLabelEl = hud.querySelector<HTMLElement>('#snapLoupeLabel')!;

const controls = new OrbitControls(camera, renderer.domElement);
controls.enableDamping = true;
controls.dampingFactor = 0.08;
controls.target.set(0, 28, 0);
controls.minDistance = 0.5;
controls.maxDistance = 5_000_000;
controls.maxPolarAngle = Math.PI * 0.98;
controls.addEventListener('change', scheduleDepthBiasUpdate);
controls.update();

scene.add(new THREE.HemisphereLight(0xcfe1ff, 0x2a3442, 1.9));
scene.add(new THREE.AmbientLight(0xffffff, 0.35));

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

const fillLight = new THREE.DirectionalLight(0x8fb4ff, 1.15);
fillLight.position.set(-260, 140, -200);
scene.add(fillLight);

const rimLight = new THREE.DirectionalLight(0xff9a5a, 1.05);
rimLight.position.set(-120, 260, 320);
scene.add(rimLight);

const cameraFill = new THREE.DirectionalLight(0xe8f1ff, 0.85);
cameraFill.target = new THREE.Object3D();
scene.add(cameraFill);
scene.add(cameraFill.target);

const root = new THREE.Group();
root.name = 'AssemView Demo Assembly';
scene.add(root);

const partMap = new Map<string, PartRecord>();
const allParts: PartRecord[] = [];
const pendingPartEdges = new Map<string, string | null>();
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
let sectionBoundsCaptured = false;
let viewerModelComplete = false;
const sectionPlane = new THREE.Plane(new THREE.Vector3(1, 0, 0), 0);
const sectionPoint = new THREE.Vector3();
const sectionNormal = new THREE.Vector3();
const sectionSize = new THREE.Vector3();
let sectionHelper: THREE.Mesh | null = null;
const sectionCapMeshes: THREE.Mesh[] = [];
let sectionCapRebuildTimer: number | null = null;

function clearSectionCaps(): void {
  for (const mesh of sectionCapMeshes) {
    mesh.parent?.remove(mesh);
    mesh.geometry.dispose();
    const material = mesh.material;
    if (Array.isArray(material)) material.forEach((item) => item.dispose());
    else material.dispose();
  }
  sectionCapMeshes.length = 0;
}

function rebuildSectionCaps(): void {
  clearSectionCaps();
  if (!sectionState.enabled || sectionBox.isEmpty()) return;
  root.updateMatrixWorld(true);
  const epsilon = Math.max(modelDiagonal * 1e-6, 1e-5);
  const axis = sectionState.axis;
  const sectionCoordinate = sectionPoint[axis];
  const localBounds = new THREE.Box3();
  const worldBounds = new THREE.Box3();
  for (const part of allParts) {
    if (!part.group.visible) continue;
    for (const mesh of part.meshes) {
      if (!mesh.geometry.boundingBox) mesh.geometry.computeBoundingBox();
      if (!mesh.geometry.boundingBox) continue;
      localBounds.copy(mesh.geometry.boundingBox);
      worldBounds.copy(localBounds).applyMatrix4(mesh.matrixWorld);
      const axisMin = axis === 'x'
        ? worldBounds.min.x
        : axis === 'y'
          ? worldBounds.min.y
          : worldBounds.min.z;
      const axisMax = axis === 'x'
        ? worldBounds.max.x
        : axis === 'y'
          ? worldBounds.max.y
          : worldBounds.max.z;
      if (sectionCoordinate < axisMin - epsilon || sectionCoordinate > axisMax + epsilon) continue;
      const data = buildSectionCapGeometry(mesh.geometry, mesh.matrixWorld, sectionPlane, epsilon);
      if (!data) continue;
      const geometry = new THREE.BufferGeometry();
      geometry.setAttribute('position', new THREE.BufferAttribute(data.positions, 3));
      geometry.setIndex(new THREE.BufferAttribute(data.indices, 1));
      geometry.computeBoundingSphere();
      const source = materialsOf(mesh)[0];
      const capColor = source
        ? source.color.clone().lerp(new THREE.Color(0xcda07b), 0.58)
        : new THREE.Color(0xcda07b);
      const material = new THREE.MeshStandardMaterial({
        color: capColor,
        metalness: 0.04,
        roughness: 0.86,
        side: THREE.DoubleSide,
        polygonOffset: true,
        polygonOffsetFactor: -1,
        polygonOffsetUnits: -1,
      });
      const cap = new THREE.Mesh(geometry, material);
      cap.position.copy(mesh.position);
      cap.quaternion.copy(mesh.quaternion);
      cap.scale.copy(mesh.scale);
      cap.renderOrder = 1;
      cap.castShadow = false;
      cap.receiveShadow = false;
      cap.userData.isSectionCap = true;
      mesh.parent?.add(cap);
      sectionCapMeshes.push(cap);
    }
  }
}

function scheduleSectionCapRebuild(rebuild: boolean = true): void {
  if (sectionCapRebuildTimer !== null) {
    window.clearTimeout(sectionCapRebuildTimer);
    sectionCapRebuildTimer = null;
  }
  if (!sectionState.enabled || !rebuild) {
    clearSectionCaps();
    return;
  }
  sectionCapRebuildTimer = window.setTimeout(() => {
    sectionCapRebuildTimer = null;
    rebuildSectionCaps();
  }, 16);
}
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
  enableDepthBias(material);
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
    snapTargets: [],
    localTransform: new THREE.Matrix4(),
    home: group.position.clone(),
    center: new THREE.Vector3(),
    direction: new THREE.Vector3(0, 1, 0),
    radius: 0,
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

  for (const part of allParts) {
    const box = new THREE.Box3().setFromObject(part.group);
    part.center.copy(box.getCenter(new THREE.Vector3()));
    part.radius = box.getSize(new THREE.Vector3()).length() * 0.5;
    const direction = part.center.clone().sub(modelCenter);
    if (direction.lengthSq() < 1e-7) direction.set(0, 1, 0);
    part.direction.copy(direction.normalize());
    const normalizedDistance = part.center.distanceTo(modelCenter) / modelDiagonal;
    part.explodeScale = modelDiagonal * (0.22 + 0.5 * normalizedDistance);
  }
}

computeExplodeVectors();
scheduleDepthBiasUpdate();

function updateSectionBounds(): void {
  if (!sectionState.enabled || sectionBoundsCaptured || !viewerModelComplete) return;
  sectionBox.makeEmpty();
  for (const part of allParts) {
    if (!part.group.visible || hiddenParts.has(part.id)) continue;
    sectionBox.expandByObject(part.group);
  }
  sectionBoundsCaptured = sectionBox.isEmpty() === false;
}

// --- Visibility ---------------------------------------------------------

const hiddenParts = new Set<string>();
const ghostedParts = new Set<string>();

function applyVisibility(): void {
  for (const part of allParts) {
    part.group.visible = !hiddenParts.has(part.id);
  }
  if (sectionState.enabled) updateSectionPlane();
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

function syncSectionClipping(material: THREE.Material): void {
  const planes = material.clippingPlanes;
  if (sectionState.enabled) {
    const alreadyClipped =
      planes !== null
      && planes.length === 1
      && planes[0] === sectionPlane;
    if (!alreadyClipped) {
      material.clippingPlanes = [sectionPlane];
      material.needsUpdate = true;
    }
    material.clipShadows = true;
  } else if (planes !== null && planes.length > 0) {
    material.clippingPlanes = [];
    material.needsUpdate = true;
  }
}

function applySectionToParts(): void {
  for (const part of allParts) {
    for (const mesh of part.meshes) {
      for (const material of materialsOf(mesh)) syncSectionClipping(material);
    }
    for (const edge of part.edges) {
      syncSectionClipping(edge.material as THREE.LineBasicMaterial);
    }
  }
}

function hideSectionHelper(): void {
  if (sectionHelper) sectionHelper.visible = false;
}

function updateSectionPlane(rebuildCaps: boolean = true): void {
  updateSectionBounds();
  if (sectionBox.isEmpty()) {
    applySectionToParts();
    hideSectionHelper();
    return;
  }

  const min = sectionBox.min;
  const max = sectionBox.max;
  sectionBox.getCenter(sectionPoint);
  if (sectionState.axis === 'x') sectionPoint.x = min.x + (max.x - min.x) * sectionState.offset;
  if (sectionState.axis === 'y') sectionPoint.y = min.y + (max.y - min.y) * sectionState.offset;
  if (sectionState.axis === 'z') sectionPoint.z = min.z + (max.z - min.z) * sectionState.offset;
  sectionNormal.set(
    sectionState.axis === 'x' ? 1 : 0,
    sectionState.axis === 'y' ? 1 : 0,
    sectionState.axis === 'z' ? 1 : 0,
  );
  if (sectionState.flipped) sectionNormal.negate();
  sectionPlane.setFromNormalAndCoplanarPoint(sectionNormal, sectionPoint);
  applySectionToParts();
  scheduleSectionCapRebuild(rebuildCaps);

  if (sectionState.enabled) {
    sectionBox.getSize(sectionSize);
    if (!sectionHelper) {
      const material = new THREE.MeshBasicMaterial({
        color: 0xff8a3d,
        transparent: true,
        opacity: 0.08,
        depthWrite: false,
        side: THREE.DoubleSide,
      });
      sectionHelper = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), material);
      sectionHelper.renderOrder = 3;
      const outline = new THREE.LineSegments(
        new THREE.EdgesGeometry(sectionHelper.geometry),
        new THREE.LineBasicMaterial({
          color: 0xff8a3d,
          transparent: true,
          opacity: 0.82,
          depthTest: false,
          depthWrite: false,
        }),
      );
      outline.renderOrder = 4;
      sectionHelper.add(outline);
      scene.add(sectionHelper);
    }
    sectionHelper.position.copy(sectionPoint);
    if (sectionState.axis === 'x') {
      sectionHelper.rotation.set(0, Math.PI / 2, 0);
      sectionHelper.scale.set(sectionSize.z, sectionSize.y, 1);
    } else if (sectionState.axis === 'y') {
      sectionHelper.rotation.set(-Math.PI / 2, 0, 0);
      sectionHelper.scale.set(sectionSize.x, sectionSize.z, 1);
    } else {
      sectionHelper.rotation.set(0, 0, 0);
      sectionHelper.scale.set(sectionSize.x, sectionSize.y, 1);
    }
    sectionHelper.visible = true;
  } else {
    hideSectionHelper();
  }
}

function setSection(
  enabled: boolean,
  axis: string,
  offset: number,
  flipped: boolean,
  rebuildCaps: boolean = true,
): void {
  const wasEnabled = sectionState.enabled;
  sectionState.enabled = enabled;
  sectionState.axis = axis === 'y' || axis === 'z' ? axis : 'x';
  sectionState.offset = Math.max(0, Math.min(1, offset));
  sectionState.flipped = flipped;
  if (!enabled || !wasEnabled) sectionBoundsCaptured = false;
  updateSectionPlane(rebuildCaps);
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
  scheduleDepthBiasUpdate();
  if (sectionState.enabled) updateSectionPlane();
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
let edgeHighlight: THREE.Mesh | null = null;
let edgePreview: THREE.Mesh | null = null;
let edgePreviewKey = '';
let facePreview: THREE.Mesh | null = null;
let facePreviewKey = '';
let lastEdgePreviewAt = 0;
let measureMode = false;
let measureKind: MeasureKind = 'distance';
let snapMode: SnapMode = 'auto';
type DistancePointKind = SnapKind | 'face' | 'free';
interface DistanceEndpoint {
  point: THREE.Vector3;
  partId: string;
  faceIndex: number;
  kind: DistancePointKind;
  handle: CSS2DObject;
}
interface DistanceMeasurement {
  id: string;
  start: DistanceEndpoint;
  end: DistanceEndpoint;
  line: THREE.Line;
  label: CSS2DObject;
}
interface ActiveDistanceDrag {
  measurement: DistanceMeasurement;
  endpoint: 'start' | 'end';
  pointerId: number;
  plane: THREE.Plane;
  moved: boolean;
}
type AngleEntityKind = 'face' | 'edge';
interface AngleArm {
  point: THREE.Vector3;
  nodeId: string;
  kind: AngleEntityKind | 'free';
  index: number;
  direction: THREE.Vector3;
  length: number;
  handle: CSS2DObject;
}
interface AngleMeasurement {
  id: string;
  vertex: THREE.Vector3;
  vertexHandle: CSS2DObject;
  a: AngleArm;
  b: AngleArm;
  lineA: THREE.Line;
  lineB: THREE.Line;
  label: CSS2DObject;
}
interface ActiveAngleDrag {
  measurement: AngleMeasurement;
  handle: 'vertex' | 'a' | 'b';
  pointerId: number;
  plane: THREE.Plane;
  moved: boolean;
}
const distanceMeasurements: DistanceMeasurement[] = [];
const angleMeasurements: AngleMeasurement[] = [];
let pendingAngleArm: AngleArm | null = null;
let activeAngleDrag: ActiveAngleDrag | null = null;
let angleSequence = 0;
let pendingDistanceStart: DistanceEndpoint | null = null;
let activeDistanceDrag: ActiveDistanceDrag | null = null;
let activeMeasurementPickerDrag: { pointerId: number } | null = null;
let measurementPickerX = window.innerWidth / 2;
let measurementPickerY = window.innerHeight / 2;
let distanceSequence = 0;
let lastDistancePreviewAt = 0;
let lastAnglePreviewAt = 0;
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
  activeDistanceDrag = null;
  activeAngleDrag = null;
  configureNavigationControls();
  while (measureGroup.children.length) {
    const child = measureGroup.children.pop();
    if (!child) continue;
    measureGroup.remove(child);
    disposeMeasurementObject(child);
  }
  distanceMeasurements.length = 0;
  angleMeasurements.length = 0;
  pendingDistanceStart = null;
  pendingAngleArm = null;
  pendingMeasurementStart = null;
  hideSelectionMeasurementResult();
}

function discardPendingMeasurement(): void {
  if (pendingMeasurementStart !== null) {
    const objects = measureGroup.children.slice(pendingMeasurementStart);
    for (const object of objects) {
      measureGroup.remove(object);
      disposeMeasurementObject(object);
    }
  }
  pendingDistanceStart = null;
  pendingAngleArm = null;
  activeDistanceDrag = null;
  activeAngleDrag = null;
  configureNavigationControls();
  pendingMeasurementStart = null;
}

function clearEdgeHighlight(): void {
  if (!edgeHighlight) return;
  scene.remove(edgeHighlight);
  edgeHighlight.geometry.dispose();
  (edgeHighlight.material as THREE.Material).dispose();
  edgeHighlight = null;
}

function makeEdgeView(
  points: THREE.Vector3[],
  color: number,
  opacity: number,
): THREE.Mesh | null {
  if (points.length < 2) return null;
  const curve = new THREE.CatmullRomCurve3(points, false, 'centripetal');
  const radius = Math.max(modelDiagonal * 0.003, 0.15);
  const mesh = new THREE.Mesh(
    new THREE.TubeGeometry(curve, Math.max(points.length * 2, 8), radius, 6, false),
    new THREE.MeshBasicMaterial({
      color,
      depthTest: false,
      transparent: true,
      opacity,
    }),
  );
  mesh.renderOrder = 12;
  mesh.frustumCulled = false;
  return mesh;
}

function highlightEdge(partId: string, edgeIndex: number): void {
  clearEdgeHighlight();
  const part = partMap.get(partId);
  const points = part?.edgePoints.get(edgeIndex);
  if (!points || points.length < 2) return;
  edgeHighlight = makeEdgeView(points, 0xff8a3d, 1);
  if (edgeHighlight) scene.add(edgeHighlight);
}

function clearEdgePreview(): void {
  edgePreviewKey = '';
  if (!edgePreview) return;
  scene.remove(edgePreview);
  edgePreview.geometry.dispose();
  (edgePreview.material as THREE.Material).dispose();
  edgePreview = null;
}

function clearFacePreview(): void {
  facePreviewKey = '';
  if (!facePreview) return;
  facePreview.parent?.remove(facePreview);
  facePreview.geometry.dispose();
  (facePreview.material as THREE.Material).dispose();
  facePreview = null;
}

function previewFace(partId: string, faceIndex: number): boolean {
  const key = `${partId}:${faceIndex}`;
  if (facePreviewKey === key && facePreview) return true;
  clearFacePreview();
  const part = partMap.get(partId);
  if (!part) return false;

  for (const mesh of part.meshes) {
    const ranges = mesh.userData.faceRanges as Uint32Array | undefined;
    const stride = (mesh.userData.faceStride as number | undefined) ?? 3;
    const geometry = mesh.geometry;
    const index = geometry.getIndex();
    if (!ranges || !index) continue;
    for (let i = 0; i < ranges.length; i += stride) {
      if ((ranges[i + 2] ?? -1) !== faceIndex) continue;
      const first = ranges[i] ?? 0;
      const count = ranges[i + 1] ?? 0;
      if (count <= 0) continue;
      const subset = index.array.slice(first * 3, (first + count) * 3);
      const highlightGeometry = new THREE.BufferGeometry();
      const sourcePosition = geometry.getAttribute('position');
      highlightGeometry.setAttribute(
        'position',
        new THREE.BufferAttribute(sourcePosition.array, sourcePosition.itemSize),
      );
      highlightGeometry.setIndex(new THREE.BufferAttribute(subset, 1));
      const material = new THREE.MeshBasicMaterial({
        color: 0xff8a3d,
        transparent: true,
        opacity: 0.3,
        depthTest: false,
        depthWrite: false,
        side: THREE.DoubleSide,
      });
      material.clippingPlanes = sectionState.enabled ? [sectionPlane] : [];
      facePreview = new THREE.Mesh(highlightGeometry, material);
      facePreview.position.copy(mesh.position);
      facePreview.quaternion.copy(mesh.quaternion);
      facePreview.scale.copy(mesh.scale);
      facePreview.renderOrder = 12;
      facePreview.frustumCulled = false;
      mesh.parent?.add(facePreview);
      facePreviewKey = key;
      return true;
    }
  }
  return false;
}

function previewEdge(partId: string, edgeIndex: number): void {
  const key = `${partId}:${edgeIndex}`;
  if (edgePreviewKey === key && edgePreview) return;
  clearEdgePreview();
  const points = partMap.get(partId)?.edgePoints.get(edgeIndex);
  if (!points || points.length < 2) return;
  edgePreview = makeEdgeView(points, 0xff8a3d, 0.92);
  if (edgePreview) {
    edgePreviewKey = key;
    scene.add(edgePreview);
  }
}

let previewKind: 'edge' | 'face' | null = null;

function updateTargetPreview(
  clientX: number,
  clientY: number,
  radius: number,
  suppressed = false,
): 'edge' | 'face' | null {
  if (
    !measureMode
    || (measureKind !== 'edge' && measureKind !== 'angle' && measureKind !== 'face')
    || suppressed
  ) {
    clearEdgePreview();
    clearFacePreview();
    previewKind = null;
    if (!suppressed) hideSnapType();
    return null;
  }
  const now = performance.now();
  if (now - lastEdgePreviewAt < 24) return previewKind;
  lastEdgePreviewAt = now;

  const hit = pick(
    clientX,
    clientY,
    measureKind === 'face' ? 0 : radius,
  );
  if (hit && hit.edgeIndex !== null && measureKind !== 'face') {
    clearFacePreview();
    previewEdge(hit.partId, hit.edgeIndex);
    previewKind = 'edge';
    showSnapType(T.edgeSnap, clientX, clientY);
    return previewKind;
  }
  if (
    hit
    && hit.faceIndex >= 0
    && (measureKind === 'face' || measureKind === 'angle')
    && previewFace(hit.partId, hit.faceIndex)
  ) {
    clearEdgePreview();
    previewKind = 'face';
    showSnapType(T.faceSnap, clientX, clientY);
    return previewKind;
  }

  clearEdgePreview();
  clearFacePreview();
  previewKind = null;
  hideSnapType();
  return null;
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
  const toggle = document.createElement('button');
  toggle.type = 'button';
  toggle.className = 'measure-label-toggle';
  toggle.textContent = '▾';
  toggle.setAttribute('aria-expanded', 'false');
  const content = document.createElement('div');
  content.className = 'measure-label-content';
  const value = document.createElement('span');
  value.className = 'measure-label-value';
  value.textContent = text;
  const detail = document.createElement('span');
  detail.className = 'measure-label-detail';
  content.append(value, detail);
  element.append(toggle, content);
  const stopLabelPointer = (event: Event): void => {
    event.stopPropagation();
  };
  toggle.addEventListener('pointerdown', stopLabelPointer);
  toggle.addEventListener('click', (event) => {
    stopLabelPointer(event);
    const expanded = element.classList.toggle('expanded');
    toggle.textContent = expanded ? '▴' : '▾';
    toggle.setAttribute('aria-expanded', expanded ? 'true' : 'false');
  });
  const label = new CSS2DObject(element);
  label.position.copy(point);
  measureGroup.add(label);
  return label;
}

function updateMeasurementLabel(label: CSS2DObject, value: string, detail: string): void {
  const valueElement = label.element.querySelector<HTMLElement>('.measure-label-value');
  const detailElement = label.element.querySelector<HTMLElement>('.measure-label-detail');
  if (valueElement) valueElement.textContent = value;
  if (detailElement) detailElement.textContent = detail;
}

function makeDragHandle(point: THREE.Vector3): CSS2DObject {
  const element = document.createElement('div');
  element.className = 'measure-handle';
  const handle = new CSS2DObject(element);
  handle.position.copy(point);
  handle.center.set(0.5, 0.5);
  measureGroup.add(handle);
  return handle;
}

function makeDistanceEndpoint(
  point: THREE.Vector3,
  partId: string | null,
  faceIndex: number,
  kind: DistancePointKind,
): DistanceEndpoint {
  return {
    point: point.clone(),
    partId: partId ?? '',
    faceIndex,
    kind,
    handle: makeDragHandle(point),
  };
}

function distanceValue(measurement: DistanceMeasurement): number {
  return measurement.start.point.distanceTo(measurement.end.point);
}

function isExactlyKnownDistance(measurement: DistanceMeasurement): boolean {
  const exactKind = (kind: DistancePointKind): boolean => kind === 'endpoint' || kind === 'center';
  return exactKind(measurement.start.kind) && exactKind(measurement.end.kind);
}

function updateDistanceVisual(measurement: DistanceMeasurement): void {
  const { start, end, line, label } = measurement;
  start.handle.position.copy(start.point);
  end.handle.position.copy(end.point);
  line.geometry.setFromPoints([start.point, end.point]);
  label.position.copy(start.point).lerp(end.point, 0.5);
  updateMeasurementLabel(
    label,
    `${distanceValue(measurement).toFixed(2)} mm`,
    isExactlyKnownDistance(measurement)
      ? text('Exact', '精确', '精確', 'Exact', 'Exakt', 'Exacto', '正確')
      : text('Approx', '近似', '近似', 'Approx.', 'Ungefähr', 'Aprox.', '概算'),
  );
}

function postDistanceMeasurement(measurement: DistanceMeasurement, pending: boolean): void {
  post('measurement', {
    id: measurement.id,
    mode: 'distance',
    value: distanceValue(measurement),
    unit: 'mm',
    exact: isExactlyKnownDistance(measurement),
    pending,
    points: [measurement.start.point.toArray(), measurement.end.point.toArray()],
  });
}

function requestNativeDistance(measurement: DistanceMeasurement): boolean {
  const { start, end } = measurement;
  if (!start.partId || !end.partId || start.faceIndex < 0 || end.faceIndex < 0) return false;
  post('measureRequest', {
    id: measurement.id,
    mode: 'distance',
    a: { nodeId: start.partId, faceIndex: start.faceIndex },
    b: { nodeId: end.partId, faceIndex: end.faceIndex },
  });
  return true;
}

function commitDistanceMeasurement(measurement: DistanceMeasurement): void {
  updateDistanceVisual(measurement);
  // Distance measurements remain a draft until the user names and saves them
  // from the native UI. Dragging the same line produces a new save candidate.
  postDistanceMeasurement(measurement, true);
  requestNativeDistance(measurement);
}

function makeDistanceMeasurement(
  start: DistanceEndpoint,
  end: DistanceEndpoint,
): DistanceMeasurement {
  const line = new THREE.Line(
    new THREE.BufferGeometry().setFromPoints([start.point, end.point]),
    new THREE.LineBasicMaterial({ color: 0xff8a3d, depthTest: false, transparent: true }),
  );
  line.renderOrder = 9;
  measureGroup.add(line);
  const midpoint = start.point.clone().lerp(end.point, 0.5);
  const label = makeLabel(midpoint, '');
  const measurement: DistanceMeasurement = {
    id: `distance-${++distanceSequence}`,
    start,
    end,
    line,
    label,
  };
  distanceMeasurements.push(measurement);
  commitDistanceMeasurement(measurement);
  return measurement;
}

function edgeDirectionAt(
  partId: string,
  edgeIndex: number,
  point: THREE.Vector3,
): THREE.Vector3 {
  const points = partMap.get(partId)?.edgePoints.get(edgeIndex) ?? [];
  let best: { direction: THREE.Vector3; distance: number } | null = null;
  for (let i = 0; i < points.length - 1; i += 1) {
    const start = points[i]!;
    const end = points[i + 1]!;
    const direction = end.clone().sub(start);
    const lengthSq = direction.lengthSq();
    if (lengthSq <= 1e-12) continue;
    const t = Math.min(Math.max(point.clone().sub(start).dot(direction) / lengthSq, 0), 1);
    const closest = start.clone().addScaledVector(direction, t);
    const distance = closest.distanceToSquared(point);
    if (!best || distance < best.distance) {
      best = { direction: direction.normalize(), distance };
    }
  }
  return best?.direction ?? new THREE.Vector3(1, 0, 0);
}

function makeAngleArm(
  point: THREE.Vector3,
  nodeId: string,
  kind: AngleEntityKind | 'free',
  index: number,
  direction: THREE.Vector3 | null,
): AngleArm {
  const resolved = direction?.clone() ?? new THREE.Vector3(1, 0, 0);
  if (resolved.lengthSq() < 1e-12) resolved.set(1, 0, 0);
  resolved.normalize();
  return {
    point: point.clone(),
    nodeId,
    kind,
    index,
    direction: resolved,
    length: 0,
    handle: makeDragHandle(point),
  };
}

function angleBetweenArms(measurement: AngleMeasurement): number {
  return THREE.MathUtils.radToDeg(measurement.a.direction.angleTo(measurement.b.direction));
}

function updateAngleVisual(measurement: AngleMeasurement): void {
  const { vertex, a, b } = measurement;
  a.direction.copy(a.point).sub(vertex);
  b.direction.copy(b.point).sub(vertex);
  if (a.direction.lengthSq() < 1e-12) a.direction.set(1, 0, 0);
  if (b.direction.lengthSq() < 1e-12) b.direction.set(-1, 0, 0);
  a.direction.normalize();
  b.direction.normalize();
  a.length = vertex.distanceTo(a.point);
  b.length = vertex.distanceTo(b.point);
  measurement.vertexHandle.position.copy(vertex);
  a.handle.position.copy(a.point);
  b.handle.position.copy(b.point);
  measurement.lineA.geometry.setFromPoints([vertex, a.point]);
  measurement.lineB.geometry.setFromPoints([vertex, b.point]);

  const bisector = a.direction.clone().add(b.direction);
  if (bisector.lengthSq() < 1e-8) {
    bisector.crossVectors(a.direction, camera.getWorldDirection(new THREE.Vector3()));
  }
  if (bisector.lengthSq() < 1e-8) bisector.copy(a.direction);
  bisector.normalize();
  const labelDistance = Math.max(a.length, b.length) * 1.02;
  measurement.label.position.copy(vertex).addScaledVector(bisector, labelDistance);
  updateMeasurementLabel(
    measurement.label,
    `${angleBetweenArms(measurement).toFixed(2)}°`,
    text('Vertex + 2 arms', '顶点 + 2 条边', '頂點 + 2 條邊', 'Sommet + 2 bras', 'Eckpunkt + 2 Arme', 'Vértice + 2 brazos', '頂点 + 2本のアーム'),
  );
}

function postAngleMeasurement(measurement: AngleMeasurement, pending: boolean): void {
  const angle = angleBetweenArms(measurement);
  post('measurement', {
    id: measurement.id,
    mode: 'angle',
    value: angle,
    unit: 'deg',
    angle,
    exact: false,
    pending,
  });
}

function requestNativeAngle(measurement: AngleMeasurement): boolean {
  const { a, b } = measurement;
  if (a.kind === 'free' || b.kind === 'free' || !a.nodeId || !b.nodeId) return false;
  post('entityMeasureRequest', {
    id: measurement.id,
    mode: 'angle',
    reference: camera.getWorldDirection(new THREE.Vector3()).toArray(),
    a: { nodeId: a.nodeId, kind: a.kind, index: a.index },
    b: { nodeId: b.nodeId, kind: b.kind, index: b.index },
  });
  return true;
}

function commitAngleMeasurement(measurement: AngleMeasurement): void {
  updateAngleVisual(measurement);
  postAngleMeasurement(measurement, true);
  requestNativeAngle(measurement);
}

function makeAngleMeasurement(a: AngleArm, b: AngleArm): AngleMeasurement {
  const vertex = a.point.clone().add(b.point).multiplyScalar(0.5);
  const armLength = Math.max(modelDiagonal * 0.11, a.point.distanceTo(b.point) * 0.65, 1);
  a.length = armLength;
  b.length = armLength;
  const lineMaterial = (): THREE.LineBasicMaterial => new THREE.LineBasicMaterial({
    color: 0xff8a3d,
    depthTest: false,
    transparent: true,
  });
  const lineA = new THREE.Line(new THREE.BufferGeometry(), lineMaterial());
  const lineB = new THREE.Line(new THREE.BufferGeometry(), lineMaterial());
  lineA.renderOrder = 9;
  lineB.renderOrder = 9;
  measureGroup.add(lineA, lineB);
  const vertexHandle = makeDragHandle(vertex);
  vertexHandle.element.classList.add('vertex');
  const label = makeLabel(vertex, '');
  label.element.classList.add('angle-label');
  const measurement: AngleMeasurement = {
    id: `angle-${++angleSequence}`,
    vertex,
    vertexHandle,
    a,
    b,
    lineA,
    lineB,
    label,
  };
  angleMeasurements.push(measurement);
  commitAngleMeasurement(measurement);
  return measurement;
}

function addSnapTarget(
  targets: SnapTarget[],
  seen: Map<string, true>,
  point: THREE.Vector3,
  kind: SnapKind,
  edgeIndex: number,
): void {
  const key = `${kind}:${point.x.toFixed(3)}:${point.y.toFixed(3)}:${point.z.toFixed(3)}`;
  if (seen.has(key)) return;
  seen.set(key, true);
  targets.push({ point: point.clone(), kind, edgeIndex });
}

function polylineMidpoint(points: THREE.Vector3[]): THREE.Vector3 | null {
  if (points.length === 0) return null;
  if (points.length === 1) return points[0]!.clone();
  let total = 0;
  for (let i = 0; i < points.length - 1; i += 1) {
    total += points[i]!.distanceTo(points[i + 1]!);
  }
  if (total <= 1e-9) return points[0]!.clone();
  const halfway = total * 0.5;
  let travelled = 0;
  for (let i = 0; i < points.length - 1; i += 1) {
    const start = points[i]!;
    const end = points[i + 1]!;
    const length = start.distanceTo(end);
    if (travelled + length >= halfway) {
      const t = (halfway - travelled) / Math.max(length, 1e-9);
      return new THREE.Vector3().lerpVectors(start, end, t);
    }
    travelled += length;
  }
  return points[points.length - 1]!.clone();
}

function buildSnapTargets(part: PartRecord, edges: NativeEdge[]): SnapTarget[] {
  const targets: SnapTarget[] = [];
  const seen = new Map<string, true>();
  for (const edge of edges) {
    const points = part.edgePoints.get(edge.i) ?? [];
    if (points.length > 0) {
      addSnapTarget(targets, seen, points[0]!, 'endpoint', edge.i);
      addSnapTarget(targets, seen, points[points.length - 1]!, 'endpoint', edge.i);
    }
    const midpoint = polylineMidpoint(points);
    if (midpoint) addSnapTarget(targets, seen, midpoint, 'midpoint', edge.i);
    if (edge.center && edge.center.length >= 3) {
      const center = new THREE.Vector3(edge.center[0]!, edge.center[1]!, edge.center[2]!)
        .applyMatrix4(part.localTransform);
      addSnapTarget(targets, seen, center, 'center', edge.i);
    }
  }
  return targets;
}

const snapRaycaster = new THREE.Raycaster();
const snapRayDirection = new THREE.Vector3();

function isSectionVisiblePoint(point: THREE.Vector3): boolean {
  if (!sectionState.enabled || sectionBox.isEmpty()) return true;
  const tolerance = Math.max(modelDiagonal * 1e-5, 1e-4);
  return sectionPlane.distanceToPoint(point) >= -tolerance;
}

function visibleMeasurementMeshes(): THREE.Mesh[] {
  const meshes: THREE.Mesh[] = [];
  for (const part of allParts) {
    // Ghosted parts are intentionally see-through and must not occlude edges
    // behind them during measurement picking.
    if (!part.group.visible || ghostedParts.has(part.id)) continue;
    for (const mesh of part.meshes) {
      if (isEffectivelyVisible(mesh)) meshes.push(mesh);
    }
  }
  return meshes;
}

function isSnapPointVisible(point: THREE.Vector3, meshes: THREE.Mesh[]): boolean {
  snapRayDirection.copy(point).sub(camera.position);
  const distance = snapRayDirection.length();
  if (distance < 1e-6) return true;
  snapRayDirection.multiplyScalar(1 / distance);
  snapRaycaster.set(camera.position, snapRayDirection);

  const hits = snapRaycaster.intersectObjects(meshes, false);
  const tolerance = Math.max(modelDiagonal * 1e-4, 1e-4);
  for (const hit of hits) {
    if (hit.distance >= distance - tolerance) break;
    if (!isSectionVisiblePoint(hit.point)) continue;
    return false;
  }
  return true;
}

interface SnapHit {
  point: THREE.Vector3;
  partId: string;
  kind: SnapKind;
  edgeIndex: number;
}

interface SnapCandidate extends SnapHit {
  screenDistance: number;
  depth: number;
  preferred: boolean;
  score: number;
}

function screenSegmentDistance(
  ax: number,
  ay: number,
  bx: number,
  by: number,
  px: number,
  py: number,
): { distance: number; t: number } {
  const dx = bx - ax;
  const dy = by - ay;
  const lengthSquared = dx * dx + dy * dy;
  const t = lengthSquared > 1e-9
    ? Math.min(Math.max(((px - ax) * dx + (py - ay) * dy) / lengthSquared, 0), 1)
    : 0;
  return {
    distance: Math.hypot(px - (ax + dx * t), py - (ay + dy * t)),
    t,
  };
}

function addNearestEdgeCandidate(
  candidates: SnapCandidate[],
  part: PartRecord,
  edgeIndex: number,
  points: THREE.Vector3[],
  rect: DOMRect,
  clientX: number,
  clientY: number,
  threshold: number,
  preferred: boolean,
): void {
  let best: { distance: number; point: THREE.Vector3; depth: number } | null = null;
  const screen = points.map((point) => {
    const projected = point.clone().project(camera);
    return {
      x: (projected.x * 0.5 + 0.5) * rect.width + rect.left,
      y: (-projected.y * 0.5 + 0.5) * rect.height + rect.top,
      z: projected.z,
      visible: projected.z >= -1 && projected.z <= 1,
    };
  });
  for (let i = 0; i < points.length - 1; i += 1) {
    const a = screen[i]!;
    const b = screen[i + 1]!;
    if (!a.visible || !b.visible) continue;
    const closest = screenSegmentDistance(a.x, a.y, b.x, b.y, clientX, clientY);
    if (closest.distance > threshold || (best && closest.distance >= best.distance)) continue;
    const point = new THREE.Vector3().lerpVectors(points[i]!, points[i + 1]!, closest.t);
    if (!isSectionVisiblePoint(point)) continue;
    best = {
      distance: closest.distance,
      point,
      depth: a.z + (b.z - a.z) * closest.t,
    };
  }
  if (!best) return;
  candidates.push({
    point: best.point,
    partId: part.id,
    kind: 'nearest',
    edgeIndex,
    screenDistance: best.distance,
    depth: best.depth,
    preferred,
    score: best.distance + (snapMode === 'auto' ? 8 : 0),
  });
}

function findSnapPoint(
  clientX: number,
  clientY: number,
  threshold = 16,
  preferredPartId: string | null = null,
): SnapHit | null {
  const rect = renderer.domElement.getBoundingClientRect();
  const candidates: SnapCandidate[] = [];
  const biases: Record<SnapKind, number> = {
    endpoint: 0,
    center: 3,
    midpoint: 5,
    nearest: 8,
  };

  const projected = new THREE.Vector3();
  for (const part of allParts) {
    if (!part.group.visible) continue;
    const preferred = preferredPartId === part.id;
    if (snapMode === 'auto' || snapMode === 'nearest') {
      for (const [edgeIndex, points] of part.edgePoints) {
        addNearestEdgeCandidate(
          candidates, part, edgeIndex, points, rect, clientX, clientY, threshold, preferred,
        );
      }
    }
    for (const target of part.snapTargets) {
      if (snapMode !== 'auto' && target.kind !== snapMode) continue;
      if (!isSectionVisiblePoint(target.point)) continue;
      projected.copy(target.point).project(camera);
      if (projected.z < -1 || projected.z > 1) continue;
      const screenX = (projected.x * 0.5 + 0.5) * rect.width + rect.left;
      const screenY = (-projected.y * 0.5 + 0.5) * rect.height + rect.top;
      const screenDistance = Math.hypot(screenX - clientX, screenY - clientY);
      if (screenDistance > threshold) continue;
      candidates.push({
        point: target.point,
        partId: part.id,
        kind: target.kind,
        edgeIndex: target.edgeIndex,
        screenDistance,
        depth: projected.z,
        preferred,
        score: screenDistance + (snapMode === 'auto' ? biases[target.kind] : 0),
      });
    }
  }

  const preferredCandidates = candidates.filter((candidate) => candidate.preferred);
  const preferSamePart = snapMode === 'auto' || snapMode === 'nearest';
  const pool = preferSamePart && preferredCandidates.length > 0 ? preferredCandidates : candidates;
  pool.sort((a, b) => {
    const delta = a.score - b.score;
    if (Math.abs(delta) > 1) return delta;
    return a.depth - b.depth;
  });

  const meshes = visibleMeasurementMeshes();
  for (const candidate of pool.slice(0, 16)) {
    if (isSnapPointVisible(candidate.point, meshes)) {
      return {
        point: candidate.point,
        partId: candidate.partId,
        kind: candidate.kind,
        edgeIndex: candidate.edgeIndex,
      };
    }
  }

  // Explicit snap modes are user intent. Some valid endpoints sit exactly on
  // a triangulated surface, where an occlusion ray can hit the adjacent face
  // first. Fall back to the nearest candidate instead of silently disabling
  // endpoint/midpoint/center snapping.
  const fallback = pool[0];
  if (fallback && snapMode !== 'auto') {
    return {
      point: fallback.point,
      partId: fallback.partId,
      kind: fallback.kind,
      edgeIndex: fallback.edgeIndex,
    };
  }
  return null;
}

function snapLabel(kind: SnapKind): string {
  switch (kind) {
    case 'endpoint': return T.endpointSnap;
    case 'midpoint': return T.midpointSnap;
    case 'center': return T.centerSnap;
    case 'nearest': return T.nearestSnap;
  }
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

const loupeContext = snapLoupeCanvas.getContext('2d');
const loupeCSSSize = 176;
const loupeZoom = 3;

function resizeLoupeCanvas(): void {
  const dpr = Math.min(window.devicePixelRatio || 1, 2);
  const size = Math.round(loupeCSSSize * dpr);
  if (snapLoupeCanvas.width !== size || snapLoupeCanvas.height !== size) {
    snapLoupeCanvas.width = size;
    snapLoupeCanvas.height = size;
  }
}

function updateMeasurementLoupe(
  clientX: number,
  clientY: number,
  snap: SnapHit | null,
  entityKind: 'edge' | 'face' | null = null,
): void {
  if (!measureMode || !loupeContext) {
    snapLoupeEl.classList.remove('on');
    return;
  }
  resizeLoupeCanvas();
  const rect = renderer.domElement.getBoundingClientRect();
  const sourceScaleX = renderer.domElement.width / Math.max(rect.width, 1);
  const sourceScaleY = renderer.domElement.height / Math.max(rect.height, 1);
  const sourceCropX = loupeCSSSize / loupeZoom;
  const sourceCropY = loupeCSSSize / loupeZoom;
  const sourceWidth = sourceCropX * sourceScaleX;
  const sourceHeight = sourceCropY * sourceScaleY;
  const sourceX = (clientX - rect.left) * sourceScaleX - sourceWidth / 2;
  const sourceY = (clientY - rect.top) * sourceScaleY - sourceHeight / 2;

  renderer.render(scene, camera);
  loupeContext.clearRect(0, 0, snapLoupeCanvas.width, snapLoupeCanvas.height);
  loupeContext.fillStyle = '#080b10';
  loupeContext.fillRect(0, 0, snapLoupeCanvas.width, snapLoupeCanvas.height);
  loupeContext.imageSmoothingEnabled = true;
  loupeContext.drawImage(
    renderer.domElement,
    sourceX,
    sourceY,
    sourceWidth,
    sourceHeight,
    0,
    0,
    snapLoupeCanvas.width,
    snapLoupeCanvas.height,
  );

  const safeMargin = 10;
  const left = Math.min(
    Math.max(clientX, loupeCSSSize / 2 + safeMargin),
    window.innerWidth - loupeCSSSize / 2 - safeMargin,
  );
  const proposedTop = clientY > 240 ? clientY - 128 : clientY + 128;
  const top = Math.min(
    Math.max(proposedTop, loupeCSSSize / 2 + safeMargin),
    window.innerHeight - loupeCSSSize / 2 - safeMargin,
  );
  snapLoupeEl.style.left = `${left}px`;
  snapLoupeEl.style.top = `${top}px`;
  snapLoupeLabelEl.textContent = snap
    ? snapLabel(snap.kind)
    : entityKind === 'edge'
      ? T.edgeSnap
      : entityKind === 'face'
        ? T.faceSnap
        : T.freePoint;
  snapLoupeEl.classList.add('on');
}

function hideMeasurementLoupe(): void {
  snapLoupeEl.classList.remove('on');
}

function updateSnapMarker(
  clientX: number,
  clientY: number,
  threshold = 16,
  preferredPartId: string | null = null,
): SnapHit | null {
  if (!measureMode || measureKind !== 'distance') {
    snapMarker.visible = false;
    return null;
  }
  const snap = findSnapPoint(clientX, clientY, threshold, preferredPartId);
  if (!snap) {
    snapMarker.visible = false;
    hideSnapType();
    return null;
  }
  showSnapMarker(snap, clientX, clientY);
  return snap;
}

function showSnapMarker(snap: SnapHit, clientX: number, clientY: number): void {
  snapMarker.position.copy(snap.point);
  snapMarker.scale.setScalar(Math.max(modelDiagonal * 0.004, 0.5));
  const material = snapMarker.material as THREE.MeshBasicMaterial;
  material.color.setHex(
    snap.kind === 'endpoint'
      ? 0x58a6ff
      : snap.kind === 'center'
        ? 0xff66d4
        : snap.kind === 'midpoint'
          ? 0x58e08a
          : 0xffb454,
  );
  snapMarker.visible = true;
  showSnapType(snapLabel(snap.kind), clientX, clientY);
}

function addDistancePoint(
  point: THREE.Vector3,
  partId: string | null,
  faceIndex: number,
  kind: DistancePointKind,
): DistanceMeasurement | null {
  clearEdgeHighlight();
  snapMarker.visible = false;
  if (distanceMeasurements.length > 0) {
    post('status', { message: T.singleDistanceHint });
    return null;
  }
  if (!pendingDistanceStart) {
    beginPendingMeasurement();
    pendingDistanceStart = makeDistanceEndpoint(point, partId, faceIndex, kind);
    if (faceIndex >= 0 && partId) {
      post('inspectRequest', { a: { nodeId: partId, faceIndex } });
    }
    post('status', { message: T.pickSecond });
    return null;
  }

  const start = pendingDistanceStart;
  const end = makeDistanceEndpoint(point, partId, faceIndex, kind);
  pendingDistanceStart = null;
  finishPendingMeasurement();
  return makeDistanceMeasurement(start, end);
}

function addMeasureVertex(
  point: THREE.Vector3,
  partId: string | null,
  snapKind: SnapKind = 'endpoint',
): void {
  addDistancePoint(point, partId, -1, snapKind);
}

function addMeasurePoint(point: THREE.Vector3, partId: string | null, faceIndex: number, nodeId: string | null): void {
  const measurement = addDistancePoint(point, nodeId ?? partId, faceIndex, 'face');
  if (measurement && (measurement.start.faceIndex < 0 || measurement.end.faceIndex < 0)) {
    post('status', { message: T.meshNote });
  }
}

function addAngleEntity(
  point: THREE.Vector3,
  partId: string,
  kind: AngleEntityKind,
  index: number,
  direction: THREE.Vector3 | null = null,
): void {
  clearEdgeHighlight();
  clearEdgePreview();
  clearFacePreview();
  hideSnapType();
  const resolvedDirection = kind === 'edge'
    ? edgeDirectionAt(partId, index, point)
    : direction;
  if (!pendingAngleArm) {
    beginPendingMeasurement();
    pendingAngleArm = makeAngleArm(point, partId, kind, index, resolvedDirection);
    post('status', { message: T.pickSecond });
    return;
  }

  const a = pendingAngleArm;
  const b = makeAngleArm(point, partId, kind, index, resolvedDirection);
  pendingAngleArm = null;
  finishPendingMeasurement();
  makeAngleMeasurement(a, b);
}

function debugVertexMeasure(partId: string = 'root/0/0', startIndex = 0): void {
  const part = partMap.get(partId);
  const endpoints = part?.snapTargets.filter((target) => target.kind === 'endpoint') ?? [];
  if (!part || endpoints.length < startIndex + 2) return;
  addMeasureVertex(endpoints[startIndex]!.point, part.id, 'endpoint');
  addMeasureVertex(endpoints[startIndex + 1]!.point, part.id, 'endpoint');
}

function debugAngleHandles(): void {
  if (angleMeasurements.length > 0) return;
  const part = allParts[0];
  if (!part) return;
  const center = part.center.clone();
  const directionA = new THREE.Vector3(1, 0.25, 0).normalize();
  const directionB = new THREE.Vector3(0, 0.5, 1).normalize();
  const armPointA = center.clone().addScaledVector(directionA, modelDiagonal * 0.12);
  const armPointB = center.clone().addScaledVector(directionB, modelDiagonal * 0.12);
  const a = makeAngleArm(armPointA, '', 'free', -1, directionA);
  const b = makeAngleArm(armPointB, '', 'free', -1, directionB);
  makeAngleMeasurement(a, b);
}

function debugEdgeMeasure(): void {
  highlightEdge('root/0/0', 0);
  post('edgeMeasureRequest', {
    a: { nodeId: 'root/0/0', edgeIndex: 0 },
  });
}

function debugEdgeAnglePick(): void {
  if (angleMeasurements.length > 0 || pendingAngleArm) return;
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

function debugEntityPreview(mode: 'edge' | 'face'): void {
  setMeasureMode(true, mode);
  const rect = renderer.domElement.getBoundingClientRect();
  if (mode === 'edge') {
    for (const part of allParts) {
      for (const points of part.edgePoints.values()) {
        if (points.length !== 2) continue;
        const midpoint = points[0]!.clone().lerp(points[1]!, 0.5);
        const projected = midpoint.project(camera);
        if (projected.z < -1 || projected.z > 1) continue;
        const x = (projected.x * 0.5 + 0.5) * rect.width + rect.left;
        const y = (-projected.y * 0.5 + 0.5) * rect.height + rect.top;
        setMeasurementPickerPosition(x, y);
        const debugHit = pick(x, y, 30);
        if (debugHit?.edgeIndex !== null && debugHit?.edgeIndex !== undefined) {
          previewEdge(debugHit.partId, debugHit.edgeIndex);
          showSnapType(T.edgeSnap, x, y);
          updateMeasurementLoupe(x, y, null, 'edge');
          return;
        }
      }
    }
    for (const part of allParts) {
      for (const target of part.snapTargets) {
        if (target.kind !== 'endpoint') continue;
        const projected = target.point.clone().project(camera);
        if (projected.z < -1 || projected.z > 1) continue;
        const x = (projected.x * 0.5 + 0.5) * rect.width + rect.left;
        const y = (-projected.y * 0.5 + 0.5) * rect.height + rect.top;
        if (x < 0 || x > window.innerWidth || y < 0 || y > window.innerHeight) continue;
        if (pick(x, y, 30)?.edgeIndex !== null) {
          const kind = updateTargetPreview(x, y, 30);
          updateMeasurementLoupe(x, y, null, kind);
          return;
        }
      }
    }
    return;
  }

  for (const part of allParts) {
    if (!part.group.visible) continue;
    const projected = part.center.clone().project(camera);
    if (projected.z < -1 || projected.z > 1) continue;
    const x = (projected.x * 0.5 + 0.5) * rect.width + rect.left;
    const y = (-projected.y * 0.5 + 0.5) * rect.height + rect.top;
    if (pick(x, y, 0)?.faceIndex !== undefined) {
      const kind = updateTargetPreview(x, y, 0);
      updateMeasurementLoupe(x, y, null, kind);
      return;
    }
  }
}

function debugSnapLoupe(): void {
  const rect = renderer.domElement.getBoundingClientRect();
  const projected = new THREE.Vector3();
  for (const part of allParts) {
    for (const target of part.snapTargets) {
      if (target.kind !== 'endpoint') continue;
      projected.copy(target.point).project(camera);
      if (projected.z < -1 || projected.z > 1) continue;
      const clientX = (projected.x * 0.5 + 0.5) * rect.width + rect.left;
      const clientY = (-projected.y * 0.5 + 0.5) * rect.height + rect.top;
      if (clientX < 0 || clientX > window.innerWidth || clientY < 0 || clientY > window.innerHeight) {
        continue;
      }
      if (updateMeasurementPreview(clientX, clientY, 'touch')) return;
    }
  }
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
let activePointerId: number | null = null;
let measurementPreviewFrame: number | null = null;
let pendingMeasurementPreview: { x: number; y: number; pointerType: string } | null = null;
let activeTouchCount = 0;
let navigationGestureActive = false;

interface ProjectedEdgeHit {
  point: THREE.Vector3;
  partId: string;
  edgeIndex: number;
  screenDistance: number;
  depth: number;
}

function projectedEdgeAt(
  clientX: number,
  clientY: number,
  threshold: number,
  preferredPartId: string | null,
  occluderDistance: number | null,
): ProjectedEdgeHit | null {
  const rect = renderer.domElement.getBoundingClientRect();
  const candidates: Array<ProjectedEdgeHit & { preferred: boolean }> = [];

  for (const part of allParts) {
    if (!part.group.visible) continue;
    const preferred = preferredPartId === part.id;
    for (const [edgeIndex, points] of part.edgePoints) {
      if (points.length < 2) continue;
      const screen = points.map((point) => {
        const projected = point.clone().project(camera);
        return {
          x: (projected.x * 0.5 + 0.5) * rect.width + rect.left,
          y: (-projected.y * 0.5 + 0.5) * rect.height + rect.top,
          z: projected.z,
          visible: projected.z >= -1 && projected.z <= 1,
        };
      });
      for (let i = 0; i < points.length - 1; i += 1) {
        const a = screen[i]!;
        const b = screen[i + 1]!;
        if (!a.visible || !b.visible) continue;
        const closest = screenSegmentDistance(a.x, a.y, b.x, b.y, clientX, clientY);
        if (closest.distance > threshold) continue;
        const point = new THREE.Vector3().lerpVectors(points[i]!, points[i + 1]!, closest.t);
        if (!isSectionVisiblePoint(point)) continue;
        candidates.push({
          point,
          partId: part.id,
          edgeIndex,
          screenDistance: closest.distance,
          depth: a.z + (b.z - a.z) * closest.t,
          preferred,
        });
      }
    }
  }

  candidates.sort((a, b) => {
    const scoreA = a.screenDistance - (a.preferred ? 2 : 0);
    const scoreB = b.screenDistance - (b.preferred ? 2 : 0);
    if (Math.abs(scoreA - scoreB) > 0.75) return scoreA - scoreB;
    return a.depth - b.depth;
  });

  const meshes = visibleMeasurementMeshes();
  for (const candidate of candidates.slice(0, 24)) {
    if (isSnapPointVisible(candidate.point, meshes)) return candidate;
  }

  const preferredFallback = candidates.find((candidate) => candidate.preferred);
  if (preferredFallback) return preferredFallback;
  const depthTolerance = Math.max(modelDiagonal * 0.002, 0.05);
  for (const candidate of candidates.slice(0, 12)) {
    const edgeDistance = camera.position.distanceTo(candidate.point);
    if (occluderDistance === null || edgeDistance <= occluderDistance + depthTolerance) {
      return candidate;
    }
  }
  // Silhouette edges often do not produce a mesh ray hit at all. In that
  // case the nearest projected edge is still the visible edge under the
  // selection circle; hidden back edges are excluded whenever a front mesh
  // hit identifies a different preferred part.
  return preferredPartId === null ? (candidates[0] ?? null) : null;
}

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
  const hits = raycaster.intersectObjects(root.children.filter(isEffectivelyVisible), true);
  let meshHit: THREE.Intersection | null = null;
  let edgeHit: THREE.Intersection | null = null;
  let edgeIndex = -1;

  for (const hit of hits) {
    if (!isEffectivelyVisible(hit.object) || hit.object.userData.isSectionCap) continue;
    const partId = hit.object.userData.partId as string | undefined;
    if (!partId || !hit.point) continue;

    if (hit.object.userData.isPickEdge && edgeHit === null) {
      const edgeIds = hit.object.userData.edgeIds as number[] | undefined;
      const candidateIndex = edgeIds
        ? edgeIndexForLineHit(edgeIds, hit.index)
        : null;
      if (candidateIndex !== null) {
        edgeHit = hit;
        edgeIndex = candidateIndex;
      }
      continue;
    }

    if (hit.object instanceof THREE.Mesh && meshHit === null) {
      meshHit = hit;
    }
    if (meshHit && edgeHit) break;
  }

  const depthTolerance = Math.max(worldPerPixel * 4, modelDiagonal * 1e-4);
  const needsProjectedEdgeFallback = edgeRadiusPx > 0
    && (!edgeHit || (meshHit !== null && edgeHit.distance > meshHit.distance + depthTolerance));
  if (needsProjectedEdgeFallback) {
    const projectedEdge = projectedEdgeAt(
      clientX,
      clientY,
      edgeRadiusPx,
      meshHit?.object.userData.partId as string | undefined ?? null,
      meshHit?.distance ?? null,
    );
    if (projectedEdge) {
      return {
        point: projectedEdge.point,
        partId: projectedEdge.partId,
        faceIndex: -1,
        normal: null,
        edgeIndex: projectedEdge.edgeIndex,
      };
    }
  }
  if (
    edgeRadiusPx > 0
    && edgeHit
    && (!meshHit || edgeHit.distance <= meshHit.distance + depthTolerance)
  ) {
    return {
      point: edgeHit.point.clone(),
      partId: edgeHit.object.userData.partId as string,
      faceIndex: -1,
      normal: null,
      edgeIndex,
    };
  }
  if (!meshHit) return null;

  const partId = meshHit.object.userData.partId as string;
  let faceIndex = -1;
  const ranges = meshHit.object.userData.faceRanges as Uint32Array | undefined;
  const stride = (meshHit.object.userData.faceStride as number | undefined) ?? 3;
  const triangleIndex = meshHit.faceIndex ?? -1;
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
  const normal = meshHit.face && meshHit.object
    ? meshHit.face.normal.clone().transformDirection(meshHit.object.matrixWorld).normalize()
    : null;
  return {
    point: meshHit.point.clone(),
    partId,
    faceIndex,
    normal,
    edgeIndex: null,
  };
}

function scheduleMeasurementPreview(
  clientX: number,
  clientY: number,
  pointerType: string,
): void {
  pendingMeasurementPreview = { x: clientX, y: clientY, pointerType };
  if (measurementPreviewFrame !== null) return;
  measurementPreviewFrame = requestAnimationFrame(() => {
    measurementPreviewFrame = null;
    const preview = pendingMeasurementPreview;
    pendingMeasurementPreview = null;
    if (!preview || !measureMode || activePointerId === null) return;
    updateMeasurementPreview(preview.x, preview.y, preview.pointerType);
  });
}

function cancelMeasurementPreview(): void {
  if (measurementPreviewFrame !== null) {
    cancelAnimationFrame(measurementPreviewFrame);
    measurementPreviewFrame = null;
  }
  pendingMeasurementPreview = null;
}

function updateMeasurementPreview(
  clientX: number,
  clientY: number,
  pointerType: string,
): SnapHit | null {
  const threshold = pointerType === 'mouse' ? 20 : 34;
  const surfaceHit = pick(clientX, clientY, 0);
  const snap = measureMode && measureKind === 'distance'
    ? updateSnapMarker(clientX, clientY, threshold, surfaceHit?.partId ?? null)
    : null;
  const entityKind = updateTargetPreview(clientX, clientY, threshold, snap !== null);
  updateMeasurementLoupe(clientX, clientY, snap, entityKind);
  return snap;
}

interface DistanceHandleHit {
  measurement: DistanceMeasurement;
  endpoint: 'start' | 'end';
}

function configureNavigationControls(): void {
  controls.enabled = true;
  controls.touches.ONE = THREE.TOUCH.ROTATE;
  controls.touches.TWO = THREE.TOUCH.DOLLY_PAN;
  controls.mouseButtons.LEFT = THREE.MOUSE.ROTATE;
  controls.mouseButtons.MIDDLE = THREE.MOUSE.DOLLY;
  controls.mouseButtons.RIGHT = THREE.MOUSE.PAN;
}

function distanceHandleAt(
  clientX: number,
  clientY: number,
  pointerType: string,
): DistanceHandleHit | null {
  const rect = renderer.domElement.getBoundingClientRect();
  const threshold = pointerType === 'mouse' ? 14 : 16;
  const projected = new THREE.Vector3();
  let best: { hit: DistanceHandleHit; distance: number } | null = null;

  for (const measurement of distanceMeasurements) {
    for (const endpoint of ['start', 'end'] as const) {
      projected.copy(measurement[endpoint].point).project(camera);
      if (projected.z < -1 || projected.z > 1) continue;
      const screenX = (projected.x * 0.5 + 0.5) * rect.width + rect.left;
      const screenY = (-projected.y * 0.5 + 0.5) * rect.height + rect.top;
      const distance = Math.hypot(screenX - clientX, screenY - clientY);
      if (distance > threshold || (best && distance >= best.distance)) continue;
      best = { hit: { measurement, endpoint }, distance };
    }
  }
  return best?.hit ?? null;
}

function beginDistanceHandleDrag(
  event: PointerEvent,
  hit: DistanceHandleHit,
): void {
  if (event.pointerType === 'mouse' && event.button !== 0) return;
  const endpoint = hit.measurement[hit.endpoint];
  const normal = camera.getWorldDirection(new THREE.Vector3());
  activeDistanceDrag = {
    measurement: hit.measurement,
    endpoint: hit.endpoint,
    pointerId: event.pointerId,
    plane: new THREE.Plane().setFromNormalAndCoplanarPoint(normal, endpoint.point),
    moved: false,
  };
  controls.enabled = false;
  endpoint.handle.element.classList.add('dragging', 'active');
  renderer.domElement.setPointerCapture?.(event.pointerId);
  activesnapMarkerCleanup();
  updateMeasurementLoupe(event.clientX, event.clientY, null);
}

function activesnapMarkerCleanup(): void {
  snapMarker.visible = false;
  hideSnapType();
  hideMeasurementLoupe();
}

function moveDistanceHandleDrag(event: PointerEvent): void {
  if (!activeDistanceDrag || event.pointerId !== activeDistanceDrag.pointerId) return;
  const measurement = activeDistanceDrag.measurement;
  const endpoint = measurement[activeDistanceDrag.endpoint];
  const surfaceHit = pick(event.clientX, event.clientY, 0);

  activeDistanceDrag.moved = true;
  if (surfaceHit) {
    endpoint.point.copy(surfaceHit.point);
    endpoint.partId = surfaceHit.partId;
    endpoint.faceIndex = surfaceHit.faceIndex;
    endpoint.kind = 'face';
    snapMarker.visible = false;
    hideSnapType();
  } else {
    const rect = renderer.domElement.getBoundingClientRect();
    const pointer = new THREE.Vector2(
      ((event.clientX - rect.left) / Math.max(rect.width, 1)) * 2 - 1,
      -((event.clientY - rect.top) / Math.max(rect.height, 1)) * 2 + 1,
    );
    const raycaster = new THREE.Raycaster();
    raycaster.setFromCamera(pointer, camera);
    const point = raycaster.ray.intersectPlane(activeDistanceDrag.plane, new THREE.Vector3());
    if (!point) return;
    endpoint.point.copy(point);
    endpoint.partId = '';
    endpoint.faceIndex = -1;
    endpoint.kind = 'free';
    snapMarker.visible = false;
    hideSnapType();
  }

  snapMarker.visible = false;
  hideSnapType();
  updateMeasurementLoupe(event.clientX, event.clientY, null, surfaceHit ? 'face' : null);
  updateDistanceVisual(measurement);
  const now = performance.now();
  if (now - lastDistancePreviewAt >= 40) {
    lastDistancePreviewAt = now;
    postDistanceMeasurement(measurement, true);
  }
}

function finishDistanceHandleDrag(event: PointerEvent): void {
  if (!activeDistanceDrag || event.pointerId !== activeDistanceDrag.pointerId) return;
  const { measurement, endpoint } = activeDistanceDrag;
  const wasMoved = activeDistanceDrag.moved;
  const distanceEndpoint = measurement[endpoint];
  const surfaceHit = pick(event.clientX, event.clientY, 0);
  const snap = findSnapPoint(
    event.clientX,
    event.clientY,
    event.pointerType === 'mouse' ? 24 : 40,
    surfaceHit?.partId ?? null,
  );
  if (snap) {
    distanceEndpoint.point.copy(snap.point);
    distanceEndpoint.partId = snap.partId;
    distanceEndpoint.faceIndex = -1;
    distanceEndpoint.kind = snap.kind;
  } else if (surfaceHit) {
    distanceEndpoint.point.copy(surfaceHit.point);
    distanceEndpoint.partId = surfaceHit.partId;
    distanceEndpoint.faceIndex = surfaceHit.faceIndex;
    distanceEndpoint.kind = 'face';
  }
  updateDistanceVisual(measurement);
  measurement[endpoint].handle.element.classList.remove('dragging', 'active');
  activeDistanceDrag = null;
  configureNavigationControls();
  renderer.domElement.releasePointerCapture?.(event.pointerId);
  snapMarker.visible = false;
  hideSnapType();
  if (wasMoved) hideMeasurementLoupe();
  lastDistancePreviewAt = 0;
  commitDistanceMeasurement(measurement);
}

function setMeasurementPickerPosition(clientX: number, clientY: number): void {
  measurementPickerX = Math.min(Math.max(clientX, 32), window.innerWidth - 32);
  measurementPickerY = Math.min(Math.max(clientY, 32), window.innerHeight - 32);
  measurePickerEl.style.left = `${measurementPickerX}px`;
  measurePickerEl.style.top = `${measurementPickerY}px`;
  positionSelectionMeasurementResult();
}

function positionSelectionMeasurementResult(): void {
  measureResultEl.style.left = `${measurementPickerX}px`;
  measureResultEl.style.top = `${measurementPickerY + 44}px`;
}

function hideSelectionMeasurementResult(): void {
  measureResultEl.classList.remove('on');
}

function setSelectionMeasurementResult(text: string): void {
  if (!measureMode || (measureKind !== 'edge' && measureKind !== 'face')) {
    hideSelectionMeasurementResult();
    return;
  }
  measureResultEl.textContent = text;
  positionSelectionMeasurementResult();
  measureResultEl.classList.add('on');
}

function refreshMeasurementPickerTarget(): void {
  if (!measureMode || (measureKind !== 'edge' && measureKind !== 'face')) return;
  updateTargetPreview(
    measurementPickerX,
    measurementPickerY,
    measureKind === 'edge' ? 32 : 0,
  );
}

function syncMeasurementPicker(): void {
  const visible = measureMode && (measureKind === 'edge' || measureKind === 'face');
  measurePickerEl.classList.toggle('on', visible);
  measurePickerEl.classList.remove('dragging');
  if (!visible) {
    activeMeasurementPickerDrag = null;
    hideSelectionMeasurementResult();
    clearEdgePreview();
    clearFacePreview();
    return;
  }
  if (!measurePickerEl.style.left || !measurePickerEl.style.top) {
    setMeasurementPickerPosition(window.innerWidth / 2, window.innerHeight / 2);
  }
  refreshMeasurementPickerTarget();
}

function measurementPickerHit(clientX: number, clientY: number, pointerType: string): boolean {
  if (!measureMode || (measureKind !== 'edge' && measureKind !== 'face')) return false;
  const radius = pointerType === 'mouse' ? 32 : 36;
  return Math.hypot(clientX - measurementPickerX, clientY - measurementPickerY) <= radius;
}

function beginMeasurementPickerDrag(event: PointerEvent): void {
  if (event.pointerType === 'mouse' && event.button !== 0) return;
  activeMeasurementPickerDrag = { pointerId: event.pointerId };
  controls.enabled = false;
  measurePickerEl.classList.add('dragging');
  renderer.domElement.setPointerCapture?.(event.pointerId);
  snapMarker.visible = false;
  hideSnapType();
  hideMeasurementLoupe();
  hideSelectionMeasurementResult();
}

function moveMeasurementPickerDrag(event: PointerEvent): void {
  if (!activeMeasurementPickerDrag || event.pointerId !== activeMeasurementPickerDrag.pointerId) return;
  setMeasurementPickerPosition(event.clientX, event.clientY);
  hideSelectionMeasurementResult();
  refreshMeasurementPickerTarget();
}

function finishMeasurementPickerDrag(event: PointerEvent, commit: boolean): void {
  if (!activeMeasurementPickerDrag || event.pointerId !== activeMeasurementPickerDrag.pointerId) return;
  activeMeasurementPickerDrag = null;
  controls.enabled = true;
  measurePickerEl.classList.remove('dragging');
  renderer.domElement.releasePointerCapture?.(event.pointerId);
  snapMarker.visible = false;
  hideSnapType();
  hideMeasurementLoupe();
  hideSelectionMeasurementResult();
  if (!commit) {
    clearEdgePreview();
    clearFacePreview();
    return;
  }

  const hit = pick(
    event.clientX,
    event.clientY,
    measureKind === 'edge' ? (event.pointerType === 'mouse' ? 22 : 40) : 0,
  );
  if (measureKind === 'edge' && hit && hit.edgeIndex !== null) {
    highlightEdge(hit.partId, hit.edgeIndex);
    post('edgeMeasureRequest', {
      a: { nodeId: hit.partId, edgeIndex: hit.edgeIndex },
    });
  } else if (measureKind === 'face' && hit && hit.faceIndex >= 0) {
    post('inspectRequest', {
      a: { nodeId: hit.partId, faceIndex: hit.faceIndex },
    });
  }
  clearEdgePreview();
  clearFacePreview();
}

interface AngleHandleHit {
  measurement: AngleMeasurement;
  handle: 'vertex' | 'a' | 'b';
}

function angleHandleAt(
  clientX: number,
  clientY: number,
  pointerType: string,
): AngleHandleHit | null {
  const rect = renderer.domElement.getBoundingClientRect();
  const threshold = pointerType === 'mouse' ? 18 : 28;
  const projected = new THREE.Vector3();
  let best: { hit: AngleHandleHit; distance: number } | null = null;

  for (const measurement of angleMeasurements) {
    const points = {
      vertex: measurement.vertex,
      a: measurement.a.point,
      b: measurement.b.point,
    };
    for (const handle of ['vertex', 'a', 'b'] as const) {
      projected.copy(points[handle]).project(camera);
      if (projected.z < -1 || projected.z > 1) continue;
      const screenX = (projected.x * 0.5 + 0.5) * rect.width + rect.left;
      const screenY = (-projected.y * 0.5 + 0.5) * rect.height + rect.top;
      const distance = Math.hypot(screenX - clientX, screenY - clientY);
      if (distance > threshold || (best && distance >= best.distance)) continue;
      best = { hit: { measurement, handle }, distance };
    }
  }
  return best?.hit ?? null;
}

function beginAngleHandleDrag(event: PointerEvent, hit: AngleHandleHit): void {
  if (event.pointerType === 'mouse' && event.button !== 0) return;
  const point = hit.handle === 'vertex'
    ? hit.measurement.vertex
    : hit.measurement[hit.handle].point;
  activeAngleDrag = {
    measurement: hit.measurement,
    handle: hit.handle,
    pointerId: event.pointerId,
    plane: new THREE.Plane().setFromNormalAndCoplanarPoint(
      camera.getWorldDirection(new THREE.Vector3()),
      point,
    ),
    moved: false,
  };
  controls.enabled = false;
  const handle = hit.handle === 'vertex'
    ? hit.measurement.vertexHandle
    : hit.measurement[hit.handle].handle;
  handle.element.classList.add('dragging');
  renderer.domElement.setPointerCapture?.(event.pointerId);
  snapMarker.visible = false;
  hideSnapType();
  hideMeasurementLoupe();
  updateMeasurementLoupe(event.clientX, event.clientY, null);
}

function pointerOnPlane(clientX: number, clientY: number, plane: THREE.Plane): THREE.Vector3 | null {
  const rect = renderer.domElement.getBoundingClientRect();
  const pointer = new THREE.Vector2(
    ((clientX - rect.left) / Math.max(rect.width, 1)) * 2 - 1,
    -((clientY - rect.top) / Math.max(rect.height, 1)) * 2 + 1,
  );
  const raycaster = new THREE.Raycaster();
  raycaster.setFromCamera(pointer, camera);
  return raycaster.ray.intersectPlane(plane, new THREE.Vector3());
}

function angleSnapAt(event: PointerEvent): SnapHit | null {
  const surfaceHit = pick(event.clientX, event.clientY, 0);
  return findSnapPoint(
    event.clientX,
    event.clientY,
    event.pointerType === 'mouse' ? 24 : 40,
    surfaceHit?.partId ?? null,
  );
}

function showAngleSnapFeedback(snap: SnapHit | null, event: PointerEvent): void {
  clearFacePreview();
  clearEdgePreview();
  if (!snap) {
    snapMarker.visible = false;
    clearEdgeHighlight();
    hideSnapType();
    updateMeasurementLoupe(event.clientX, event.clientY, null);
    return;
  }
  showSnapMarker(snap, event.clientX, event.clientY);
  if (snap.edgeIndex >= 0) {
    highlightEdge(snap.partId, snap.edgeIndex);
  }
  updateMeasurementLoupe(event.clientX, event.clientY, snap, 'edge');
}

function clearAngleSnapFeedback(): void {
  snapMarker.visible = false;
  hideSnapType();
  hideMeasurementLoupe();
  clearEdgeHighlight();
  clearEdgePreview();
  clearFacePreview();
}

function moveAngleHandleDrag(event: PointerEvent): void {
  if (!activeAngleDrag || event.pointerId !== activeAngleDrag.pointerId) return;
  const measurement = activeAngleDrag.measurement;
  activeAngleDrag.moved = true;
  const snap = angleSnapAt(event);
  const point = snap?.point
    ?? pointerOnPlane(event.clientX, event.clientY, activeAngleDrag.plane);
  if (!point) return;

  if (activeAngleDrag.handle === 'vertex') {
    measurement.vertex.copy(point);
  } else {
    const arm = measurement[activeAngleDrag.handle];
    arm.point.copy(point);
    arm.nodeId = snap?.partId ?? '';
    arm.kind = snap ? 'edge' : 'free';
    arm.index = snap?.edgeIndex ?? -1;
  }

  showAngleSnapFeedback(snap, event);
  updateAngleVisual(measurement);
  const now = performance.now();
  if (now - lastAnglePreviewAt >= 40) {
    lastAnglePreviewAt = now;
    postAngleMeasurement(measurement, true);
  }
}

function snapAngleHandleOnRelease(
  measurement: AngleMeasurement,
  handle: 'vertex' | 'a' | 'b',
  event: PointerEvent,
): void {
  const snap = angleSnapAt(event);
  if (snap) {
    if (handle === 'vertex') {
      measurement.vertex.copy(snap.point);
    } else {
      const arm = measurement[handle];
      arm.point.copy(snap.point);
      arm.nodeId = snap.partId;
      arm.kind = 'edge';
      arm.index = snap.edgeIndex;
    }
  }
  updateAngleVisual(measurement);
}

function finishAngleHandleDrag(event: PointerEvent): void {
  if (!activeAngleDrag || event.pointerId !== activeAngleDrag.pointerId) return;
  const { measurement, handle } = activeAngleDrag;
  const handleObject = handle === 'vertex' ? measurement.vertexHandle : measurement[handle].handle;
  handleObject.element.classList.remove('dragging');
  activeAngleDrag = null;
  configureNavigationControls();
  renderer.domElement.releasePointerCapture?.(event.pointerId);
  snapMarker.visible = false;
  snapAngleHandleOnRelease(measurement, handle, event);
  clearAngleSnapFeedback();
  lastAnglePreviewAt = 0;
  commitAngleMeasurement(measurement);
}

renderer.domElement.addEventListener('pointerdown', (event) => {
  if (!event.isPrimary) return;
  const hit = distanceHandleAt(event.clientX, event.clientY, event.pointerType);
  if (hit) {
    event.preventDefault();
    event.stopImmediatePropagation();
    beginDistanceHandleDrag(event, hit);
    return;
  }
  const angleHit = angleHandleAt(event.clientX, event.clientY, event.pointerType);
  if (angleHit) {
    event.preventDefault();
    event.stopImmediatePropagation();
    beginAngleHandleDrag(event, angleHit);
    return;
  }
  if (measurementPickerHit(event.clientX, event.clientY, event.pointerType)) {
    event.preventDefault();
    event.stopImmediatePropagation();
    beginMeasurementPickerDrag(event);
  }
}, { capture: true });

renderer.domElement.addEventListener('pointermove', (event) => {
  if (activeDistanceDrag && event.pointerId === activeDistanceDrag.pointerId) {
    event.preventDefault();
    event.stopImmediatePropagation();
    moveDistanceHandleDrag(event);
    return;
  }
  if (activeMeasurementPickerDrag && event.pointerId === activeMeasurementPickerDrag.pointerId) {
    event.preventDefault();
    event.stopImmediatePropagation();
    moveMeasurementPickerDrag(event);
    return;
  }
  if (activeAngleDrag && event.pointerId === activeAngleDrag.pointerId) {
    event.preventDefault();
    event.stopImmediatePropagation();
    moveAngleHandleDrag(event);
  }
}, { capture: true });

renderer.domElement.addEventListener('pointerup', (event) => {
  if (activeDistanceDrag && event.pointerId === activeDistanceDrag.pointerId) {
    event.preventDefault();
    event.stopImmediatePropagation();
    finishDistanceHandleDrag(event);
    return;
  }
  if (activeMeasurementPickerDrag && event.pointerId === activeMeasurementPickerDrag.pointerId) {
    event.preventDefault();
    event.stopImmediatePropagation();
    finishMeasurementPickerDrag(event, true);
    return;
  }
  if (activeAngleDrag && event.pointerId === activeAngleDrag.pointerId) {
    event.preventDefault();
    event.stopImmediatePropagation();
    finishAngleHandleDrag(event);
  }
}, { capture: true });

renderer.domElement.addEventListener('pointercancel', (event) => {
  if (activeDistanceDrag && event.pointerId === activeDistanceDrag.pointerId) {
    event.preventDefault();
    event.stopImmediatePropagation();
    finishDistanceHandleDrag(event);
    return;
  }
  if (activeMeasurementPickerDrag && event.pointerId === activeMeasurementPickerDrag.pointerId) {
    event.preventDefault();
    event.stopImmediatePropagation();
    finishMeasurementPickerDrag(event, false);
    return;
  }
  if (activeAngleDrag && event.pointerId === activeAngleDrag.pointerId) {
    event.preventDefault();
    event.stopImmediatePropagation();
    finishAngleHandleDrag(event);
  }
}, { capture: true });

renderer.domElement.addEventListener('pointerdown', (event) => {
  if (event.pointerType === 'mouse' && event.button !== 0) return;

  if (event.pointerType === 'touch') {
    activeTouchCount += 1;
    if (activeTouchCount >= 2) {
      navigationGestureActive = true;
      cancelMeasurementPreview();
      pointerDownAt = null;
      activePointerId = null;
      snapMarker.visible = false;
      clearEdgePreview();
      clearFacePreview();
      hideSnapType();
      hideMeasurementLoupe();
      return;
    }
  }

  if (!event.isPrimary) return;
  pointerDownAt = { x: event.clientX, y: event.clientY };
  if (!measureMode) return;
  if (
    measureKind === 'distance'
    || measureKind === 'angle'
    || measureKind === 'edge'
    || measureKind === 'face'
  ) return;

  activePointerId = event.pointerId;
  renderer.domElement.setPointerCapture?.(event.pointerId);
  scheduleMeasurementPreview(event.clientX, event.clientY, event.pointerType);
  event.preventDefault();
});

renderer.domElement.addEventListener('pointermove', (event) => {
  if (navigationGestureActive) return;
  if (!measureMode) return;
  if (
    measureKind === 'distance'
    || measureKind === 'angle'
    || measureKind === 'edge'
    || measureKind === 'face'
  ) return;
  if (activePointerId === event.pointerId) {
    if (
      pointerDownAt
      && Math.hypot(event.clientX - pointerDownAt.x, event.clientY - pointerDownAt.y) > 8
    ) {
      cancelMeasurementPreview();
      snapMarker.visible = false;
      clearEdgePreview();
      clearFacePreview();
      hideSnapType();
      hideMeasurementLoupe();
      event.preventDefault();
      return;
    }
    scheduleMeasurementPreview(event.clientX, event.clientY, event.pointerType);
    event.preventDefault();
    return;
  }
  if (event.pointerType === 'mouse' && activePointerId === null) {
    updateTargetPreview(event.clientX, event.clientY, 20);
  }
});

renderer.domElement.addEventListener('pointerleave', () => {
  if (activePointerId !== null) return;
  snapMarker.visible = false;
  clearEdgePreview();
  clearFacePreview();
  hideSnapType();
  hideMeasurementLoupe();
});

renderer.domElement.addEventListener('pointerup', (event) => {
  if (event.pointerType === 'touch') {
    activeTouchCount = Math.max(0, activeTouchCount - 1);
    if (navigationGestureActive) {
      if (activeTouchCount === 0) navigationGestureActive = false;
      cancelMeasurementPreview();
      pointerDownAt = null;
      activePointerId = null;
      clearEdgePreview();
      clearFacePreview();
      hideSnapType();
      hideMeasurementLoupe();
      return;
    }
  }
  if (!pointerDownAt) return;
  const moved = Math.hypot(event.clientX - pointerDownAt.x, event.clientY - pointerDownAt.y);
  const wasMeasurePointer = activePointerId === event.pointerId;
  cancelMeasurementPreview();
  pointerDownAt = null;
  activePointerId = null;
  renderer.domElement.releasePointerCapture?.(event.pointerId);
  clearEdgePreview();
  clearFacePreview();
  hideSnapType();
  hideMeasurementLoupe();
  if (moved > 8) return;
  if (measureMode && (measureKind === 'distance' || measureKind === 'angle')) return;

  if (measureMode && !wasMeasurePointer) return;
  const edgeRadius = measureMode && (measureKind === 'edge' || measureKind === 'angle')
    ? (event.pointerType === 'mouse' ? 16 : 36)
    : 0;
  const hit = pick(event.clientX, event.clientY, edgeRadius);
  if (!hit) {
    if (!measureMode) selectPart(null);
    return;
  }

  if (!measureMode) {
    selectPart(hit.partId);
    return;
  }

  const action = resolveMeasurementPick(measureKind, {
    snapAvailable: false,
    edgeIndex: hit.edgeIndex,
    faceIndex: hit.faceIndex,
  });

  switch (action) {
    case 'vertex':
      // Vertex snaps are handled above before ray picking.
      break;
    case 'edge':
      if (hit.edgeIndex !== null) {
        highlightEdge(hit.partId, hit.edgeIndex);
        if (measureKind === 'angle') {
          addAngleEntity(hit.point, hit.partId, 'edge', hit.edgeIndex);
        } else {
          post('edgeMeasureRequest', {
            a: { nodeId: hit.partId, edgeIndex: hit.edgeIndex },
          });
        }
      }
      break;
    case 'face':
      if (hit.faceIndex >= 0) {
        if (measureKind === 'face') {
          post('inspectRequest', {
            a: { nodeId: hit.partId, faceIndex: hit.faceIndex },
          });
        } else if (measureKind === 'angle') {
          addAngleEntity(hit.point, hit.partId, 'face', hit.faceIndex, hit.normal);
        } else {
          addMeasurePoint(hit.point, hit.partId, hit.faceIndex, hit.partId);
        }
      }
      break;
    case 'none':
      break;
  }
});

renderer.domElement.addEventListener('pointercancel', (event) => {
  if (event.pointerType === 'touch') {
    activeTouchCount = Math.max(0, activeTouchCount - 1);
    if (activeTouchCount === 0) navigationGestureActive = false;
  }
  cancelMeasurementPreview();
  pointerDownAt = null;
  activePointerId = null;
  snapMarker.visible = false;
  clearEdgePreview();
  clearFacePreview();
  hideSnapType();
  hideMeasurementLoupe();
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
  viewerModelComplete = false;
  sectionBox.makeEmpty();
  sectionBoundsCaptured = false;
  clearSectionCaps();
  while (root.children.length > 0) {
    const child = root.children[0];
    root.remove(child);
    disposeGroup(child);
  }
  allParts.length = 0;
  partMap.clear();
  pendingPartEdges.clear();
  hiddenParts.clear();
  ghostedParts.clear();
  nodeIndex.clear();
  selectedId = null;
  clearMeasurement();
  hideSectionHelper();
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
  transform?: number[];
}

interface NativeEdge {
  i: number;
  length: number;
  points: number[][];
  center?: number[];
  radius?: number;
}

function applyPartEdges(part: PartRecord, edgesJSON?: string | null): void {
  for (const child of [...part.group.children]) {
    if (!child.userData.isPickEdge) continue;
    part.group.remove(child);
    if (child instanceof THREE.LineSegments) {
      child.geometry.dispose();
      (child.material as THREE.Material).dispose();
    }
  }
  part.edgePoints.clear();
  part.snapTargets = [];

  if (!edgesJSON) return;
  try {
    const edgeData = JSON.parse(edgesJSON) as { edges: NativeEdge[] };
    const positions: number[] = [];
    const edgeIds: number[] = [];
    for (const edge of edgeData.edges) {
      const transformedPoints = edge.points.map((point) =>
        new THREE.Vector3(point[0]!, point[1]!, point[2]!).applyMatrix4(part.localTransform),
      );
      part.edgePoints.set(edge.i, transformedPoints);
      for (let j = 0; j < transformedPoints.length - 1; j += 1) {
        const a = transformedPoints[j]!;
        const b = transformedPoints[j + 1]!;
        positions.push(a.x, a.y, a.z, b.x, b.y, b.z);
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
      pickLine.userData.partId = part.id;
      pickLine.userData.edgeIds = edgeIds;
      pickLine.frustumCulled = false;
      part.group.add(pickLine);
    }
    part.snapTargets = buildSnapTargets(part, edgeData.edges);
  } catch (error) {
    console.debug('[assemview] edge data skipped', error);
  }
}

function setPartEdges(id: string, edgesJSON: string | null): void {
  const part = partMap.get(id);
  if (part) {
    applyPartEdges(part, edgesJSON);
  } else {
    pendingPartEdges.set(id, edgesJSON);
  }
}

function createPartGroup(
  id: string,
  name: string,
  parsed: ReturnType<typeof parseAssemViewMesh>,
  color: THREE.Color,
  edgesJSON?: string,
  transform?: number[],
): PartRecord {
  const localTransform = Array.isArray(transform) && transform.length === 16
    ? new THREE.Matrix4().fromArray(transform)
    : new THREE.Matrix4();
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.BufferAttribute(parsed.positions, 3));
  geometry.setIndex(new THREE.BufferAttribute(parsed.indices, 1));
  geometry.applyMatrix4(localTransform);
  geometry.computeVertexNormals();
  geometry.computeBoundingBox();
  geometry.computeBoundingSphere();

  const baseMaterial = new THREE.MeshStandardMaterial({
    color,
    metalness: 0.18,
    roughness: 0.56,
    side: THREE.FrontSide,
  });
  enableDepthBias(baseMaterial);
  const materials: THREE.MeshStandardMaterial[] = [baseMaterial];
  const materialByColor = new Map<number, number>();
  const mergedGroups: Array<{ start: number; count: number; materialIndex: number }> = [];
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
          // OCCT exposes Quantity_Color components in linear RGB space, and
          // THREE.Color(r, g, b) already treats its inputs as linear.
          color: new THREE.Color(r, g, b),
          metalness: 0.18,
          roughness: 0.56,
          side: THREE.FrontSide,
        });
        enableDepthBias(faceMaterial);
        existing = materials.length;
        materials.push(faceMaterial);
        materialByColor.set(packed, existing);
      }
      materialIndex = existing;
    }

    const previous = mergedGroups.at(-1);
    if (
      previous
      && previous.materialIndex === materialIndex
      && previous.start + previous.count === first
    ) {
      previous.count += count;
    } else {
      mergedGroups.push({ start: first, count, materialIndex });
    }
  }

  if (materials.length > 1) {
    for (const group of mergedGroups) {
      geometry.addGroup(group.start * 3, group.count * 3, group.materialIndex);
    }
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
    edgePoints: new Map<number, THREE.Vector3[]>(),
    snapTargets: [],
    localTransform,
    home: group.position.clone(),
    center: new THREE.Vector3(),
    direction: new THREE.Vector3(0, 1, 0),
    radius: 0,
    explodeScale: 0,
  };
  partMap.set(id, record);
  allParts.push(record);
  applyPartEdges(record, pendingPartEdges.get(id) ?? edgesJSON);
  pendingPartEdges.delete(id);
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
      ? new THREE.Color(def.color[0], def.color[1], def.color[2])
      : new THREE.Color(palette[allParts.length % palette.length]!);
    createPartGroup(def.id, def.name, parsed, color, def.edges, def.transform);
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
  viewerModelComplete = true;
  computeExplodeVectors();
  updateSectionPlane();
  frameAll();
  scheduleDepthBiasUpdate();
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

function setMeasureMode(enabled: boolean, mode: string = 'distance'): void {
  const previousMode = measureKind;
  const wasMeasuring = measureMode;
  measureMode = enabled;
  measureKind = mode === 'distance' || mode === 'angle' || mode === 'edge' || mode === 'face' ? mode : 'distance';
  configureNavigationControls();
  activeTouchCount = 0;
  navigationGestureActive = false;
  clearEdgePreview();
  clearFacePreview();
  snapMarker.visible = false;
  hideSnapType();
  hideMeasurementLoupe();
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
  syncMeasurementPicker();
  if (!enabled || (wasMeasuring && previousMode !== measureKind)) {
    clearMeasurement();
    clearEdgeHighlight();
    clearEdgePreview();
    clearFacePreview();
    snapMarker.visible = false;
    hideSnapType();
    hideMeasurementLoupe();
    cancelMeasurementPreview();
    pointerDownAt = null;
    activePointerId = null;
  }
  if (enabled && measureKind === 'distance') {
    beginDistanceMeasurement();
  } else if (enabled && measureKind === 'angle') {
    beginAngleMeasurement();
  }
}

function beginDistanceMeasurement(): void {
  if (measureKind !== 'distance') return;
  if (distanceMeasurements.length > 0) return;
  discardPendingMeasurement();
  pendingDistanceStart = null;
  clearEdgeHighlight();
  snapMarker.visible = false;
  hideSnapType();
  hideMeasurementLoupe();

  const rect = renderer.domElement.getBoundingClientRect();
  const startX = rect.left + rect.width * 0.34;
  const endX = rect.left + rect.width * 0.66;
  const centerY = rect.top + rect.height * 0.5;
  const center = visibleModelBox()?.getCenter(new THREE.Vector3()) ?? controls.target.clone();
  const plane = new THREE.Plane().setFromNormalAndCoplanarPoint(
    camera.getWorldDirection(new THREE.Vector3()),
    center,
  );
  const endpointAt = (clientX: number, clientY: number): DistanceEndpoint => {
    const hit = pick(clientX, clientY, 0);
    if (hit) {
      return makeDistanceEndpoint(
        hit.point,
        hit.partId,
        hit.faceIndex,
        hit.faceIndex >= 0 ? 'face' : 'free',
      );
    }
    const point = pointerOnPlane(clientX, clientY, plane)
      ?? center.clone().add(new THREE.Vector3().setFromMatrixColumn(camera.matrixWorld, 0));
    return makeDistanceEndpoint(point, null, -1, 'free');
  };

  makeDistanceMeasurement(
    endpointAt(startX, centerY),
    endpointAt(endX, centerY),
  );
  post('status', { message: T.measureHint });
}

function beginAngleMeasurement(): void {
  if (measureKind !== 'angle') return;
  if (angleMeasurements.length > 0) return;
  discardPendingMeasurement();
  pendingAngleArm = null;
  clearEdgeHighlight();
  snapMarker.visible = false;
  hideSnapType();
  hideMeasurementLoupe();

  const center = visibleModelBox()?.getCenter(new THREE.Vector3()) ?? controls.target.clone();
  const right = new THREE.Vector3().setFromMatrixColumn(camera.matrixWorld, 0).normalize();
  const up = new THREE.Vector3().setFromMatrixColumn(camera.matrixWorld, 1).normalize();
  const offset = Math.max(modelDiagonal * 0.12, 1);
  const directionA = right.clone().multiplyScalar(-1).addScaledVector(up, 0.42).normalize();
  const directionB = right.clone().addScaledVector(up, 0.18).normalize();
  const a = makeAngleArm(
    center.clone().addScaledVector(directionA, offset),
    '',
    'free',
    -1,
    directionA,
  );
  const b = makeAngleArm(
    center.clone().addScaledVector(directionB, offset),
    '',
    'free',
    -1,
    directionB,
  );
  makeAngleMeasurement(a, b);
  post('status', { message: T.angleHint });
}

function debugEdgePreview(): void {
  debugEntityPreview('edge');
}

function debugFacePreview(): void {
  debugEntityPreview('face');
}

function setSnapMode(mode: string): void {
  snapMode = mode === 'nearest' || mode === 'endpoint' || mode === 'midpoint' || mode === 'center'
    ? mode
    : 'auto';
  snapMarker.visible = false;
  hideSnapType();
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
  setMeasureMode,
  beginDistanceMeasurement,
  setSnapMode,
  setSelectionMeasurementResult,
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
  debugAngleHandles,
  debugEdgeAnglePick,
  debugSnapLoupe,
  debugEdgePreview,
  debugFacePreview,
  setSection,
  setPartGhost,
  setPartEdges,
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
    cameraFill.position.copy(camera.position);
    cameraFill.target.position.copy(controls.target);
    cameraFill.target.updateMatrixWorld();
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
    depthBuffer: 'logarithmic',
  });
  post('status', { message: T.demoLoaded });
});
