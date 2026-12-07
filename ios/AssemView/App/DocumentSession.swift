import Foundation

/// Owns the native document lifecycle, cache, hashing and tessellation.
/// UI state is reported through callbacks so AppModel stays a presentation model.
@MainActor
final class DocumentSession {
    let kernel = KernelClient()
    private var loadTask: Task<Void, Never>?
    private var edgeTask: Task<Void, Never>?
    private var edgeDeliveryTask: Task<Void, Never>?
    private var token = UUID()
    private var openSequence: UInt64 = 0
    private var currentHash: String?
    private var currentTreeJSON: String?
    private var currentParts: [AssemblyNode] = []
    private var currentMeshes: [KernelMesh] = []
    private var currentEdgeFiles: [String: String] = [:]
    private var deliveredEdgeIDs: Set<String> = []
    private var measurementEdgesRequested = false

    var onStart: ((String) -> Void)?
    var onTree: ((String, AssemblyNode, String) -> Void)?
    var onPart: ((KernelMesh) -> Void)?
    var onPartEdges: ((String, String) -> Void)?
    var onProgress: ((Double, String) -> Void)?
    var onFinish: ((Bool) -> Void)?
    var onError: ((Error) -> Void)?

    func open(url: URL) {
        loadTask?.cancel()
        edgeTask?.cancel()
        edgeDeliveryTask?.cancel()
        kernel.cancel()
        resetCurrentDocument()

        let token = UUID()
        self.token = token
        openSequence &+= 1
        let sequence = openSequence
        onStart?(url.lastPathComponent)

        let kernel = self.kernel
        loadTask = Task { [weak self] in
            guard let self else { return }
            let startedAt = Date()
            func elapsed() -> String {
                String(format: "%.2fs", Date().timeIntervalSince(startedAt))
            }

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
                #if DEBUG
                NSLog("[AssemView] timing hash %@ at %@", hash, elapsed())
                #endif

                let cached = await Task.detached(priority: .userInitiated) {
                    kernel.cachedModel(hash: hash)
                }.value

                var treeJSON: String?
                var openedXBF = false
                if let xbfURL = cached?.xbfURL {
                    do {
                        treeJSON = try await Task.detached(priority: .userInitiated) {
                            try kernel.openXBF(path: xbfURL.path, sequence: sequence)
                        }.value
                        openedXBF = treeJSON != nil
                        #if DEBUG
                        NSLog("[AssemView] timing XBF open at %@", elapsed())
                        #endif
                    } catch {
                        #if DEBUG
                        NSLog("[AssemView] XBF cache miss: %@", error.localizedDescription)
                        #endif
                    }
                }

                if treeJSON == nil {
                    treeJSON = try await Task.detached(priority: .userInitiated) {
                        try kernel.open(path: localURL.path, sequence: sequence)
                    }.value
                    #if DEBUG
                    NSLog("[AssemView] timing STEP open at %@", elapsed())
                    #endif
                }
                try Task.checkCancellation()
                guard let treeJSON else { return }

                let root = try Self.decodeTree(treeJSON)
                let parts = Self.partNodes(in: root)
                guard !parts.isEmpty else {
                    throw KernelError(message: "The STEP file contains no parts")
                }

                guard self.token == token else { return }
                self.onTree?(treeJSON, root, hash)
                #if DEBUG
                NSLog("[AssemView] timing tree ready at %@", elapsed())
                #endif

                if let cached, !cached.meshes.isEmpty {
                    #if DEBUG
                    NSLog("[AssemView] cache hit: %@ (xbf=%@)", hash, openedXBF ? "yes" : "no")
                    #endif
                    self.onProgress?(0.03, L10n.text("Loading cached meshes…"))
                    var meshes: [KernelMesh] = []
                    meshes.reserveCapacity(cached.meshes.count)
                    for (index, mesh) in cached.meshes.enumerated() {
                        try Task.checkCancellation()
                        guard self.token == token else { return }
                        let kernelMesh = KernelMesh(
                            id: mesh.id,
                            name: mesh.name,
                            url: "assemview://viewer/mesh/\(mesh.file)",
                            fileName: mesh.file,
                            color: mesh.color,
                            edgesJSON: nil,
                            transform: mesh.transform
                        )
                        meshes.append(kernelMesh)
                        self.onPart?(kernelMesh)
                        self.onProgress?(
                            0.03 + 0.97 * Double(index + 1) / Double(cached.meshes.count),
                            L10n.format("Preparing part %d of %d…", index + 1, cached.meshes.count)
                        )
                    }
                    self.currentHash = hash
                    self.currentTreeJSON = treeJSON
                    self.currentParts = parts
                    self.currentMeshes = meshes
                    self.currentEdgeFiles = Dictionary(uniqueKeysWithValues: cached.meshes.compactMap {
                        guard let file = $0.edgesFile else { return nil }
                        return ($0.id, file)
                    })
                    #if DEBUG
                    NSLog("[AssemView] timing cached meshes ready at %@", elapsed())
                    #endif
                } else {
                    self.onProgress?(0.02, L10n.text("Preparing geometry…"))
                    do {
                        try await Task.detached(priority: .userInitiated) {
                            try kernel.meshAll()
                        }.value
                    } catch {
                        #if DEBUG
                        NSLog("[AssemView] parallel mesh preparation skipped: %@", error.localizedDescription)
                        #endif
                    }
                    try Task.checkCancellation()
                    #if DEBUG
                    NSLog("[AssemView] timing geometry prepared at %@", elapsed())
                    #endif

                    var produced: [KernelMesh] = []
                    var meshFileByGeometryKey: [String: String] = [:]
                    let slowLoad = ProcessInfo.processInfo.arguments.contains("-SlowLoad")
                    for (index, part) in parts.enumerated() {
                        try Task.checkCancellation()
                        if slowLoad {
                            try await Task.sleep(nanoseconds: 250_000_000)
                        }

                        let geometryKey = part.geometryKey ?? part.id
                        let fileName: String
                        if let existing = meshFileByGeometryKey[geometryKey] {
                            fileName = existing
                        } else {
                            fileName = "\(hash)-part-\(index).bin"
                            _ = try await Task.detached(priority: .userInitiated) {
                                try kernel.tessellate(nodeID: part.id, fileName: fileName)
                            }.value
                            meshFileByGeometryKey[geometryKey] = fileName
                        }
                        try Task.checkCancellation()

                        let mesh = KernelMesh(
                            id: part.id,
                            name: part.name,
                            url: "assemview://viewer/mesh/\(fileName)",
                            fileName: fileName,
                            color: part.color,
                            edgesJSON: nil,
                            transform: part.transform
                        )
                        produced.append(mesh)
                        guard self.token == token else { return }
                        self.onPart?(mesh)
                        self.onProgress?(
                            0.03 + 0.97 * Double(index + 1) / Double(parts.count),
                            L10n.format("Preparing part %d of %d…", index + 1, parts.count)
                        )
                    }

                    self.currentHash = hash
                    self.currentTreeJSON = treeJSON
                    self.currentParts = parts
                    self.currentMeshes = produced
                    self.currentEdgeFiles = [:]

                    if !Task.isCancelled {
                        let xbfURL = kernel.xbfURL(hash: hash)
                        do {
                            try await Task.detached(priority: .utility) {
                                if !openedXBF {
                                    try kernel.saveXBF(to: xbfURL)
                                }
                                try kernel.saveCache(hash: hash, treeJSON: treeJSON, meshes: produced)
                                kernel.evictCaches(keeping: hash, maxEntries: 5)
                            }.value
                        } catch {
                            // Cache writes are an optimisation; the loaded model stays usable.
                            #if DEBUG
                            NSLog("[AssemView] cache write failed: %@", error.localizedDescription)
                            #endif
                        }
                    }
                    #if DEBUG
                    NSLog("[AssemView] timing meshes and cache ready at %@", elapsed())
                    #endif
                }

                guard self.token == token else { return }
                self.onFinish?(false)
                self.startEdgePreparation(token: token)
                #if DEBUG
                NSLog("[AssemView] timing finished at %@", elapsed())
                #endif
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

    private func startEdgePreparation(token: UUID) {
        edgeTask?.cancel()
        guard let hash = currentHash,
              let treeJSON = currentTreeJSON,
              !currentParts.isEmpty,
              !currentMeshes.isEmpty else { return }

        let parts = currentParts
        let meshes = currentMeshes
        let meshesByID = Dictionary(uniqueKeysWithValues: meshes.map { ($0.id, $0) })
        let existingEdges = currentEdgeFiles
        let kernel = self.kernel
        let startedAt = Date()
        edgeTask = Task { [weak self] in
            guard let self else { return }
            var edgeFiles = existingEdges
            var edgeFileByGeometryKey: [String: String] = [:]
            var prepared = 0
            for (index, part) in parts.enumerated() {
                if Task.isCancelled || self.token != token { return }
                guard let mesh = meshesByID[part.id] else { continue }
                let geometryKey = part.geometryKey ?? part.id

                if let sharedFile = edgeFileByGeometryKey[geometryKey] {
                    edgeFiles[part.id] = sharedFile
                    prepared += 1
                    continue
                }

                if let fileName = edgeFiles[part.id] {
                    edgeFileByGeometryKey[geometryKey] = fileName
                    let url = kernel.meshDirectory.appendingPathComponent(fileName)
                    if FileManager.default.fileExists(atPath: url.path) {
                        prepared += 1
                        continue
                    }
                }

                do {
                    let json = try await Task.detached(priority: .utility) {
                        try kernel.edgesJSON(nodeID: part.id)
                    }.value
                    if Task.isCancelled || self.token != token { return }

                    let fileName = "\(mesh.fileName).edges.json"
                    let url = kernel.meshDirectory.appendingPathComponent(fileName)
                    try await Task.detached(priority: .utility) {
                        try Data(json.utf8).write(to: url, options: .atomic)
                    }.value
                    guard self.token == token else { return }
                    edgeFiles[part.id] = fileName
                    edgeFileByGeometryKey[geometryKey] = fileName
                    prepared += 1
                } catch {
                    #if DEBUG
                    NSLog("[AssemView] edge data skipped for %@: %@", part.id, error.localizedDescription)
                    #endif
                }

                if index % 8 == 7 {
                    await Task.yield()
                }
            }

            if !Task.isCancelled, self.token == token {
                let edgeFilesSnapshot = edgeFiles
                do {
                    try await Task.detached(priority: .utility) {
                        try kernel.saveCache(
                            hash: hash,
                            treeJSON: treeJSON,
                            meshes: meshes,
                            edgeFiles: edgeFilesSnapshot
                        )
                    }.value
                } catch {
                    #if DEBUG
                    NSLog("[AssemView] edge cache write failed: %@", error.localizedDescription)
                    #endif
                }
                #if DEBUG
                NSLog(
                    "[AssemView] edge data ready for %d parts in %.2fs",
                    prepared,
                    Date().timeIntervalSince(startedAt)
                )
                #endif
                self.currentEdgeFiles = edgeFiles
                if self.measurementEdgesRequested {
                    self.deliverMeasurementEdges(token: token)
                }
            }
        }
    }

    func requestMeasurementEdges() {
        guard !currentParts.isEmpty else { return }
        measurementEdgesRequested = true
        deliverMeasurementEdges(token: token)
    }

    private func deliverMeasurementEdges(token: UUID) {
        edgeDeliveryTask?.cancel()
        let parts = currentParts
        let edgeFiles = currentEdgeFiles
        let kernel = self.kernel
        edgeDeliveryTask = Task { [weak self] in
            guard let self else { return }
            for part in parts {
                if Task.isCancelled || self.token != token { return }
                if self.deliveredEdgeIDs.contains(part.id) { continue }
                guard let fileName = edgeFiles[part.id] else { continue }
                let url = kernel.meshDirectory.appendingPathComponent(fileName)
                guard let json = try? String(contentsOf: url, encoding: .utf8) else { continue }
                guard self.token == token else { return }
                self.deliveredEdgeIDs.insert(part.id)
                self.onPartEdges?(part.id, json)
                try? await Task.sleep(for: .milliseconds(20))
            }
        }
    }

    func cancel() {
        loadTask?.cancel()
        edgeTask?.cancel()
        edgeDeliveryTask?.cancel()
        kernel.cancel()
    }

    private func resetCurrentDocument() {
        currentHash = nil
        currentTreeJSON = nil
        currentParts.removeAll()
        currentMeshes.removeAll()
        currentEdgeFiles.removeAll()
        deliveredEdgeIDs.removeAll()
        measurementEdgesRequested = false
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
