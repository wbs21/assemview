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
            after(10) {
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
            model.isSectionPanelPresented = true
        }
        if args.contains("-TestVertex") {
            after(8) { model.bridge.debugVertexMeasure() }
        }
        if args.contains("-TestEdge") {
            after(8) { model.bridge.debugEdgeMeasure() }
        }
        if args.contains("-CancelLoad") {
            after(1.5) { model.cancelLoading() }
        }
    }

    private static func after(_ seconds: TimeInterval, _ action: @escaping @MainActor () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) {
            MainActor.assumeIsolated { action() }
        }
    }
}
#endif
