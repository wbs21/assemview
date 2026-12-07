import Foundation

/// Bridges viewer measurement requests to the native OCCT kernel and writes
/// the results into `MeasurementStore`.
///
/// Keeping this asynchronous plumbing out of `AppModel` leaves the model free
/// to focus on scene and document presentation state.
@MainActor
final class MeasurementService {
    private let kernel: KernelClient
    private let store: MeasurementStore
    private var generation: UInt64 = 0

    var onStatus: ((String) -> Void)?
    var onSelectionResult: ((String) -> Void)?

    init(kernel: KernelClient, store: MeasurementStore) {
        self.kernel = kernel
        self.store = store
    }

    /// Invalidates in-flight results when a different document is opened.
    func reset() {
        generation &+= 1
    }

    func inspect(_ target: FaceTarget) {
        run({ [kernel] in
            try kernel.faceInfo(nodeID: target.nodeID, faceIndex: target.faceIndex)
        }, apply: { [store] (payload: NativeFaceInfo) in
            store.apply(face: FaceInfo(
                type: payload.type,
                area: payload.area,
                radius: payload.radius,
                diameter: payload.diameter,
                secondaryRadius: payload.secondaryRadius
            ))
            self.onSelectionResult?(L10n.format(
                "Area: %@",
                String(format: "%.2f mm²", payload.area)
            ))
        })
    }

    func measureEdge(_ target: FaceTarget, edgeIndex: Int32) {
        run({ [kernel] in
            try kernel.edgeLength(nodeID: target.nodeID, edgeIndex: edgeIndex)
        }, apply: { [store, onStatus] (payload: NativeEdgeLength) in
            store.apply(edgeLength: payload.length)
            self.onSelectionResult?(L10n.format(
                "Length: %@",
                String(format: "%.2f mm", payload.length)
            ))
            onStatus?(L10n.text("Edge length measured"))
        })
    }

    func measureEntities(
        a: EntityTarget,
        b: EntityTarget,
        mode: MeasurementMode,
        recordID: String?
    ) {
        let first = MeasureEntity(nodeID: a.nodeID, kind: a.kind, index: a.index)
        let second = MeasureEntity(nodeID: b.nodeID, kind: b.kind, index: b.index)
        run({ [kernel] in
            try kernel.measureEntities(a: first, b: second)
        }, apply: { [store, onStatus] (payload: NativeMeasurement) in
            let result = payload.measurement(mode: mode, sourceID: recordID)
            store.apply(result)
            if let angle = result.angle {
                onStatus?(L10n.format(
                    "Angle measured: %@",
                    "\(angle.formatted(.number.precision(.fractionLength(0...2))))°"
                ))
            }
        })
    }

    func measure(a: FaceTarget, b: FaceTarget, mode: MeasurementMode?, recordID: String?) {
        let resolvedMode = mode ?? store.mode
        run({ [kernel] in
            try kernel.measure(
                nodeA: a.nodeID,
                faceA: a.faceIndex,
                nodeB: b.nodeID,
                faceB: b.faceIndex
            )
        }, apply: { [store] (payload: NativeMeasurement) in
            store.apply(payload.measurement(mode: resolvedMode, sourceID: recordID))
        })
    }

    private func run<Payload: Decodable & Sendable>(
        _ operation: @escaping @Sendable () throws -> String,
        apply: @escaping @MainActor (Payload) -> Void
    ) {
        let generation = generation
        Task { [weak self] in
            do {
                let json = try await Task.detached(priority: .userInitiated) {
                    try operation()
                }.value
                guard let self, self.generation == generation else { return }
                let payload = try JSONDecoder().decode(Payload.self, from: Data(json.utf8))
                apply(payload)
            } catch {
                guard let self, self.generation == generation else { return }
                self.onStatus?(L10n.format("Measurement failed: %@", error.localizedDescription))
            }
        }
    }
}

private struct NativeFaceInfo: Decodable, Sendable {
    let type: String
    let area: Double
    let radius: Double?
    let diameter: Double?
    let secondaryRadius: Double?
}

private struct NativeEdgeLength: Decodable, Sendable {
    let length: Double
}

private struct NativeMeasurement: Decodable, Sendable {
    let value: Double
    let unit: String?
    let exact: Bool?
    let angle: Double?

    func measurement(mode: MeasurementMode, sourceID: String? = nil) -> Measurement {
        Measurement(
            value: value,
            unit: unit ?? "mm",
            exact: exact ?? true,
            angle: mode == .angle ? angle : nil,
            mode: mode,
            sourceID: sourceID
        )
    }
}
