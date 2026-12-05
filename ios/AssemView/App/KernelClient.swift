import CryptoKit
import Foundation

struct KernelError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

struct CachedMesh: Codable, Sendable {
    let id: String
    let name: String
    let file: String
    let color: [Double]?
    let edges: String?
}

struct CachedManifest: Codable, Sendable {
    let version: Int
    let kernel: String
    let deflection: Double
    let tree: String
    let meshes: [CachedMesh]
}

struct CachedModel: Sendable {
    let treeJSON: String
    let meshes: [CachedMesh]
}

/// Thin Swift wrapper around the native OCCT C ABI.
///
/// OCCT documents are not thread-safe, so all calls are serialised by a lock.
/// Mesh data is written to the caches directory and served to the web view
/// through the `assemview://viewer/mesh/...` scheme.
final class KernelClient: @unchecked Sendable {
    private var document: OpaquePointer?
    private let lock = NSLock()
    private let cancelLock = NSLock()
    private var cancelDocument: OpaquePointer?
    private let fileManager = FileManager.default

    static let linearDeflection = 0.12
    static let angularDeflection = 0.5

    var meshDirectory: URL {
        let caches = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        return caches.appendingPathComponent("Kernel/Meshes", isDirectory: true)
    }

    var modelsDirectory: URL {
        let caches = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        return caches.appendingPathComponent("Kernel/Models", isDirectory: true)
    }

    var cacheRoot: URL {
        let caches = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        return caches.appendingPathComponent("Kernel/Cache", isDirectory: true)
    }

    var version: String {
        String(cString: av_version())
    }

