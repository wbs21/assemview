import Foundation
import UIKit

@MainActor
final class ViewerBridge {
    private var evaluate: ((String, @escaping () -> Void) -> Void)?
    private var snapshotProvider: ((@escaping (UIImage?) -> Void) -> Void)?
    private var isReady = false
    private var pending: [String] = []
    private var edgeQueue: [(String, String)] = []
    private var edgeInFlight = false

    func attach(_ evaluate: @escaping (String, @escaping () -> Void) -> Void) {
        self.evaluate = evaluate
    }

    func attachSnapshot(_ provider: ((@escaping (UIImage?) -> Void) -> Void)?) {
        snapshotProvider = provider
    }

    func detach() {
        evaluate = nil
        snapshotProvider = nil
        isReady = false
        pending.removeAll()
        edgeQueue.removeAll()
        edgeInFlight = false
    }

    func takeSnapshot(completion: @escaping (UIImage?) -> Void) {
        guard let snapshotProvider else {
            completion(nil)
            return
        }
        snapshotProvider(completion)
    }

    func markReady() {
        isReady = true
        let scripts = pending
        pending.removeAll()
        scripts.forEach { script in evaluate?(script, {}) }
        drainEdgeQueue()
    }

    func run(_ script: String) {
        guard let evaluate else { return }
        if isReady {
            evaluate(script, {})
        } else {
            pending.append(script)
        }
    }

    func send(_ command: ViewerCommand) {
        guard let script = script(for: command) else { return }
        run(script)
    }

    func setVisibility(_ id: String, visible: Bool) { send(.setVisibility(id: id, visible: visible)) }
    func select(_ id: String) { send(.select(id: id)) }
    func isolate(_ id: String) { send(.isolate(id: id)) }
    func showAll() { send(.showAll) }
    func setExplode(_ value: Double) { send(.setExplode(value)) }
    func animateExplode(_ value: Double) { send(.animateExplode(value)) }
    func setMeasureMode(_ enabled: Bool, mode: String = "distance") { send(.setMeasureMode(enabled: enabled, mode: mode)) }
    func beginDistanceMeasurement() { send(.beginDistanceMeasurement) }
    func clearMeasurement() { send(.clearMeasurement) }
    func setSnapMode(_ mode: String) { send(.setSnapMode(mode)) }
    func setSelectionMeasurementResult(_ text: String) {
        send(.setSelectionMeasurementResult(text))
    }
    func setPartGhost(_ id: String, enabled: Bool) { send(.setPartGhost(id: id, enabled: enabled)) }
    func setPartEdges(_ id: String, json: String?) {
        guard let json else { return }
        edgeQueue.append((id, json))
        drainEdgeQueue()
    }
    func setSection(
        enabled: Bool,
        axis: String,
        offset: Double,
        flipped: Bool,
        rebuildCaps: Bool = true
    ) {
        send(.setSection(
            enabled: enabled,
            axis: axis,
            offset: offset,
            flipped: flipped,
            rebuildCaps: rebuildCaps
        ))
    }
    func beginModel(_ treeJSON: String) { send(.beginModel(treeJSON: treeJSON)) }
    func addModelPart(_ json: String) { send(.addModelPart(json: json)) }
    func endModel() { send(.endModel) }
    func frameAll() { send(.frameAll) }
    func resetView() { send(.resetView) }

    func debugMeasure() { send(.debug("debugMeasure")) }
    func debugInspect() { send(.debug("debugInspect")) }
    func debugEdgeMeasure() { send(.debug("debugEdgeMeasure")) }
    func debugVertexMeasure(id: String = "root/0/0") { send(.debugVertexMeasure(id: id)) }
    func debugEdgeAnglePick() { send(.debug("debugEdgeAnglePick")) }
    func debugSnapLoupe() { send(.debug("debugSnapLoupe")) }
    func debugEdgePreview() { send(.debug("debugEdgePreview")) }
    func debugFacePreview() { send(.debug("debugFacePreview")) }

    private func script(for command: ViewerCommand) -> String? {
        guard let data = try? JSONSerialization.data(withJSONObject: command.payload),
              let json = String(data: data, encoding: .utf8) else { return nil }
        return "window.assemview?.handleCommand(\(quote(json)));"
    }

    private func drainEdgeQueue() {
        guard isReady, !edgeInFlight, !edgeQueue.isEmpty, let evaluate else { return }
        let next = edgeQueue.removeFirst()
        guard let script = script(for: .setPartEdges(id: next.0, json: next.1)) else {
            drainEdgeQueue()
            return
        }
        edgeInFlight = true
        evaluate(script) { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                self.edgeInFlight = false
                self.drainEdgeQueue()
            }
        }
    }

    private func quote(_ value: String) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: [value]),
              let array = String(data: data, encoding: .utf8),
              array.count >= 2 else {
            return "\"\""
        }
        return String(array.dropFirst().dropLast())
    }
}
