import APIClient
import Foundation
import RecipesDomain
import Testing

@testable import RecipesData

@Suite
struct DefaultRecipesRepositoryTests {
    @Test
    func refreshFetchesEveryPageAndSavesThemOnce() async throws {
        let server = StubServer(total: 50)
        let repository = try makeRepository(server: server)

        try await repository.refresh()

        let recipes = await firstValue(of: repository)
        #expect(recipes.count == 50)
        #expect(await server.skips == [0, 20, 40])
    }

    @Test
    func failureOnPageTwoKeepsTheStoreAsItWasAndThrowsTheExactError() async throws {
        let server = StubServer(total: 50, failingSkip: 20, failure: APIError.badStatus(500))
        let store = try makeStore()
        try await store.save([makeRecipe(id: 900, title: "Existing")])
        let repository = try makeRepository(server: server, store: store)

        let error = await #expect(throws: RecipesError.self) {
            try await repository.refresh()
        }

        #expect(error == .server)
        #expect(await firstValue(of: repository).map(\.title) == ["Existing"])
    }

    @Test
    func offlineFailureThrowsOffline() async throws {
        let server = StubServer(total: 50, failingSkip: 0, failure: APIError.offline)
        let repository = try makeRepository(server: server)

        let error = await #expect(throws: RecipesError.self) {
            try await repository.refresh()
        }

        #expect(error == .offline)
    }

    @Test
    func cancellationIsRethrownNotTranslated() async throws {
        let server = StubServer(total: 50, failingSkip: 0, failure: CancellationError())
        let repository = try makeRepository(server: server)

        await #expect(throws: CancellationError.self) {
            try await repository.refresh()
        }
    }

    @Test
    func aCancelledURLSessionTaskSurfacesAsCancellationError() async throws {
        let server = StubServer(total: 50, failingSkip: 0, failure: URLError(.cancelled))
        let repository = try makeRepository(server: server)

        await #expect(throws: CancellationError.self) {
            try await repository.refresh()
        }
    }

    @Test
    func recipesStreamsTheStoredRecipes() async throws {
        let store = try makeStore()
        try await store.save([makeRecipe(id: 2, title: "Pizza"), makeRecipe(id: 1, title: "Aioli")])
        let repository = try makeRepository(server: StubServer(total: 0), store: store)

        #expect(await firstValue(of: repository).map(\.title) == ["Aioli", "Pizza"])
    }

    @Test
    func recipeByIDReturnsTheStoredRecipeOrNil() async throws {
        let store = try makeStore()
        let stored = makeRecipe(id: 7, title: "Soup")
        try await store.save([stored])
        let repository = try makeRepository(server: StubServer(total: 0), store: store)

        #expect(try await repository.recipe(id: RecipeID(rawValue: 7)) == stored)
        #expect(try await repository.recipe(id: RecipeID(rawValue: 8)) == nil)
    }

    @Test
    func setFavoriteMarksTheStoredRecipe() async throws {
        let store = try makeStore()
        try await store.save([makeRecipe(id: 1, title: "Soup")])
        let repository = try makeRepository(server: StubServer(total: 0), store: store)

        try await repository.setFavorite(true, for: RecipeID(rawValue: 1))

        #expect(try await repository.recipe(id: RecipeID(rawValue: 1))?.isFavorite == true)
    }

    @Test
    func addStoresAUserCreatedRecipeAndReturnsIt() async throws {
        let repository = try makeRepository(server: StubServer(total: 0))
        let draft = RecipeDraft(title: "Toast", minutes: 5, difficulty: .easy, ingredients: ["Bread"])

        let added = try await repository.add(draft)

        #expect(added.title == "Toast")
        #expect(added.isUserCreated)
        #expect(try await repository.recipe(id: added.id) == added)
        #expect(await firstValue(of: repository).map(\.id) == [added.id])
    }

    @Test
    func addStoresTheTrimmedTitleAndNonBlankIngredients() async throws {
        let repository = try makeRepository(server: StubServer(total: 0))
        let draft = RecipeDraft(
            title: "  Toast  ",
            minutes: 5,
            difficulty: .easy,
            ingredients: ["", "Flour"]
        )

        let added = try await repository.add(draft)

        #expect(added.title == "Toast")
        #expect(added.ingredients == ["Flour"])
        #expect(try await repository.recipe(id: added.id) == added)
    }

    @Test
    func rejectsInvalidDraft() async throws {
        let repository = try makeRepository(server: StubServer(total: 0))
        let draft = RecipeDraft(title: "  ", minutes: 5, difficulty: .easy, ingredients: ["Bread"])

        let error = await #expect(throws: RecipesError.self) {
            try await repository.add(draft)
        }

        #expect(error == .invalidDraft)
        #expect(await firstValue(of: repository).isEmpty)
    }

    @Test
    func aLyingTotalWithEmptyPagesStopsAndThrowsInvalidData() async throws {
        let server = StubServer(total: 50, available: 0)
        let repository = try makeRepository(server: server)

        let error = await #expect(throws: RecipesError.self) {
            try await repository.refresh()
        }

        #expect(error == .invalidData)
        #expect(await server.skips == [0])
    }

    @Test
    func aLyingTotalWithTrickledPagesNeverExceedsTheRequestCap() async throws {
        let server = StubServer(total: 50, pageSizeOverride: 1)
        let repository = try makeRepository(server: server)

        let error = await #expect(throws: RecipesError.self) {
            try await repository.refresh()
        }

        #expect(error == .invalidData)
        #expect(await server.skips.count == 4)
    }

    @Test
    func aBlankNameRowIsDroppedAndTheRestOfThePageSaves() async throws {
        let server = StubServer(total: 3, blankNameIDs: [2])
        let repository = try makeRepository(server: server)

        try await repository.refresh()

        let recipes = await firstValue(of: repository)
        #expect(recipes.map(\.id.rawValue).sorted() == [1, 3])
    }

    @Test
    func liveFactoryBuildsARepositoryOverAnInMemoryStore() async throws {
        let repository = try DefaultRecipesRepository.live(inMemory: true)

        #expect(await firstValue(of: repository).isEmpty)
    }

    @Test
    func liveFactoryRejectsAnInsecureBaseURL() throws {
        let error = #expect(throws: RecipesError.self) {
            try DefaultRecipesRepository.live(baseURL: URL(string: "http://example.com"), inMemory: true)
        }

        #expect(error == .server)
    }
}

