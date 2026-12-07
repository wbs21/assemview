#ifndef ASSEMVIEW_H
#define ASSEMVIEW_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/*
 * AssemView native geometry kernel — C ABI.
 *
 * The iOS/Android bridges call only these functions. Keep this surface small:
 * large mesh data is written to a file, not passed through the JS bridge.
 */

typedef struct av_document av_document;

typedef enum av_status {
    AV_OK = 0,
    AV_ERR_INVALID_ARGUMENT = 1,
    AV_ERR_OPEN_FAILED = 2,
    AV_ERR_PARSE_FAILED = 3,
    AV_ERR_OUT_OF_MEMORY = 4,
    AV_ERR_MEASURE_FAILED = 5,
    AV_ERR_UNSUPPORTED = 6,
    AV_ERR_CANCELLED = 7
} av_status;

typedef struct av_error {
    av_status status;
    char message[512];
} av_error;

typedef struct av_tessellation_options {
    /* Absolute chordal deflection in model units (mm). */
    double linear_deflection;
    /* Angular deflection in radians. */
    double angular_deflection;
    /* 1 = allow parallel meshing when the build supports it. */
    int parallel;
} av_tessellation_options;

typedef struct av_bounds {
    double min[3];
    double max[3];
} av_bounds;

/* Version of the linked OCCT/AssemView kernel, e.g. "OCCT 8.0.2 / av 0.1". */
const char* av_version(void);

/*
 * Opens a STEP file. The returned document owns the OCCT document and must be
 * closed with av_document_close. Returns NULL on failure and fills `error`.
 */
av_document* av_document_open_step(const char* path,
                                   const av_tessellation_options* options,
                                   av_error* error);

/*
 * Opens a cached BinXCAF (.xbf) document saved with av_document_save_xbf.
 * This avoids reparsing STEP on cache hits while preserving exact B-Rep data.
 */
av_document* av_document_open_xbf(const char* path,
                                  const av_tessellation_options* options,
                                  av_error* error);

/* Saves the loaded document as a BinXCAF cache file. Returns 1 on success. */
int av_document_save_xbf(av_document* document,
                         const char* path,
                         av_error* error);

void av_document_close(av_document* document);

/* Cooperative cancellation for long tessellation/measurement jobs. */
void av_document_cancel(av_document* document);
void av_document_reset_cancel(av_document* document);
int  av_document_is_cancelled(const av_document* document);

/*
 * Returns a JSON tree. Caller owns the string and frees it with av_string_free.
 * Node IDs are stable within this document (e.g. "0/2/1").
 */
char* av_document_tree_json(av_document* document, av_error* error);

/*
 * Tessellates all faces in the model once using OCCT's parallel mesher.
 * Subsequent per-part tessellation reuses the generated triangulations.
 * Returns 1 on success.
 */
int av_document_mesh_all(av_document* document, av_error* error);

/*
 * Tessellates one node to `out_path` in the AssemView binary mesh format:
 * header + Float32 positions/normals + Uint32 indices + face ranges.
 * Returns 1 on success, 0 on failure.
 */
int av_document_tessellate(av_document* document,
                           const char* node_id,
                           const char* out_path,
                           av_error* error);

/*
 * Exact B-Rep measurement between two faces. Returns a JSON result:
 * { "value": 12.345, "unit": "mm", "exact": true, "points": [[...],[...]],
 *   "angle": 90.0 }.
 * Caller frees with av_string_free.
 */
char* av_document_measure_json(av_document* document,
                               const char* node_a,
                               int face_a,
                               const char* node_b,
                               int face_b,
                               av_error* error);

/*
 * Exact local surface normal on one B-Rep face, projected from a point.
 * JSON: { "type": "cylinder", "planar": false,
 *         "point": [x,y,z], "normal": [nx,ny,nz] }.
 */
char* av_document_face_normal_json(av_document* document,
                                   const char* node_id,
                                   int face_index,
                                   double x, double y, double z,
                                   av_error* error);

/*
 * Direction/axis of one B-Rep entity for angle references.
 * Entity kinds: 1 = face, 2 = edge.
 * JSON: { "kind": "edge", "direction": [x,y,z] }.
 */
char* av_document_entity_direction_json(av_document* document,
                                        const char* node_id,
                                        int kind,
                                        int index,
                                        av_error* error);

/*
 * Exact measurement between two B-Rep entities.
 * Entity kinds: 0 = whole part, 1 = face, 2 = edge.
 * Returns JSON like av_document_measure_json, plus "angleKind" and
 * "angleExact" when an angle can be derived. Edge-edge and edge-face angles
 * are acute (0-90 degrees).
 */
char* av_document_entity_measure_json(av_document* document,
                                      const char* node_a,
                                      int kind_a,
                                      int index_a,
                                      const char* node_b,
                                      int kind_b,
                                      int index_b,
                                      double reference_x,
                                      double reference_y,
                                      double reference_z,
                                      av_error* error);

/*
 * Edge polylines and exact lengths for one part, used for edge picking.
 * JSON: { "edges": [ { "i": 0, "length": 12.3, "points": [[x,y,z],...] } ] }.
 */
char* av_document_edges_json(av_document* document,
                             const char* node_id,
                             av_error* error);

/*
 * Exact length of one B-Rep edge. JSON: { "length": 12.3, "exact": true }.
 */
char* av_document_edge_length_json(av_document* document,
                                   const char* node_id,
                                   int edge_index,
                                   av_error* error);

/*
 * Exact section profile for a plane defined by normal (nx,ny,nz) and a point
 * (px,py,pz). Returns JSON: area, perimeter, loops, exact.
 */
char* av_document_section_json(av_document* document,
                               double nx, double ny, double nz,
                               double px, double py, double pz,
                               av_error* error);

/*
 * Returns analytic information about one B-Rep face:
 * type, area, radius/diameter, axis/normal and centroid as JSON.
 * Caller frees with av_string_free.
 */
char* av_document_face_info_json(av_document* document,
                                 const char* node_id,
                                 int face_index,
                                 av_error* error);

void av_string_free(char* string);

#ifdef __cplusplus
}
#endif

#endif /* ASSEMVIEW_H */
