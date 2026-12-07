import * as THREE from 'three';

interface CapLoop {
  points3: THREE.Vector3[];
  points2: THREE.Vector2[];
  area: number;
  minX: number;
  minY: number;
  maxX: number;
  maxY: number;
}

export interface SectionCapGeometry {
  positions: Float32Array;
  indices: Uint32Array;
}

function pointKey(point: THREE.Vector3, epsilon: number): string {
  return [
    Math.round(point.x / epsilon),
    Math.round(point.y / epsilon),
    Math.round(point.z / epsilon),
  ].join(':');
}

function signedArea(points: THREE.Vector2[]): number {
  let area = 0;
  for (let i = 0; i < points.length; i += 1) {
    const a = points[i]!;
    const b = points[(i + 1) % points.length]!;
    area += a.x * b.y - b.x * a.y;
  }
  return area * 0.5;
}

function pointInPolygon(point: THREE.Vector2, polygon: THREE.Vector2[]): boolean {
  let inside = false;
  for (let i = 0, j = polygon.length - 1; i < polygon.length; j = i, i += 1) {
    const a = polygon[i]!;
    const b = polygon[j]!;
    if ((a.y > point.y) !== (b.y > point.y)) {
      const x = ((b.x - a.x) * (point.y - a.y)) / (b.y - a.y) + a.x;
      if (point.x < x) inside = !inside;
    }
  }
  return inside;
}

