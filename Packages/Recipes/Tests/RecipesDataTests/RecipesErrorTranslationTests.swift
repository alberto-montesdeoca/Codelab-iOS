import APIClient
import Foundation
import Testing
import RecipesDomain
@testable import RecipesData

@Suite struct RecipesErrorTranslationTests {
    @Test func noConnectionBecomesOffline() {
        #expect(RecipesError(translating: APIError.offline) == .offline)
    }

    @Test func aServerFailureBecomesServer() {
        #expect(RecipesError(translating: APIError.badStatus(500)) == .server)
    }

    @Test func malformedJSONBecomesInvalidData() async throws {
        let context = DecodingError.Context(codingPath: [], debugDescription: "malformed")
        #expect(RecipesError(translating: DecodingError.dataCorrupted(context)) == .invalidData)
    }

    @Test func aRecipesErrorPassesThroughUnchanged() {
        #expect(RecipesError(translating: RecipesError.storage) == .storage)
    }
}
