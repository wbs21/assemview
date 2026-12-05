import Foundation

/// Owns the native document lifecycle, cache, hashing and tessellation.
/// UI state is reported through callbacks so AppModel stays a presentation model.
@MainActor
final class DocumentSession {
    let kernel = KernelClient()
    private let fileManager = FileManager.default
    private var loadTask: Task<Void, Never>?
    private var token = UUID()

    var onStart: ((String) -> Void)?
    var onTree: ((String, String) -> Void)?
    var onPart: ((KernelMesh) -> Void)?
    var onProgress: ((Double, String) -> Void)?
    var onFinish: ((Bool) -> Void)?
    var onError: ((Error) -> Void)?

    func open(url: URL) {
        loadTask?.cancel()
        kernel.cancel()
        let token = UUID()
        self.token = token

        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed { url.stopAccessingSecurityScopedResource() }
        }

        let localURL: URL
        do {
            localURL = try copyToCache(url)
        } catch {
            onError?(error)
            return
        }

        onStart?(url.lastPathComponent)
        let kernel = self.kernel
        loadTask = Task { [weak self] in
            guard let self else { return }
            do {
                let hash = try await Task.detached(priority: .userInitiated) {
                    try kernel.fileHash(localURL)
                }.value
                try Task.checkCancellation()

                let treeJSON = try await Task.detached(priority: .userInitiated) {
                    try kernel.open(path: localURL.path)
                }.value
                try Task.checkCancellation()

                guard let root = Self.decodeTree(treeJSON) else {
                    throw KernelError(message: "Could not decode the STEP tree")
                }
                let parts = Self.partNodes(in: root)
                guard !parts.isEmpty else {
                    throw KernelError(message: "The STEP file contains no parts")
                }

                guard self.token == token else { return }
                self.onTree?(treeJSON, hash)

                if let cached = kernel.cachedModel(hash: hash) {
                    NSLog("[AssemView] cache hit: %@", hash)
                    self.onProgress?(0, L10n.text("Loading cached meshes…"))
                    for (index, mesh) in cached.meshes.enumerated() {
                        try Task.checkCancellation()
                        let part = KernelMesh(
                            id: mesh.id,
                            name: mesh.name,
                            url: "assemview://viewer/mesh/\(mesh.file)",
                            fileName: mesh.file,
                            color: mesh.color,
                            edgesJSON: mesh.edges
                        )
                        guard self.token == token else { return }
                        self.onPart?(part)
                        self.onProgress?(
                            Double(index + 1) / Double(cached.meshes.count),
                            L10n.format("Preparing part %d of %d…", index + 1, cached.meshes.count)
                        )
                    }
                } else {
                    var produced: [KernelMesh] = []
                    let slowLoad = ProcessInfo.processInfo.arguments.contains("-SlowLoad")
                    for (index, part) in parts.enumerated() {
                        try Task.checkCancellation()
                        if slowLoad {
                            try? await Task.sleep(nanoseconds: 250_000_000)
                        }
                        let file = try await Task.detached(priority: .userInitiated) {
                            try kernel.tessellate(
                                nodeID: part.id,
                                fileName: "\(hash)-part-\(index).bin"
                            )
                        }.value
                        try Task.checkCancellation()
                        let edgesJSON = try? await Task.detached(priority: .utility) {
                            try kernel.edgesJSON(nodeID: part.id)
                        }.value
                        let mesh = KernelMesh(
                            id: part.id,
                            name: part.name,
                            url: "assemview://viewer/mesh/\(file.lastPathComponent)",
                            fileName: file.lastPathComponent,
                            color: part.color,
                            edgesJSON: edgesJSON
                        )
                        produced.append(mesh)
                        guard self.token == token else { return }
                        self.onPart?(mesh)
                        self.onProgress?(
                            Double(index + 1) / Double(parts.count),
                            L10n.format("Preparing part %d of %d…", index + 1, parts.count)
                        )
                    }

                    if !Task.isCancelled {
                        try kernel.saveCache(hash: hash, treeJSON: treeJSON, meshes: produced)
                        kernel.evictCaches(keeping: hash)
                    }
                }

                guard self.token == token else { return }
                self.onFinish?(false)
            } catch {
                guard self.token == token else { return }
                if Task.isCancelled {
                    self.onFinish?(true)
                } else {
                    self.onError?(error)
                }
            }
        }
    }

    func cancel() {
        loadTask?.cancel()
        kernel.cancel()
    }

    private func copyToCache(_ url: URL) throws -> URL {
        let models = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Kernel/Models", isDirectory: true)
        try fileManager.createDirectory(at: models, withIntermediateDirectories: true)
        let destination = models.appendingPathComponent("\(UUID().uuidString)-\(url.lastPathComponent)")
        try fileManager.copyItem(at: url, to: destination)
        kernel.cleanupModels(keeping: destination)
        return destination
    }

    private nonisolated static func decodeTree(_ json: String) -> AssemblyNode? {
        guard let data = json.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(AssemblyNode.self, from: data)
    }

    private nonisolated static func partNodes(in node: AssemblyNode) -> [AssemblyNode] {
        var result: [AssemblyNode] = []
        if node.isPart { result.append(node) }
        node.children?.forEach { result.append(contentsOf: partNodes(in: $0)) }
        return result
    }
}
