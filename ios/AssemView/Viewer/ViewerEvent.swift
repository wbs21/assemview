import Foundation

struct FaceTarget: Equatable {
    let nodeID: String
    let faceIndex: Int32
}

struct EntityTarget: Equatable {
    let nodeID: String
    let kind: Int32
    let index: Int32
}

/// Typed representation of messages posted by the embedded WebView viewer.
///
/// Keeping the wire decoding here means `AppModel` never has to walk raw
/// string-keyed dictionaries itself.
enum ViewerEvent: Equatable {
    case ready(demo: Bool, tree: AssemblyNode?)
    case selection(id: String?)
    case measurement(
        id: String?,
        value: Double,
        unit: String,
        exact: Bool,
        angle: Double?,
        mode: MeasurementMode?,
        pending: Bool
    )
    case explode(Double)
    case status(String)
    case inspect(FaceTarget)
    case edgeMeasure(FaceTarget, edgeIndex: Int32)
    case entityMeasure(a: EntityTarget, b: EntityTarget, mode: MeasurementMode, id: String?)
    case measure(a: FaceTarget, b: FaceTarget, mode: MeasurementMode?, id: String?)
    case error(String)

    init?(_ message: [String: Any]) {
        guard let type = message["type"] as? String else { return nil }

        switch type {
        case "ready":
            self = .ready(
                demo: message["demo"] as? Bool ?? false,
                tree: Self.decodeTree(message["tree"])
            )

        case "selection":
            self = .selection(id: message["id"] as? String)

        case "measurement":
            guard let value = Self.double(message["value"]) else { return nil }
            self = .measurement(
                id: message["id"] as? String,
                value: value,
                unit: message["unit"] as? String ?? "mm",
                exact: message["exact"] as? Bool ?? false,
                angle: Self.double(message["angle"]),
                mode: (message["mode"] as? String).flatMap(MeasurementMode.init(rawValue:)),
                pending: message["pending"] as? Bool ?? false
            )

        case "explode":
            guard let value = Self.double(message["value"]) else { return nil }
            self = .explode(value)

        case "status":
            guard let text = message["message"] as? String else { return nil }
            self = .status(text)

        case "inspectRequest":
            guard let target = Self.faceTarget(message["a"]),
                  target.faceIndex >= 0 else { return nil }
            self = .inspect(target)

        case "edgeMeasureRequest":
            guard let dictionary = message["a"] as? [String: Any],
                  let nodeID = dictionary["nodeId"] as? String,
                  let edgeIndex = Self.int32(dictionary["edgeIndex"]),
                  edgeIndex >= 0 else { return nil }
            self = .edgeMeasure(
                FaceTarget(nodeID: nodeID, faceIndex: -1),
                edgeIndex: edgeIndex
            )

        case "entityMeasureRequest":
            guard let a = Self.entityTarget(message["a"]),
                  let b = Self.entityTarget(message["b"]) else { return nil }
            self = .entityMeasure(
                a: a,
                b: b,
                mode: (message["mode"] as? String).flatMap(MeasurementMode.init(rawValue:)) ?? .angle,
                id: message["id"] as? String
            )

        case "measureRequest":
            guard let a = Self.faceTarget(message["a"]),
                  let b = Self.faceTarget(message["b"]) else { return nil }
            self = .measure(
                a: a,
                b: b,
                mode: (message["mode"] as? String).flatMap(MeasurementMode.init(rawValue:)),
                id: message["id"] as? String
            )

        case "error":
            self = .error(message["message"] as? String ?? L10n.text("3D viewport error"))

        default:
            return nil
        }
    }

    private static func double(_ value: Any?) -> Double? {
        if let number = value as? NSNumber { return number.doubleValue }
        if let value = value as? Double { return value }
        if let value = value as? Int { return Double(value) }
        return nil
    }

    private static func int32(_ value: Any?) -> Int32? {
        if let number = value as? NSNumber { return number.int32Value }
        if let value = value as? Int { return Int32(exactly: value) }
        return nil
    }

    private static func faceTarget(_ value: Any?) -> FaceTarget? {
        guard let dictionary = value as? [String: Any],
              let nodeID = dictionary["nodeId"] as? String else { return nil }
        let faceIndex = int32(dictionary["faceIndex"]) ?? -1
        return FaceTarget(nodeID: nodeID, faceIndex: faceIndex)
    }

    private static func entityTarget(_ value: Any?) -> EntityTarget? {
        guard let dictionary = value as? [String: Any],
              let nodeID = dictionary["nodeId"] as? String,
              let index = int32(dictionary["index"]),
              let kind = entityKind(dictionary["kind"]) else { return nil }
        return EntityTarget(nodeID: nodeID, kind: kind, index: index)
    }

    private static func entityKind(_ value: Any?) -> Int32? {
        switch value as? String {
        case "face": 1
        case "edge": 2
        default: nil
        }
    }

    private static func decodeTree(_ raw: Any?) -> AssemblyNode? {
        guard let raw,
              JSONSerialization.isValidJSONObject(raw),
              let data = try? JSONSerialization.data(withJSONObject: raw) else { return nil }
        return try? JSONDecoder().decode(AssemblyNode.self, from: data)
    }
}
