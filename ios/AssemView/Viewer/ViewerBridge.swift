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

    func setVisibility(_ id: String, visible: Bool) {
        run("window.assemview?.setVisibility(\(quote(id)), \(visible ? "true" : "false"));")
    }

    func select(_ id: String) {
        run("window.assemview?.select(\(quote(id)));")
    }

    func isolate(_ id: String) {
        run("window.assemview?.isolate(\(quote(id)));")
    }

    func showAll() {
        run("window.assemview?.showAll();")
    }

    func setExplode(_ value: Double) {
        run("window.assemview?.setExplode(\(value));")
    }

    func animateExplode(_ value: Double) {
        run("window.assemview?.animateExplode(\(value));")
    }

    func setDisplayMode(_ mode: String) {
        run("window.assemview?.setDisplayMode(\(quote(mode)));")
    }

    func setMeasureMode(_ enabled: Bool, mode: String = "smart") {
        run("window.assemview?.setMeasureMode(\(enabled ? "true" : "false"), \(quote(mode)));")
    }

    func setAngleReferencePickMode(_ enabled: Bool) {
        run("window.assemview?.setAngleReferencePickMode(\(enabled ? "true" : "false"));")
    }

    func clearMeasurement() {
        run("window.assemview?.clearMeasurement();")
    }

    func createMeasurementAnnotation(id: String, json: String, mode: String) {
        run("window.assemview?.createMeasurementAnnotation(\(quote(id)), \(quote(json)), \(quote(mode)));")
    }

    func showMeasurement(_ json: String, id: String? = nil) {
        if let id {
            run("window.assemview?.showMeasurement(\(quote(json)), \(quote(id)));")
        } else {
            run("window.assemview?.showMeasurement(\(quote(json)));")
        }
    }

    func showEdgeMeasurement(id: String, nodeID: String, edgeIndex: Int, json: String) {
        run("window.assemview?.showEdgeMeasurement(\(quote(id)), \(quote(nodeID)), \(edgeIndex), \(quote(json)));")
    }

    func removeAnnotation(_ id: String) {
        run("window.assemview?.removeAnnotation(\(quote(id)));")
    }

    func focusAnnotation(_ id: String) {
        run("window.assemview?.focusAnnotation(\(quote(id)));")
    }

    func debugMeasure() {
        run("window.assemview?.debugMeasure();")
    }

    func debugInspect() {
        run("window.assemview?.debugInspect();")
    }

    func debugSectionFace() {
        run("window.assemview?.debugSectionFace();")
    }

    func debugSectionThreePoints() {
        run("window.assemview?.debugSectionThreePoints();")
    }

    func debugEdgeMeasure() {
        run("window.assemview?.debugEdgeMeasure();")
    }

    func debugVertexMeasure() {
        run("window.assemview?.debugVertexMeasure();")
    }

    func debugEntityAngle() {
        run("window.assemview?.debugEntityAngle();")
    }

    func debugEdgeAnglePick() {
        run("window.assemview?.debugEdgeAnglePick();")
    }

    func measureSection() {
        run("window.assemview?.measureSection();")
    }

    func setSectionPickMode(_ enabled: Bool, mode: String = "face") {
        run("window.assemview?.setSectionPickMode(\(enabled ? "true" : "false"), \(quote(mode)));")
    }

    func setSection(enabled: Bool, axis: String, offset: Double, flipped: Bool) {
        run("window.assemview?.setSection(\(enabled ? "true" : "false"), \(quote(axis)), \(offset), \(flipped ? "true" : "false"));")
    }

    func setSectionFromFaceExact(point: [Double], normal: [Double]) {
        guard point.count == 3, normal.count == 3 else { return }
        run("window.assemview?.setSectionFromFaceExact(\(point[0]), \(point[1]), \(point[2]), \(normal[0]), \(normal[1]), \(normal[2]));")
    }

    func debugSectionBRepFace() {
        run("window.assemview?.debugSectionBRepFace();")
    }

    func debugSectionBRepCurvedFace() {
        run("window.assemview?.debugSectionBRepCurvedFace();")
    }

    func loadMeshFromURL(_ url: String, name: String) {
        run("window.assemview?.loadMeshFromURL(\(quote(url)), \(quote(name)));")
    }

    func loadModel(_ json: String) {
        run("window.assemview?.loadModel(\(quote(json)));")
    }

    func beginModel(_ treeJSON: String) {
        run("window.assemview?.beginModel(\(quote(treeJSON)));")
    }

    func addModelPart(_ json: String) {
        run("window.assemview?.addModelPart(\(quote(json)));")
    }

    func endModel() {
        run("window.assemview?.endModel();")
    }

    func frameAll() {
        run("window.assemview?.frameAll();")
    }

    func resetView() {
        run("window.assemview?.resetView();")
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
