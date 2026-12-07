import { describe, expect, it } from 'vitest';
import * as THREE from 'three';
import { isEffectivelyVisible } from '../src/visibility';

describe('isEffectivelyVisible', () => {
  it('accepts an object when the complete ancestor chain is visible', () => {
    const group = new THREE.Group();
    const mesh = new THREE.Mesh(new THREE.BoxGeometry(), new THREE.MeshBasicMaterial());
    group.add(mesh);

    expect(isEffectivelyVisible(mesh)).toBe(true);
  });

  it('rejects a visible child whose parent group is hidden', () => {
    const group = new THREE.Group();
    const mesh = new THREE.Mesh(new THREE.BoxGeometry(), new THREE.MeshBasicMaterial());
    group.add(mesh);
    group.visible = false;

    expect(mesh.visible).toBe(true);
    expect(isEffectivelyVisible(mesh)).toBe(false);
  });
});

describe('visible-only ray picking', () => {
  it('does not let a hidden shell block a visible part underneath', () => {
    const root = new THREE.Group();
    const shell = new THREE.Mesh(new THREE.BoxGeometry(2, 2, 1), new THREE.MeshBasicMaterial());
    const inner = new THREE.Mesh(new THREE.BoxGeometry(1, 1, 1), new THREE.MeshBasicMaterial());
    shell.position.z = 1;
    inner.position.z = 0;
    shell.userData.partId = 'shell';
    inner.userData.partId = 'inner';
    root.add(shell, inner);

    const raycaster = new THREE.Raycaster(new THREE.Vector3(0, 0, 5), new THREE.Vector3(0, 0, -1));
    const unfiltered = raycaster.intersectObjects(root.children, true);
    expect(unfiltered.some((hit) => hit.object.userData.partId === 'shell')).toBe(true);

    shell.visible = false;
    const visibleHits = raycaster.intersectObjects(root.children.filter(isEffectivelyVisible), true);
    expect(visibleHits.length).toBeGreaterThan(0);
    expect(visibleHits.every((hit) => hit.object.userData.partId === 'inner')).toBe(true);
  });
});
