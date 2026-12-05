import Foundation
import UIKit

@MainActor
final class ViewerBridge {
    private var evaluate: ((String) -> Void)?
    private var snapshotProvider: ((@escaping (UIImage?) -> Void) -> Void)?
    private var isReady = false
    private var pending: [String] = []

    func attach(_ evaluate: @escaping (String) -> Void) {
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
        scripts.forEach { evaluate?($0) }
    }

    func run(_ script: String) {
        guard let evaluate else { return }
        if isReady {
            evaluate(script)
        } else {
            pending.append(script)
        }
    }

    func send(_ command: ViewerCommand) {
        guard let data = try? JSONSerialization.data(withJSONObject: command.payload),
              let json = String(data: data, encoding: .utf8) else { return }
        run("window.assemview?.handleCommand(\(quote(json)));")
    }

    func setVisibility(_ id: String, visible: Bool) { send(.setVisibility(id: id, visible: visible)) }
    func select(_ id: String) { send(.select(id: id)) }
    func isolate(_ id: String) { send(.isolate(id: id)) }
    func showAll() { send(.showAll) }
    func setExplode(_ value: Double) { send(.setExplode(value)) }
    func animateExplode(_ value: Double) { send(.animateExplode(value)) }
    func setDisplayMode(_ mode: String) { send(.setDisplayMode(mode)) }
    func setMeasureMode(_ enabled: Bool, mode: String = "distance") { send(.setMeasureMode(enabled: enabled, mode: mode)) }
    func clearMeasurement() { send(.clearMeasurement) }
    func setPartGhost(_ id: String, enabled: Bool) { send(.setPartGhost(id: id, enabled: enabled)) }
    func setSection(enabled: Bool, axis: String, offset: Double, flipped: Bool) {
        send(.setSection(enabled: enabled, axis: axis, offset: offset, flipped: flipped))
    }
    func beginModel(_ treeJSON: String) { send(.beginModel(treeJSON: treeJSON)) }
    func addModelPart(_ json: String) { send(.addModelPart(json: json)) }
    func endModel() { send(.endModel) }
    func frameAll() { send(.frameAll) }
    func resetView() { send(.resetView) }

    func debugMeasure() { send(.debug("debugMeasure")) }
    func debugInspect() { send(.debug("debugInspect")) }
    func debugEdgeMeasure() { send(.debug("debugEdgeMeasure")) }
    func debugVertexMeasure() { send(.debug("debugVertexMeasure")) }
    func debugEdgeAnglePick() { send(.debug("debugEdgeAnglePick")) }

    private func quote(_ value: String) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: [value]),
              let array = String(data: data, encoding: .utf8),
              array.count >= 2 else {
            return "\"\""
        }
        return String(array.dropFirst().dropLast())
    }
}
