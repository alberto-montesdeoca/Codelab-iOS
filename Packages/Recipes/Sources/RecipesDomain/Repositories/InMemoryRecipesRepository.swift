import Foundation

/// A repository that keeps its recipes in memory, for previews, tests, and UI-test seeding.
///
/// `refresh()` does nothing: the recipes it was created with are the whole data set.
public actor InMemoryRecipesRepository: RecipesRepository {
    private var storage: [RecipeID: Recipe]
    private var continuations: [UUID: AsyncStream<[Recipe]>.Continuation] = [:]

    /// Creates a repository holding `recipes`.
    public init(recipes: [Recipe] = RecipeSamples.all) {
        storage = Dictionary(recipes.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// A repository for UI tests: the sample recipes with none marked as a favourite, so a test
    /// starts from a known state and chooses its own favourites.
    public static func uiTestFake() -> InMemoryRecipesRepository {
        InMemoryRecipesRepository(recipes: RecipeSamples.all.map { $0.settingFavorite(false) })
    }

    public nonisolated func recipes() -> AsyncStream<[Recipe]> {
        let (stream, continuation) = AsyncStream.makeStream(of: [Recipe].self)
        let subscriber = UUID()
        continuation.onTermination = { _ in
            Task { await self.removeSubscriber(subscriber) }
        }
        Task { await self.addSubscriber(subscriber, continuation) }
        return stream
    }

    public func recipe(id: RecipeID) async throws -> Recipe? {
        storage[id]
    }

    public func refresh() async throws {}

    public func setFavorite(_ isFavorite: Bool, for id: RecipeID) async throws {
        guard let recipe = storage[id] else { return }
        storage[id] = recipe.settingFavorite(isFavorite)
        publish()
    }

    public func add(_ draft: RecipeDraft) async throws -> Recipe {
        guard draft.validation == .valid else { throw RecipesError.invalidDraft }
        let draft = draft.normalized
        let nextID = min(storage.keys.map(\.rawValue).min() ?? 0, 0) - 1
        let recipe = Recipe(
            id: RecipeID(rawValue: nextID),
            title: draft.title,
            cuisine: Cuisine(name: "Other"),
            totalMinutes: draft.minutes ?? 0,
            difficulty: draft.difficulty,
            ingredients: draft.ingredients,
            steps: [],
            imageURL: nil,
            servings: nil,
            rating: nil,
            isFavorite: false,
            isUserCreated: true
        )
        storage[recipe.id] = recipe
        publish()
        return recipe
    }

    private func addSubscriber(_ subscriber: UUID, _ continuation: AsyncStream<[Recipe]>.Continuation) {
        continuations[subscriber] = continuation
        continuation.yield(sortedRecipes())
    }

    private func removeSubscriber(_ subscriber: UUID) {
        continuations[subscriber] = nil
    }

    private func publish() {
        let recipes = sortedRecipes()
        for continuation in continuations.values { continuation.yield(recipes) }
    }

    private func sortedRecipes() -> [Recipe] {
        storage.values.sorted { ($0.title, $0.id.rawValue) < ($1.title, $1.id.rawValue) }
    }
}

private extension Recipe {
    /// A copy of the recipe with only `isFavorite` changed.
    func settingFavorite(_ isFavorite: Bool) -> Recipe {
        Recipe(
            id: id,
            title: title,
            cuisine: cuisine,
            totalMinutes: totalMinutes,
            difficulty: difficulty,
            ingredients: ingredients,
            steps: steps,
            imageURL: imageURL,
            servings: servings,
            rating: rating,
            isFavorite: isFavorite,
            isUserCreated: isUserCreated,
            notes: notes
        )
    }
}
