import Foundation

struct KernelError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

/// Thin Swift wrapper around the native OCCT C ABI.
///
/// OCCT documents are not thread-safe, so all calls are serialised by a lock.
/// Mesh data is written to the caches directory and served to the web view
/// through the `assemview://viewer/mesh/...` scheme.
final class KernelClient: @unchecked Sendable {
    private var document: OpaquePointer?
    private let lock = NSLock()
    private let fileManager = FileManager.default

    var meshDirectory: URL {
        let caches = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        return caches.appendingPathComponent("Kernel/Meshes", isDirectory: true)
    }

    var version: String {
        String(cString: av_version())
    }

    func open(path: String) throws -> String {
        lock.lock()
        defer { lock.unlock() }
        closeLocked()

        var options = av_tessellation_options(
            linear_deflection: 0.12,
            angular_deflection: 0.5,
            parallel: 1
        )
        let error = UnsafeMutablePointer<av_error>.allocate(capacity: 1)
        defer { error.deallocate() }

        guard let opened = av_document_open_step(path, &options, error) else {
            throw KernelError(message: errorMessage(error, fallback: "STEP open failed"))
        }
        document = opened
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
        lock.lock()
        defer { lock.unlock() }
        if let document {
            av_document_cancel(document)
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
        if let document {
            av_document_close(document)
            self.document = nil
        }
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
