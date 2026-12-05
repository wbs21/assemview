import Foundation

/// Owns the native document lifecycle, cache, hashing and tessellation.
/// UI state is reported through callbacks so AppModel stays a presentation model.
@MainActor
final class DocumentSession {
    let kernel = KernelClient()
    private var loadTask: Task<Void, Never>?
    private var token = UUID()
    private var openSequence: UInt64 = 0

    var onStart: ((String) -> Void)?
    var onTree: ((String, AssemblyNode) -> Void)?
    var onPart: ((KernelMesh) -> Void)?
    var onProgress: ((Double, String) -> Void)?
    var onFinish: ((Bool) -> Void)?
    var onError: ((Error) -> Void)?

    func open(url: URL) {
        loadTask?.cancel()
        kernel.cancel()

        let token = UUID()
        self.token = token
        openSequence &+= 1
        let sequence = openSequence
        onStart?(url.lastPathComponent)

        let kernel = self.kernel
        loadTask = Task { [weak self] in
            guard let self else { return }
            do {
                let localURL = try await Task.detached(priority: .userInitiated) {
                    try Self.copyToCache(url, kernel: kernel)
                }.value
                try Task.checkCancellation()
                guard self.token == token else { return }

                let hash = try await Task.detached(priority: .userInitiated) {
                    try kernel.fileHash(localURL)
                }.value
                try Task.checkCancellation()

                let treeJSON = try await Task.detached(priority: .userInitiated) {
                    try kernel.open(path: localURL.path, sequence: sequence)
                }.value
                try Task.checkCancellation()
                guard let treeJSON else { return }

                let root = try Self.decodeTree(treeJSON)
                let parts = Self.partNodes(in: root)
                guard !parts.isEmpty else {
                    throw KernelError(message: "The STEP file contains no parts")
                }

                guard self.token == token else { return }
                self.onTree?(treeJSON, root)

                let cached = await Task.detached(priority: .userInitiated) {
                    kernel.cachedModel(hash: hash)
                }.value

                if let cached, !cached.meshes.isEmpty {
                    #if DEBUG
                    NSLog("[AssemView] cache hit: %@", hash)
                    #endif
                    self.onProgress?(0, L10n.text("Loading cached meshes…"))
                    for (index, mesh) in cached.meshes.enumerated() {
                        try Task.checkCancellation()
                        guard self.token == token else { return }
                        self.onPart?(KernelMesh(
                            id: mesh.id,
                            name: mesh.name,
                            url: "assemview://viewer/mesh/\(mesh.file)",
                            fileName: mesh.file,
                            color: mesh.color,
                            edgesJSON: mesh.edges
                        ))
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
                            try await Task.sleep(nanoseconds: 250_000_000)
                        }

                        let file = try await Task.detached(priority: .userInitiated) {
                            try kernel.tessellate(
                                nodeID: part.id,
                                fileName: "\(hash)-part-\(index).bin"
                            )
                        }.value
                        try Task.checkCancellation()

                        let edgesJSON: String?
                        do {
                            edgesJSON = try await Task.detached(priority: .utility) {
                                try kernel.edgesJSON(nodeID: part.id)
                            }.value
                        } catch {
                            edgesJSON = nil
                            #if DEBUG
                            NSLog("[AssemView] edge data skipped for %@: %@", part.id, error.localizedDescription)
                            #endif
                        }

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
                        do {
                            try await Task.detached(priority: .utility) {
                                try kernel.saveCache(hash: hash, treeJSON: treeJSON, meshes: produced)
                                kernel.evictCaches(keeping: hash)
                            }.value
                        } catch {
                            // Cache writes are an optimisation; the loaded model stays usable.
                            #if DEBUG
                            NSLog("[AssemView] cache write failed: %@", error.localizedDescription)
                            #endif
                        }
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

    private nonisolated static func copyToCache(_ url: URL, kernel: KernelClient) throws -> URL {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed { url.stopAccessingSecurityScopedResource() }
        }

        let fileManager = FileManager.default
        let models = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Kernel/Models", isDirectory: true)
        try fileManager.createDirectory(at: models, withIntermediateDirectories: true)
        let destination = models.appendingPathComponent("\(UUID().uuidString)-\(url.lastPathComponent)")
        try fileManager.copyItem(at: url, to: destination)
        kernel.cleanupModels(keeping: destination)
        return destination
    }

    private nonisolated static func decodeTree(_ json: String) throws -> AssemblyNode {
        do {
            return try JSONDecoder().decode(AssemblyNode.self, from: Data(json.utf8))
        } catch {
            throw KernelError(message: "Could not decode the STEP tree: \(error.localizedDescription)")
        }
    }

    private nonisolated static func partNodes(in node: AssemblyNode) -> [AssemblyNode] {
        var result: [AssemblyNode] = []
        if node.isPart { result.append(node) }
        node.children?.forEach { result.append(contentsOf: partNodes(in: $0)) }
        return result
    }
}
