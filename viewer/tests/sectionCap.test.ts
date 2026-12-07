import { describe, expect, it } from 'vitest';
import * as THREE from 'three';
import { buildSectionCapGeometry } from '../src/sectionCap';

describe('buildSectionCapGeometry', () => {
  it('creates a cap for a box cut through its center', () => {
    const geometry = new THREE.BoxGeometry(2, 2, 2);
    const result = buildSectionCapGeometry(
      geometry,
      new THREE.Matrix4(),
      new THREE.Plane(new THREE.Vector3(0, 0, 1), 0),
      1e-5,
    );

    expect(result).not.toBeNull();
    expect(result!.positions.length).toBeGreaterThan(0);
    expect(result!.indices.length).toBeGreaterThan(0);
  });

  it('returns null when the plane misses the geometry', () => {
    const geometry = new THREE.BoxGeometry(2, 2, 2);
    const result = buildSectionCapGeometry(
      geometry,
      new THREE.Matrix4(),
      new THREE.Plane(new THREE.Vector3(0, 0, 1), -5),
      1e-5,
    );

    expect(result).toBeNull();
  });
});
