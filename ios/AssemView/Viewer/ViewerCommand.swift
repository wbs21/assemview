import Foundation

enum ViewerCommand {
    case setVisibility(id: String, visible: Bool)
    case select(id: String)
    case isolate(id: String)
    case showAll
    case setExplode(Double)
    case animateExplode(Double)
    case setDisplayMode(String)
    case setMeasureMode(enabled: Bool, mode: String)
    case clearMeasurement
    case setPartGhost(id: String, enabled: Bool)
    case setSection(enabled: Bool, axis: String, offset: Double, flipped: Bool)
    case beginModel(treeJSON: String)
    case addModelPart(json: String)
    case endModel
    case frameAll
    case resetView
    case debug(String)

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
        case let .setDisplayMode(mode):
            ["command": "setDisplayMode", "args": [mode]]
        case let .setMeasureMode(enabled, mode):
            ["command": "setMeasureMode", "args": [enabled, mode]]
        case .clearMeasurement:
            ["command": "clearMeasurement", "args": []]
        case let .setPartGhost(id, enabled):
            ["command": "setPartGhost", "args": [id, enabled]]
        case let .setSection(enabled, axis, offset, flipped):
            ["command": "setSection", "args": [enabled, axis, offset, flipped]]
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
        }
    }
}
