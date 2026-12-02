import Foundation

struct IndexedNft: Sendable {
    let index: Int
    let nft: Nft
}

protocol NftService: Sendable {
    func loadNft(id: String) async throws -> Nft
    func loadNfts(ids: [String]) async throws -> [Nft]
    func nftUpdates(ids: [String]) -> AsyncThrowingStream<IndexedNft, Error>
}

// MARK: - Implementation

actor NftServiceImpl: NftService {
    static let maxConcurrentRequests = 6

    private let networkClient: NetworkClient
    private let storage: NftStorage

    init(networkClient: NetworkClient, storage: NftStorage) {
        self.networkClient = networkClient
        self.storage = storage
    }

    func loadNft(id: String) async throws -> Nft {
        if let nft = await storage.getNft(with: id) {
            return nft
        }
        let nft: Nft = try await networkClient.send(request: NFTRequest(id: id))
        await storage.saveNft(nft)
        return nft
    }

    func loadNfts(ids: [String]) async throws -> [Nft] {
        var results = [Nft?](repeating: nil, count: ids.count)
        for try await update in nftUpdates(ids: ids) {
            results[update.index] = update.nft
        }
        return results.compactMap { $0 }
    }

    nonisolated func nftUpdates(ids: [String]) -> AsyncThrowingStream<IndexedNft, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    try await self.loadConcurrently(ids: ids) { continuation.yield($0) }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func loadConcurrently(
        ids: [String],
        onLoaded: @escaping @Sendable (IndexedNft) -> Void
    ) async throws {
        try await withThrowingTaskGroup(of: IndexedNft.self) { group in
            var nextIndex = 0

            func addTask(for index: Int) {
                let id = ids[index]
                group.addTask {
                    let nft = try await self.loadNft(id: id)
                    return IndexedNft(index: index, nft: nft)
                }
            }

            while nextIndex < min(Self.maxConcurrentRequests, ids.count) {
                addTask(for: nextIndex)
                nextIndex += 1
            }
            while let update = try await group.next() {
                onLoaded(update)
                if nextIndex < ids.count {
                    addTask(for: nextIndex)
                    nextIndex += 1
                }
            }
        }
    }
}

// MARK: - Mock

#if DEBUG
actor NftServiceMock: NftService {
    private let nfts: [String: Nft]
    private let error: Error?
    private let delay: Duration
    private(set) var requestedIds: [[String]] = []

    init(
        nfts: [Nft] = Nft.previews,
        error: Error? = nil,
        delay: Duration = .zero
    ) {
        self.nfts = Dictionary(uniqueKeysWithValues: nfts.map { ($0.id, $0) })
        self.error = error
        self.delay = delay
    }

    func loadNft(id: String) async throws -> Nft {
        try await simulateNetwork()
        guard let nft = nfts[id] else { throw NetworkClientError.httpStatusCode(HTTPStatusCode.notFound) }
        return nft
    }

    func loadNfts(ids: [String]) async throws -> [Nft] {
        requestedIds.append(ids)
        try await simulateNetwork()
        return ids.compactMap { nfts[$0] }
    }

    nonisolated func nftUpdates(ids: [String]) -> AsyncThrowingStream<IndexedNft, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    await self.record(ids)
                    for (index, id) in ids.enumerated() {
                        let nft = try await self.loadNft(id: id)
                        continuation.yield(IndexedNft(index: index, nft: nft))
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func record(_ ids: [String]) {
        requestedIds.append(ids)
    }

    private func simulateNetwork() async throws {
        if delay > .zero {
            try await Task.sleep(for: delay)
        }
        if let error {
            throw error
        }
    }
}
#endif
