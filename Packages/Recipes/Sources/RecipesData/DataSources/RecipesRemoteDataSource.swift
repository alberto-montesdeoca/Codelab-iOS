import APIClient
import Foundation

/// Fetches pages of recipes from the DummyJSON API.
///
/// This is the one type that knows the `/recipes` path and the `limit` and `skip` query names.
struct RecipesRemoteDataSource: Sendable {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    /// Fetches one page of recipes.
    ///
    /// - Parameters:
    ///   - limit: The maximum number of recipes in the page.
    ///   - skip: The number of recipes to skip before the page starts.
    /// - Throws: ``APIError`` from the client, or `DecodingError` when the body is malformed.
    func fetchPage(limit: Int, skip: Int) async throws -> RecipesPageDTO {
        let data = try await client.get(
            path: "/recipes",
            queryItems: [
                URLQueryItem(name: "limit", value: String(limit)),
                URLQueryItem(name: "skip", value: String(skip)),
            ]
        )
        return try JSONDecoder().decode(RecipesPageDTO.self, from: data)
    }
}
