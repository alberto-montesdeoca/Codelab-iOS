import APIClient
import Foundation
import RecipesDomain

extension DefaultRecipesRepository {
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
}