// MARK: - Helpers

private func makeStore() throws -> RecipesStore {
    RecipesStore(modelContainer: try makeRecipesContainer(inMemory: true))
}

private func makeRepository(server: StubServer, store: RecipesStore) throws -> DefaultRecipesRepository {
    DefaultRecipesRepository(store: store, dataSource: try server.dataSource())
}

private func makeRepository(server: StubServer) throws -> DefaultRecipesRepository {
    try makeRepository(server: server, store: try makeStore())
}

private func firstValue(of repository: DefaultRecipesRepository) async -> [Recipe] {
    var iterator = repository.recipes().makeAsyncIterator()
    return await iterator.next() ?? []
}

private func makeRecipe(id: Int, title: String) -> Recipe {
    Recipe(
        id: RecipeID(rawValue: id),
        title: title,
        cuisine: Cuisine(name: "Italian"),
        totalMinutes: 10,
        difficulty: .easy,
        ingredients: [],
        steps: [],
        imageURL: nil,
        servings: nil,
        rating: nil
    )
}

/// Serves `GET /recipes?limit&skip` pages from a fixed number of generated recipes.
private actor StubServer {
    private let total: Int
    private let available: Int
    private let failingSkip: Int?
    private let failure: (any Error)?
    private let pageSizeOverride: Int?
    private let blankNameIDs: Set<Int>
    private static let baseURL = URL(string: "https://example.com") ?? URL(fileURLWithPath: "/")
    private(set) var skips: [Int] = []

    init(
        total: Int,
        available: Int? = nil,
        failingSkip: Int? = nil,
        failure: (any Error)? = nil,
        pageSizeOverride: Int? = nil,
        blankNameIDs: Set<Int> = []
    ) {
        self.total = total
        self.available = available ?? total
        self.failingSkip = failingSkip
        self.failure = failure
        self.pageSizeOverride = pageSizeOverride
        self.blankNameIDs = blankNameIDs
    }

    nonisolated func dataSource() throws -> RecipesRemoteDataSource {
        let client = try APIClient(
            baseURL: Self.baseURL,
            transport: { request in try await self.respond(to: request) }
        )
        return RecipesRemoteDataSource(client: client)
    }

    private func respond(to request: URLRequest) throws -> (Data, URLResponse) {
        let components = request.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) }
        let items = components?.queryItems ?? []
        let limit = Int(items.first { $0.name == "limit" }?.value ?? "") ?? 0
        let skip = Int(items.first { $0.name == "skip" }?.value ?? "") ?? 0
        skips.append(skip)
        if let failure, failingSkip == skip { throw failure }

        let count = max(0, min(pageSizeOverride ?? limit, available - skip))
        let rows = (0..<count).map { row(id: skip + $0 + 1) }
        let body = #"{"recipes":[\#(rows.joined(separator: ","))],"total":\#(total),"skip":\#(skip),"limit":\#(limit)}"#
        let response = HTTPURLResponse(
            url: request.url ?? URL(fileURLWithPath: "/"), statusCode: 200, httpVersion: nil, headerFields: nil
        )
        return (Data(body.utf8), response ?? URLResponse())
    }

    private func row(id: Int) -> String {
        let name = blankNameIDs.contains(id) ? " " : "Recipe \(id)"
        return #"""
        {"id":\#(id),"name":"\#(name)","image":"https://cdn.dummyjson.com/\#(id).webp","prepTimeMinutes":10,"cookTimeMinutes":5,"servings":2,"difficulty":"Easy","cuisine":"Italian","rating":4.0,"ingredients":["A"],"instructions":["B"]}
        """#
    }
}
