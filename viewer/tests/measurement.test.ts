import { describe, expect, it } from 'vitest';
import { edgeIndexForLineHit, resolveMeasurementPick } from '../src/measurement';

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


describe('edgeIndexForLineHit', () => {
  it('maps LineSegments vertex indices to segment indices', () => {
    const edgeIds = [10, 20, 30];
    expect(edgeIndexForLineHit(edgeIds, 0)).toBe(10);
    expect(edgeIndexForLineHit(edgeIds, 2)).toBe(20);
    expect(edgeIndexForLineHit(edgeIds, 4)).toBe(30);
    expect(edgeIndexForLineHit(edgeIds, 6)).toBeNull();
    expect(edgeIndexForLineHit(edgeIds, undefined)).toBeNull();
  });
});
