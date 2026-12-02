import APIClient
import Foundation
import OSLog
import RecipesDomain

/// The production repository: pages recipes from the remote data source into the SwiftData store.
///
/// Create one with ``live(baseURL:inMemory:)``.
public struct DefaultRecipesRepository: RecipesRepository {
    private static let pageSize = 20
    private static let logger = Logger(subsystem: "Recipes", category: "DefaultRecipesRepository")

    private let store: RecipesStore
    private let dataSource: RecipesRemoteDataSource

    init(store: RecipesStore, dataSource: RecipesRemoteDataSource) {
        self.store = store
        self.dataSource = dataSource
    }

    /// Builds the production repository over the DummyJSON API and a SwiftData store.
    ///
    /// - Parameters:
    ///   - baseURL: The API root, which must use `https`. Defaults to `https://dummyjson.com`.
    ///   - inMemory: `true` keeps the stored recipes in memory only, for previews and UI tests.
    /// - Throws: ``RecipesError`` when the base URL is not `https` or the store cannot be created.
    public static func live(baseURL: URL? = nil, inMemory: Bool = false) throws -> DefaultRecipesRepository {
        guard let url = baseURL ?? URL(string: "https://dummyjson.com") else {
            throw RecipesError.server
        }
        do {
            let client = try APIClient(baseURL: url)
            let container = try makeRecipesContainer(inMemory: inMemory)
            return DefaultRecipesRepository(
                store: RecipesStore(modelContainer: container),
                dataSource: RecipesRemoteDataSource(client: client)
            )
        } catch is APIError {
            throw RecipesError.server
        } catch {
            throw RecipesError.storage
        }
    }

    public func recipes() -> AsyncStream<[Recipe]> {
        let store = store
        return AsyncStream { continuation in
            let task = Task {
                for await recipes in await store.recipes() {
                    continuation.yield(recipes)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    public func recipe(id: RecipeID) async throws -> Recipe? {
        try await store.recipe(id: id)
    }

    /// Downloads every page, then saves them in one write, so a failure leaves the store as it was.
    ///
    /// Stops when the fetched count reaches the server's `total`. A page that comes back empty
    /// early, or more requests than `ceil(total / limit) + 1`, mean the server lied about
    /// `total` and fail with `.invalidData`.
    public func refresh() async throws {
        do {
            let dtos = try await fetchAllPages()
            let result = RecipeMapper.mapValid(dtos)
            if result.droppedCount > 0 {
                Self.logger.warning("Dropped \(result.droppedCount) invalid recipe rows")
            }
            try await store.save(result.recipes)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch {
            throw RecipesErrorMapper.map(error)
        }
    }

    public func setFavorite(_ isFavorite: Bool, for id: RecipeID) async throws {
        try await store.setFavorite(isFavorite, for: id)
    }

    public func add(_ draft: RecipeDraft) async throws -> Recipe {
        guard draft.validation == .valid else { throw RecipesError.invalidDraft }
        return try await store.addUserRecipe(draft.normalized)
    }

    private func fetchAllPages() async throws -> [RecipeDTO] {
        var dtos: [RecipeDTO] = []
        var requests = 0
        while true {
            let page = try await dataSource.fetchPage(limit: Self.pageSize, skip: dtos.count)
            requests += 1
            dtos += page.recipes
            if dtos.count >= page.total { return dtos }
            let maxRequests = (page.total + Self.pageSize - 1) / Self.pageSize + 1
            if page.recipes.isEmpty || requests >= maxRequests {
                throw RecipesError.invalidData
            }
        }
    }
}
