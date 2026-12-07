export type MeasureKind = 'distance' | 'angle' | 'edge' | 'face';

export interface MeasurementPickInput {
  snapAvailable: boolean;
  edgeIndex: number | null;
  faceIndex: number;
}

export type MeasurementPickAction = 'vertex' | 'edge' | 'face' | 'none';

/**
 * Resolves a tap in measurement mode. Distance measurements must prefer an
 * available vertex snap before falling back to a picked face.
 */
export function resolveMeasurementPick(
  kind: MeasureKind,
  input: MeasurementPickInput,
): MeasurementPickAction {
  if (kind === 'distance') {
    return input.snapAvailable ? 'vertex' : input.faceIndex >= 0 ? 'face' : 'none';
  }
  if (kind === 'edge') {
    return input.edgeIndex !== null ? 'edge' : 'none';
  }
  if (kind === 'face') {
    return input.faceIndex >= 0 ? 'face' : 'none';
  }
  if (input.edgeIndex !== null) return 'edge';
  return input.faceIndex >= 0 ? 'face' : 'none';
}
