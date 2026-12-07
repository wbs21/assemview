import { describe, expect, it } from 'vitest';
import { resolveMeasurementPick } from '../src/measurement';

describe('resolveMeasurementPick', () => {
  it('prefers a vertex snap for distance measurements', () => {
    expect(resolveMeasurementPick('distance', {
      snapAvailable: true,
      edgeIndex: 4,
      faceIndex: 2,
    })).toBe('vertex');
  });

  it('falls back to the picked face when distance has no snap', () => {
    expect(resolveMeasurementPick('distance', {
      snapAvailable: false,
      edgeIndex: null,
      faceIndex: 2,
    })).toBe('face');
  });

  it('keeps edge and face modes on their own target types', () => {
    expect(resolveMeasurementPick('edge', {
      snapAvailable: true,
      edgeIndex: 8,
      faceIndex: 2,
    })).toBe('edge');
    expect(resolveMeasurementPick('face', {
      snapAvailable: true,
      edgeIndex: 8,
      faceIndex: 2,
    })).toBe('face');
  });

  it('prefers an edge over a face for angle measurements', () => {
    expect(resolveMeasurementPick('angle', {
      snapAvailable: false,
      edgeIndex: 3,
      faceIndex: 1,
    })).toBe('edge');
  });
});
