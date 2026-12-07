import Foundation

#if DEBUG
@MainActor
enum DebugAutomation {
    static func run(model: AppModel) {
        let args = ProcessInfo.processInfo.arguments

        if args.contains("-OpenTree") {
            model.isTreePresented = true
        }
        if args.contains("-OpenSample"),
           let sample = Bundle.main.url(forResource: "as1_pe_203", withExtension: "stp") {
            model.handlePickedFile(.success([sample]))
        }
        if let flagIndex = args.firstIndex(of: "-OpenSTEP"),
           args.indices.contains(flagIndex + 1) {
            model.open(url: URL(fileURLWithPath: args[flagIndex + 1]))
        }
        if args.contains("-OpenColoredSample"),
           let colored = Bundle.main.url(forResource: "as1-oc-214", withExtension: "stp") {
            model.handlePickedFile(.success([colored]))
        }
        if args.contains("-DemoExplode") {
            after(6) { model.setExplode(1) }
        }
        if args.contains("-ExportHistory") {
            after(12) {
                Task {
                    if let url = await model.exportHistoryPDF() {
                        NSLog("[AssemView] history PDF: %@", url.path)
                    }
                }
            }
        }
        if args.contains("-OpenHistory") {
            after(11) { model.isHistoryPresented = true }
        }
        if args.contains("-TestScreenshot") {
            after(10) { model.captureScreenshot() }
        }
        if args.contains("-MeasureModes") {
            after(8) {
                if !model.isMeasuring { model.toggleMeasure() }
            }
        }
        if args.contains("-TestMeasure") {
            after(8) { model.bridge.debugMeasure() }
        }
        if args.contains("-TestEdgePreview") {
            after(8) {
                model.setMeasurementMode(.edge)
                if !model.isMeasuring { model.toggleMeasure() }
            }
            after(10) { model.bridge.debugEdgePreview() }
            after(16) { model.bridge.debugEdgePreview() }
        }
        if args.contains("-TestFacePreview") {
            after(8) {
                model.setMeasurementMode(.face)
                if !model.isMeasuring { model.toggleMeasure() }
            }
            after(10) { model.bridge.debugFacePreview() }
            after(16) { model.bridge.debugFacePreview() }
        }
        if args.contains("-TestSnapLoupe") {
            after(8) {
                model.setMeasurementMode(.distance)
                if !model.isMeasuring { model.toggleMeasure() }
            }
            after(10) { model.bridge.debugSnapLoupe() }
            after(16) { model.bridge.debugSnapLoupe() }
            after(22) { model.bridge.debugSnapLoupe() }
        }
        if args.contains("-TestEndpointSnap") {
            after(8) {
                model.setMeasurementMode(.distance)
                if !model.isMeasuring { model.toggleMeasure() }
                model.setSnapMode(.endpoint)
            }
            after(10) { model.bridge.debugSnapLoupe() }
        }
        if args.contains("-TestDistanceLines") {
            after(8) {
                model.setMeasurementMode(.distance)
                if !model.isMeasuring { model.toggleMeasure() }
            }
            after(10) { model.bridge.debugVertexMeasure(id: "root/0/0") }
            after(14) { model.startAdditionalMeasurement() }
            after(16) {
                model.bridge.run("window.assemview?.debugVertexMeasure('root/0/0', 2);")
            }
        }
        if args.contains("-TestAngleHandles") {
            after(8) {
                model.setMeasurementMode(.angle)
                if !model.isMeasuring { model.toggleMeasure() }
            }
            after(10) {
                model.bridge.run("window.assemview?.debugAngleHandles();")
            }
        }
        if args.contains("-TestAngle") {
            after(8) {
                model.setMeasurementMode(.angle)
                if !model.isMeasuring { model.toggleMeasure() }
                model.bridge.debugMeasure()
            }
        }
        if args.contains("-TestEdgeAngle") {
            after(8) {
                model.setMeasurementMode(.angle)
                if !model.isMeasuring { model.toggleMeasure() }
                model.bridge.debugEdgeAnglePick()
            }
        }
        if args.contains("-TestInspect") {
            after(8) { model.bridge.debugInspect() }
        }
        if args.contains("-TestSelect") {
            after(16) {
                if let part = model.firstPart() { model.select(part) }
            }
        }
        if args.contains("-TestGhost") {
            after(10) {
                if let part = model.firstPart() { model.toggleGhost(part) }
            }
        }
        if args.contains("-HidePart") {
            after(8) {
                if let part = model.firstPart() { model.toggleVisibility(part) }
            }
        }
        if args.contains("-DemoSection") {
            after(8) {
                model.setSectionEnabled(true)
                model.setSectionOffset(0.5)
            }
        }
        if args.contains("-OpenSectionPanel") {
            whenModelLoaded(model) {
                model.toggleSection()
            }
        }
        if args.contains("-TestSectionAxisRecenter") {
            whenModelLoaded(model) {
                after(1) {
                    model.setSectionEnabled(true)
                    model.setSectionOffset(0.32)
                    model.setSectionAxis(.y)
                }
            }
        }
        if args.contains("-TestVertex") {
            after(7) { model.prepareMeasurementData() }
            after(10) { model.bridge.debugVertexMeasure() }
        }
        if args.contains("-TestVertexLate") {
            after(32) { model.prepareMeasurementData() }
            after(36) {
                if let part = model.firstPart() {
                    model.bridge.debugVertexMeasure(id: part.id)
                }
            }
        }
        if args.contains("-TestEdge") {
            after(8) { model.bridge.debugEdgeMeasure() }
        }
        if args.contains("-CancelLoad") {
            after(1.5) { model.cancelLoading() }
        }
    }

    private static func whenModelLoaded(
        _ model: AppModel,
        attempts: Int = 60,
        _ action: @escaping @MainActor () -> Void
    ) {
        if !model.roots.isEmpty {
            action()
        } else if attempts > 0 {
            after(1) {
                whenModelLoaded(model, attempts: attempts - 1, action)
            }
        }
    }

    private static func after(_ seconds: TimeInterval, _ action: @escaping @MainActor () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) {
            MainActor.assumeIsolated { action() }
        }
    }
}
#endif
