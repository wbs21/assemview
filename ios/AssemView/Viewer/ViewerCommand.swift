import Foundation

enum ViewerCommand {
    case setVisibility(id: String, visible: Bool)
    case select(id: String)
    case isolate(id: String)
    case showAll
    case setExplode(Double)
    case animateExplode(Double)
    case setMeasureMode(enabled: Bool, mode: String)
    case beginDistanceMeasurement
    case clearMeasurement
    case setSnapMode(String)
    case setSelectionMeasurementResult(String)
    case setPartGhost(id: String, enabled: Bool)
    case setPartEdges(id: String, json: String?)
    case setSection(enabled: Bool, axis: String, offset: Double, flipped: Bool, rebuildCaps: Bool)
    case beginModel(treeJSON: String)
    case addModelPart(json: String)
    case endModel
    case frameAll
    case resetView
    case debug(String)
    case debugVertexMeasure(id: String)

    var payload: [String: Any] {
        switch self {
        case let .setVisibility(id, visible):
            ["command": "setVisibility", "args": [id, visible]]
        case let .select(id):
            ["command": "select", "args": [id]]
        case let .isolate(id):
            ["command": "isolate", "args": [id]]
        case .showAll:
            ["command": "showAll", "args": []]
        case let .setExplode(value):
            ["command": "setExplode", "args": [value]]
        case let .animateExplode(value):
            ["command": "animateExplode", "args": [value]]
        case let .setMeasureMode(enabled, mode):
            ["command": "setMeasureMode", "args": [enabled, mode]]
        case .beginDistanceMeasurement:
            ["command": "beginDistanceMeasurement", "args": []]
        case .clearMeasurement:
            ["command": "clearMeasurement", "args": []]
        case let .setSnapMode(mode):
            ["command": "setSnapMode", "args": [mode]]
        case let .setSelectionMeasurementResult(text):
            ["command": "setSelectionMeasurementResult", "args": [text]]
        case let .setPartGhost(id, enabled):
            ["command": "setPartGhost", "args": [id, enabled]]
        case let .setPartEdges(id, json):
            ["command": "setPartEdges", "args": [id, json ?? NSNull()] as [Any]]
        case let .setSection(enabled, axis, offset, flipped, rebuildCaps):
            ["command": "setSection", "args": [enabled, axis, offset, flipped, rebuildCaps]]
        case let .beginModel(treeJSON):
            ["command": "beginModel", "args": [treeJSON]]
        case let .addModelPart(json):
            ["command": "addModelPart", "args": [json]]
        case .endModel:
            ["command": "endModel", "args": []]
        case .frameAll:
            ["command": "frameAll", "args": []]
        case .resetView:
            ["command": "resetView", "args": []]
        case let .debug(name):
            ["command": name, "args": []]
        case let .debugVertexMeasure(id):
            ["command": "debugVertexMeasure", "args": [id]]
        }
    }
}
