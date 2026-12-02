import Foundation
import OSLog
import RecipesDomain
import SwiftData

/// Reads and writes recipes in SwiftData and tells subscribers about every change.
@ModelActor
actor RecipesStore {
    private static let logger = Logger(subsystem: "Recipes", category: "RecipesStore")
    private var continuations: [UUID: AsyncStream<[Recipe]>.Continuation] = [:]

    /// How many streams from `recipes()` are still alive.
    var subscriberCount: Int { continuations.count }

    /// A stream of the title-sorted recipes: the current list first, then again after every write.
    func recipes() -> AsyncStream<[Recipe]> {
        let (stream, continuation) = AsyncStream.makeStream(of: [Recipe].self)
        let subscriber = UUID()
        continuations[subscriber] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { await self?.removeSubscriber(subscriber) }
        }
        do {
            continuation.yield(try sortedRecipes())
        } catch {
            // The stream's element type cannot carry an error, and the public repository
            // contract is a non-throwing stream, so log the failure and finish the stream.
            Self.logger.error("Could not read recipes: \(String(describing: error))")
            continuation.finish()
            continuations[subscriber] = nil
        }
        return stream
    }

    /// The recipe with the given identifier, or `nil` when the store has none.
    func recipe(id: RecipeID) throws -> Recipe? {
        try storage {
            let rawID = id.rawValue
            var descriptor = FetchDescriptor<RecipeEntity>(predicate: #Predicate { $0.id == rawID })
            descriptor.fetchLimit = 1
            return try modelContext.fetch(descriptor).first.map(RecipeEntityMapper.recipe(from:))
        }
    }

    /// Saves a batch of server recipes: updates by `id`, keeps favourites, and never touches
    /// user-created recipes or recipes missing from the batch.
    func save(_ recipes: [Recipe]) throws {
        try storage {
            var existing = Dictionary(
                try modelContext.fetch(FetchDescriptor<RecipeEntity>()).map { ($0.id, $0) },
                uniquingKeysWith: { first, _ in first }
            )
            var cuisines = try cuisinesByName()
            for recipe in recipes {
                let cuisine = cuisine(named: recipe.cuisine.name, in: &cuisines)
                if let entity = existing[recipe.id.rawValue] {
                    if !entity.isUserCreated { RecipeEntityMapper.update(entity, from: recipe, cuisine: cuisine) }
                } else {
                    let entity = RecipeEntityMapper.entity(from: recipe, cuisine: cuisine)
                    modelContext.insert(entity)
                    existing[recipe.id.rawValue] = entity
                }
            }
            try commit()
        }
    }

    /// Marks the recipe as a favourite or not. Does nothing when the store has no such recipe.
    func setFavorite(_ isFavorite: Bool, for id: RecipeID) throws {
        try storage {
            let rawID = id.rawValue
            let descriptor = FetchDescriptor<RecipeEntity>(predicate: #Predicate { $0.id == rawID })
            guard let entity = try modelContext.fetch(descriptor).first else { return }
            entity.isFavorite = isFavorite
            try commit()
        }
    }

    /// Stores a user-created recipe under the next negative identifier and returns it.
    @discardableResult
    func addUserRecipe(_ draft: RecipeDraft) throws -> Recipe {
        try storage {
            let ids = try modelContext.fetch(FetchDescriptor<RecipeEntity>()).map(\.id)
            var cuisines = try cuisinesByName()
            let entity = RecipeEntity(
                id: min(ids.min() ?? 0, 0) - 1,
                title: draft.title,
                cuisine: cuisine(named: RecipeEntityMapper.otherCuisineName, in: &cuisines),
                totalMinutes: draft.minutes ?? 0,
                difficulty: draft.difficulty.rawValue,
                ingredients: draft.ingredients,
                steps: [],
                imageURL: nil,
                servings: nil,
                rating: nil,
                isFavorite: false,
                isUserCreated: true
            )
            modelContext.insert(entity)
            try commit()
            return RecipeEntityMapper.recipe(from: entity)
        }
    }

    private func removeSubscriber(_ subscriber: UUID) {
        continuations[subscriber] = nil
    }

    private func sortedRecipes() throws -> [Recipe] {
        try storage {
            let descriptor = FetchDescriptor<RecipeEntity>(sortBy: [SortDescriptor(\.title), SortDescriptor(\.id)])
            return try modelContext.fetch(descriptor).map(RecipeEntityMapper.recipe(from:))
        }
    }

    private func cuisinesByName() throws -> [String: CuisineEntity] {
        Dictionary(
            try modelContext.fetch(FetchDescriptor<CuisineEntity>()).map { ($0.name, $0) },
            uniquingKeysWith: { first, _ in first }
        )
    }

    private func cuisine(named name: String, in cuisines: inout [String: CuisineEntity]) -> CuisineEntity {
        if let cuisine = cuisines[name] { return cuisine }
        let cuisine = CuisineEntity(name: name)
        modelContext.insert(cuisine)
        cuisines[name] = cuisine
        return cuisine
    }

    /// Saves the context, then re-reads the sorted list and yields it to every subscriber.
    private func commit() throws {
        try modelContext.save()
        guard !continuations.isEmpty else { return }
        let recipes = try sortedRecipes()
        for continuation in continuations.values { continuation.yield(recipes) }
    }

    /// Runs `body`, translating any SwiftData failure into `RecipesError.storage`.
    private func storage<T>(_ body: () throws -> T) throws -> T {
        do {
            return try body()
        } catch {
            throw RecipesError.storage
        }
    }
}
