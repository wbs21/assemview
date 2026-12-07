import type { Object3D } from 'three';

export function isEffectivelyVisible(object: Object3D | null | undefined): boolean {
  let current = object;
  while (current) {
    if (!current.visible) return false;
    current = current.parent;
  }
  return true;
}