export function buildSectionCapGeometry(
  geometry: THREE.BufferGeometry,
  matrixWorld: THREE.Matrix4,
  plane: THREE.Plane,
  epsilon: number,
): SectionCapGeometry | null {
  const position = geometry.getAttribute('position') as THREE.BufferAttribute | undefined;
  if (!position) return null;
  const index = geometry.getIndex();
  const triangleCount = index ? index.count / 3 : position.count / 3;
  if (triangleCount < 1) return null;

  const localPlane = plane.clone().applyMatrix4(matrixWorld.clone().invert());
  const localNormal = localPlane.normal;
  const points: THREE.Vector3[] = [];
  const pointIds = new Map<string, number>();
  const pointForId = (point: THREE.Vector3): number => {
    const key = pointKey(point, epsilon);
    const existing = pointIds.get(key);
    if (existing !== undefined) return existing;
    const id = points.length;
    points.push(point.clone());
    pointIds.set(key, id);
    return id;
  };

  const segments: Array<[number, number]> = [];
  const vertexA = new THREE.Vector3();
  const vertexB = new THREE.Vector3();
  const vertexC = new THREE.Vector3();
  const intersectionA = new THREE.Vector3();
  const intersectionB = new THREE.Vector3();
  const intersectionScratch = new THREE.Vector3();
  const epsilonSquared = epsilon * epsilon;
  const normalX = localNormal.x;
  const normalY = localNormal.y;
  const normalZ = localNormal.z;
  const planeConstant = localPlane.constant;

  for (let triangle = 0; triangle < triangleCount; triangle += 1) {
    const i0 = index ? index.getX(triangle * 3) : triangle * 3;
    const i1 = index ? index.getX(triangle * 3 + 1) : triangle * 3 + 1;
    const i2 = index ? index.getX(triangle * 3 + 2) : triangle * 3 + 2;
    vertexA.fromBufferAttribute(position, i0);
    vertexB.fromBufferAttribute(position, i1);
    vertexC.fromBufferAttribute(position, i2);
    const distanceA = normalX * vertexA.x + normalY * vertexA.y + normalZ * vertexA.z + planeConstant;
    const distanceB = normalX * vertexB.x + normalY * vertexB.y + normalZ * vertexB.z + planeConstant;
    const distanceC = normalX * vertexC.x + normalY * vertexC.y + normalZ * vertexC.z + planeConstant;

    if (
      (distanceA > epsilon && distanceB > epsilon && distanceC > epsilon)
      || (distanceA < -epsilon && distanceB < -epsilon && distanceC < -epsilon)
      || (Math.abs(distanceA) <= epsilon && Math.abs(distanceB) <= epsilon && Math.abs(distanceC) <= epsilon)
    ) {
      continue;
    }

    let intersectionCount = 0;
    const addIntersection = (point: THREE.Vector3): void => {
      if (intersectionCount === 0) {
        intersectionA.copy(point);
        intersectionCount = 1;
      } else if (
        intersectionCount === 1
        && intersectionA.distanceToSquared(point) > epsilonSquared
      ) {
        intersectionB.copy(point);
        intersectionCount = 2;
      }
    };
    const addEdgeIntersection = (
      start: THREE.Vector3,
      end: THREE.Vector3,
      startDistance: number,
      endDistance: number,
    ): void => {
      if (startDistance * endDistance >= -epsilonSquared) return;
      const t = startDistance / (startDistance - endDistance);
      intersectionScratch.lerpVectors(start, end, t);
      addIntersection(intersectionScratch);
    };

    if (Math.abs(distanceA) <= epsilon) addIntersection(vertexA);
    if (Math.abs(distanceB) <= epsilon) addIntersection(vertexB);
    if (Math.abs(distanceC) <= epsilon) addIntersection(vertexC);
    addEdgeIntersection(vertexA, vertexB, distanceA, distanceB);
    addEdgeIntersection(vertexB, vertexC, distanceB, distanceC);
    addEdgeIntersection(vertexC, vertexA, distanceC, distanceA);

    if (intersectionCount < 2) continue;
    const first = pointForId(intersectionA);
    const second = pointForId(intersectionB);
    if (first !== second) segments.push([first, second]);
  }

  if (segments.length < 3) return null;

  const adjacency = new Map<number, number[]>();
  for (let i = 0; i < segments.length; i += 1) {
    const [a, b] = segments[i]!;
    for (const id of [a, b]) {
      const list = adjacency.get(id) ?? [];
      list.push(i);
      adjacency.set(id, list);
    }
  }

  const visited = new Set<number>();
  const loops3: THREE.Vector3[][] = [];
  for (let segmentIndex = 0; segmentIndex < segments.length; segmentIndex += 1) {
    if (visited.has(segmentIndex)) continue;
    const [startId, nextId] = segments[segmentIndex]!;
    const loopIds = [startId];
    let currentId = nextId;
    let previousSegment = segmentIndex;
    visited.add(segmentIndex);

    for (let guard = 0; guard < segments.length + 1; guard += 1) {
      if (currentId === startId) {
        if (loopIds.length >= 3) {
          loops3.push(loopIds.map((id) => points[id]!));
        }
        break;
      }
      loopIds.push(currentId);
      const candidates = adjacency.get(currentId) ?? [];
      const nextSegment = candidates.find((id) => id !== previousSegment && !visited.has(id));
      if (nextSegment === undefined) break;
      visited.add(nextSegment);
      const segment = segments[nextSegment]!;
      currentId = segment[0] === currentId ? segment[1] : segment[0];
      previousSegment = nextSegment;
    }
  }

  if (loops3.length === 0) return null;

  const helper = Math.abs(localNormal.y) < 0.9
    ? new THREE.Vector3(0, 1, 0)
    : new THREE.Vector3(1, 0, 0);
  const basisU = new THREE.Vector3().crossVectors(localNormal, helper).normalize();
  const basisV = new THREE.Vector3().crossVectors(localNormal, basisU).normalize();
  const loops: CapLoop[] = loops3.map((points3) => {
    const points2 = points3.map((point) => new THREE.Vector2(point.dot(basisU), point.dot(basisV)));
    let minX = Infinity;
    let minY = Infinity;
    let maxX = -Infinity;
    let maxY = -Infinity;
    for (const point of points2) {
      minX = Math.min(minX, point.x);
      minY = Math.min(minY, point.y);
      maxX = Math.max(maxX, point.x);
      maxY = Math.max(maxY, point.y);
    }
    return { points3, points2, area: signedArea(points2), minX, minY, maxX, maxY };
  });

  const byArea = loops
    .map((loop, index) => ({ loop, index, absoluteArea: Math.abs(loop.area) }))
    .filter((entry) => entry.absoluteArea > epsilon * epsilon)
    .sort((a, b) => b.absoluteArea - a.absoluteArea);
  const parent = new Map<number, number>();
  for (let i = 0; i < byArea.length; i += 1) {
    const child = byArea[i]!;
    for (let j = i + 1; j < byArea.length; j += 1) {
      const candidate = byArea[j]!;
      if (
        child.loop.minX < candidate.loop.minX
        || child.loop.maxX > candidate.loop.maxX
        || child.loop.minY < candidate.loop.minY
        || child.loop.maxY > candidate.loop.maxY
      ) {
        continue;
      }
      if (pointInPolygon(child.loop.points2[0]!, candidate.loop.points2)) {
        parent.set(child.index, candidate.index);
      }
    }
  }

  const depth = (index: number): number => {
    let value = 0;
    let current = parent.get(index);
    const seen = new Set<number>();
    while (current !== undefined && !seen.has(current)) {
      seen.add(current);
      value += 1;
      current = parent.get(current);
    }
    return value;
  };

  const positions: number[] = [];
  const indices: number[] = [];
  for (const outer of byArea) {
    if (depth(outer.index) % 2 !== 0) continue;
    const holes = byArea.filter((candidate) =>
      parent.get(candidate.index) === outer.index && depth(candidate.index) % 2 === 1,
    );
    const contour2 = outer.loop.points2.map((point) => point.clone());
    const contour3 = outer.loop.points3.map((point) => point.clone());
    if (THREE.ShapeUtils.isClockWise(contour2)) {
      contour2.reverse();
      contour3.reverse();
    }
    const hole2 = holes.map((hole) => hole.loop.points2.map((point) => point.clone()));
    const hole3 = holes.map((hole) => hole.loop.points3.map((point) => point.clone()));
    for (let i = 0; i < hole2.length; i += 1) {
      if (!THREE.ShapeUtils.isClockWise(hole2[i]!)) {
        hole2[i]!.reverse();
        hole3[i]!.reverse();
      }
    }
    const all2 = [contour2, ...hole2];
    const all3 = [contour3, ...hole3];
    const triangles = THREE.ShapeUtils.triangulateShape(contour2, hole2);
    if (triangles.length === 0) continue;

    const baseIndex = positions.length / 3;
    for (const group of all3) {
      for (const point of group) positions.push(point.x, point.y, point.z);
    }
    for (const triangle of triangles) {
      indices.push(
        baseIndex + triangle[0]!,
        baseIndex + triangle[2]!,
        baseIndex + triangle[1]!,
      );
    }
  }

  if (positions.length === 0 || indices.length === 0) return null;
  return {
    positions: new Float32Array(positions),
    indices: new Uint32Array(indices),
  };
}