    func fileHash(_ url: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var hasher = SHA256()
        while true {
            let data = try handle.read(upToCount: 1 << 20) ?? Data()
            if data.isEmpty { break }
            hasher.update(data: data)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    func cachedModel(hash: String) -> CachedModel? {
        let directory = cacheRoot.appendingPathComponent(hash, isDirectory: true)
        let manifestURL = directory.appendingPathComponent("manifest.json")
        let treeURL = directory.appendingPathComponent("tree.json")
        guard let manifestData = try? Data(contentsOf: manifestURL),
              let manifest = try? JSONDecoder().decode(CachedManifest.self, from: manifestData),
              manifest.version == 3,
              manifest.kernel == version,
              abs(manifest.deflection - Self.linearDeflection) < 1e-9,
              let treeData = try? Data(contentsOf: treeURL),
              let treeJSON = String(data: treeData, encoding: .utf8) else {
            return nil
        }
        for mesh in manifest.meshes {
            let file = meshDirectory.appendingPathComponent(mesh.file)
            guard fileManager.fileExists(atPath: file.path) else { return nil }
        }
        return CachedModel(treeJSON: treeJSON, meshes: manifest.meshes)
    }

    func saveCache(hash: String, treeJSON: String, meshes: [KernelMesh]) throws {
        let directory = cacheRoot.appendingPathComponent(hash, isDirectory: true)
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data(treeJSON.utf8).write(to: directory.appendingPathComponent("tree.json"), options: .atomic)

        let cachedMeshes = meshes.map {
            CachedMesh(id: $0.id, name: $0.name, file: $0.fileName, color: $0.color, edges: $0.edgesJSON)
        }
        let manifest = CachedManifest(
            version: 3,
            kernel: version,
            deflection: Self.linearDeflection,
            tree: "tree.json",
            meshes: cachedMeshes
        )
        let data = try JSONEncoder().encode(manifest)
        try data.write(to: directory.appendingPathComponent("manifest.json"), options: .atomic)
    }

    func evictCaches(keeping hash: String) {
        if let contents = try? fileManager.contentsOfDirectory(
            at: cacheRoot,
            includingPropertiesForKeys: nil
        ) {
            for directory in contents where directory.lastPathComponent != hash {
                try? fileManager.removeItem(at: directory)
            }
        }
        if let meshes = try? fileManager.contentsOfDirectory(
            at: meshDirectory,
            includingPropertiesForKeys: nil
        ) {
            let prefix = "\(hash)-"
            for file in meshes where !file.lastPathComponent.hasPrefix(prefix) {
                try? fileManager.removeItem(at: file)
            }
        }
    }

    func open(path: String) throws -> String {
        lock.lock()
        defer { lock.unlock() }
        closeLocked()

        var options = av_tessellation_options(
            linear_deflection: Self.linearDeflection,
            angular_deflection: Self.angularDeflection,
            parallel: 1
        )
        let error = UnsafeMutablePointer<av_error>.allocate(capacity: 1)
        defer { error.deallocate() }

        guard let opened = av_document_open_step(path, &options, error) else {
            throw KernelError(message: errorMessage(error, fallback: "STEP open failed"))
        }
        document = opened
        cancelLock.lock()
        cancelDocument = opened
        cancelLock.unlock()
        av_document_reset_cancel(opened)

        guard let tree = av_document_tree_json(opened, error) else {
            closeLocked()
            throw KernelError(message: errorMessage(error, fallback: "STEP tree failed"))
        }
        defer { av_string_free(tree) }
        return String(cString: tree)
    }

    func tessellate(nodeID: String, fileName: String) throws -> URL {
        lock.lock()
        defer { lock.unlock() }
        guard let document else {
            throw KernelError(message: "No STEP document is open")
        }

        try fileManager.createDirectory(at: meshDirectory, withIntermediateDirectories: true)
        let output = meshDirectory.appendingPathComponent(fileName)
        let error = UnsafeMutablePointer<av_error>.allocate(capacity: 1)
        defer { error.deallocate() }

        guard av_document_tessellate(document, nodeID, output.path, error) != 0 else {
            throw KernelError(message: errorMessage(error, fallback: "Tessellation failed"))
        }
        return output
    }

    func edgesJSON(nodeID: String) throws -> String {
        lock.lock()
        defer { lock.unlock() }
        guard let document else {
            throw KernelError(message: "No STEP document is open")
        }
        let error = UnsafeMutablePointer<av_error>.allocate(capacity: 1)
        defer { error.deallocate() }
        guard let result = av_document_edges_json(document, nodeID, error) else {
            throw KernelError(message: errorMessage(error, fallback: "Edge query failed"))
        }
        defer { av_string_free(result) }
        return String(cString: result)
    }

    func edgeLength(nodeID: String, edgeIndex: Int32) throws -> String {
        lock.lock()
        defer { lock.unlock() }
        guard let document else {
            throw KernelError(message: "No STEP document is open")
        }
        let error = UnsafeMutablePointer<av_error>.allocate(capacity: 1)
        defer { error.deallocate() }
        guard let result = av_document_edge_length_json(document, nodeID, edgeIndex, error) else {
            throw KernelError(message: errorMessage(error, fallback: "Edge measurement failed"))
        }
        defer { av_string_free(result) }
        return String(cString: result)
    }

    func section(normal: [Double], point: [Double]) throws -> String {
        lock.lock()
        defer { lock.unlock() }
        guard let document else {
            throw KernelError(message: "No STEP document is open")
        }
        guard normal.count == 3, point.count == 3 else {
            throw KernelError(message: "Invalid section plane")
        }

        let error = UnsafeMutablePointer<av_error>.allocate(capacity: 1)
        defer { error.deallocate() }
        guard let result = av_document_section_json(
            document,
            normal[0], normal[1], normal[2],
            point[0], point[1], point[2],
            error
        ) else {
            throw KernelError(message: errorMessage(error, fallback: "Section failed"))
        }
        defer { av_string_free(result) }
        return String(cString: result)
    }

    func faceInfo(nodeID: String, faceIndex: Int32) throws -> String {
        lock.lock()
        defer { lock.unlock() }
        guard let document else {
            throw KernelError(message: "No STEP document is open")
        }

        let error = UnsafeMutablePointer<av_error>.allocate(capacity: 1)
        defer { error.deallocate() }
        guard let result = av_document_face_info_json(document, nodeID, faceIndex, error) else {
            throw KernelError(message: errorMessage(error, fallback: "Face info failed"))
        }
        defer { av_string_free(result) }
        return String(cString: result)
    }

    func faceNormal(nodeID: String, faceIndex: Int32, x: Double, y: Double, z: Double) throws -> String {
        lock.lock()
        defer { lock.unlock() }
        guard let document else {
            throw KernelError(message: "No STEP document is open")
        }
        let error = UnsafeMutablePointer<av_error>.allocate(capacity: 1)
        defer { error.deallocate() }
        guard let result = av_document_face_normal_json(
            document, nodeID, faceIndex, x, y, z, error
        ) else {
            throw KernelError(message: errorMessage(error, fallback: "Face normal failed"))
        }
        defer { av_string_free(result) }
        return String(cString: result)
    }

    func entityDirection(nodeID: String, kind: Int32, index: Int32) throws -> String {
        lock.lock()
        defer { lock.unlock() }
        guard let document else {
            throw KernelError(message: "No STEP document is open")
        }
        let error = UnsafeMutablePointer<av_error>.allocate(capacity: 1)
        defer { error.deallocate() }
        guard let result = av_document_entity_direction_json(document, nodeID, kind, index, error) else {
            throw KernelError(message: errorMessage(error, fallback: "Entity direction failed"))
        }
        defer { av_string_free(result) }
        return String(cString: result)
    }

    func measureEntities(a: MeasureEntity, b: MeasureEntity, reference: [Double]? = nil) throws -> String {
        lock.lock()
        defer { lock.unlock() }
        guard let document else {
            throw KernelError(message: "No STEP document is open")
        }

        let error = UnsafeMutablePointer<av_error>.allocate(capacity: 1)
        defer { error.deallocate() }
        guard let result = av_document_entity_measure_json(
            document,
            a.nodeID,
            a.kind,
            a.index,
            b.nodeID,
            b.kind,
            b.index,
            reference?.count == 3 ? reference![0] : 0,
            reference?.count == 3 ? reference![1] : 0,
            reference?.count == 3 ? reference![2] : 0,
            error
        ) else {
            throw KernelError(message: errorMessage(error, fallback: "Entity measurement failed"))
        }
        defer { av_string_free(result) }
        return String(cString: result)
    }

    func measure(nodeA: String, faceA: Int32, nodeB: String, faceB: Int32) throws -> String {
        lock.lock()
        defer { lock.unlock() }
        guard let document else {
            throw KernelError(message: "No STEP document is open")
        }

        let error = UnsafeMutablePointer<av_error>.allocate(capacity: 1)
        defer { error.deallocate() }
        guard let result = av_document_measure_json(document, nodeA, faceA, nodeB, faceB, error) else {
            throw KernelError(message: errorMessage(error, fallback: "Measurement failed"))
        }
        defer { av_string_free(result) }
        return String(cString: result)
    }

    func cancel() {
        // Cancellation must not wait for the main document lock: tessellation
        // holds that lock while it runs, so waiting here would make cancel a no-op.
        cancelLock.lock()
        defer { cancelLock.unlock() }
        if let cancelDocument {
            av_document_cancel(cancelDocument)
        }
    }

    func cleanupModels(keeping current: URL) {
        guard let contents = try? fileManager.contentsOfDirectory(
            at: modelsDirectory,
            includingPropertiesForKeys: nil
        ) else { return }
        for file in contents where file.lastPathComponent != current.lastPathComponent {
            try? fileManager.removeItem(at: file)
        }
    }

    func cleanupMeshes(keeping files: [URL]) {
        let keep = Set(files.map(\.lastPathComponent))
        guard let contents = try? fileManager.contentsOfDirectory(
            at: meshDirectory,
            includingPropertiesForKeys: nil
        ) else { return }
        for file in contents where !keep.contains(file.lastPathComponent) {
            try? fileManager.removeItem(at: file)
        }
    }

    func close() {
        lock.lock()
        defer { lock.unlock() }
        closeLocked()
    }

    private func closeLocked() {
        // Keep cancelLock while freeing so cancel() cannot use a freed document.
        cancelLock.lock()
        cancelDocument = nil
        if let document {
            av_document_close(document)
            self.document = nil
        }
        cancelLock.unlock()
    }

    private func errorMessage(_ error: UnsafeMutablePointer<av_error>, fallback: String) -> String {
        let status = error.pointee.status
        let message = withUnsafePointer(to: &error.pointee.message) { pointer in
            pointer.withMemoryRebound(to: CChar.self, capacity: 512) { chars in
                String(cString: chars)
            }
        }
        if message.isEmpty || message == "ok" {
            return "\(fallback) (status \(status.rawValue))"
        }
        return "\(fallback): \(message)"
    }
}


struct MeasureEntity: Sendable {
    let nodeID: String
    let kind: Int32
    let index: Int32
}
