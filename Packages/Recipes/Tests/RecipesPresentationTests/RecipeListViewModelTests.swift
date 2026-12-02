import Foundation
import RecipesDomain
import Testing

@testable import RecipesPresentation

/// A repository fake that wraps the in-memory one and records what the view model asks of it.
private actor FakeRecipesRepository: RecipesRepository {
    private let inner: InMemoryRecipesRepository
    private let counter = SubscriptionCounter()
    private var refreshError: RecipesError?
    private var favoriteError: (any Error)?
    private(set) var refreshCount = 0
    private(set) var favoriteCalls: [FavoriteCall] = []

    struct FavoriteCall: Equatable {
        let isFavorite: Bool
        let id: RecipeID
    }

    init(recipes: [Recipe], refreshError: RecipesError? = nil, favoriteError: (any Error)? = nil) {
        inner = InMemoryRecipesRepository(recipes: recipes)
        self.refreshError = refreshError
        self.favoriteError = favoriteError
    }

    nonisolated var subscriptionCount: Int { counter.value }

    func setRefreshError(_ error: RecipesError?) { refreshError = error }

    nonisolated func recipes() -> AsyncStream<[Recipe]> {
        counter.increment()
        return inner.recipes()
    }

    func recipe(id: RecipeID) async throws -> Recipe? { try await inner.recipe(id: id) }

    func refresh() async throws {
        refreshCount += 1
        if let refreshError { throw refreshError }
    }

    func setFavorite(_ isFavorite: Bool, for id: RecipeID) async throws {
        favoriteCalls.append(FavoriteCall(isFavorite: isFavorite, id: id))
        if let favoriteError { throw favoriteError }
        try await inner.setFavorite(isFavorite, for: id)
    }

    func add(_ draft: RecipeDraft) async throws -> Recipe { try await inner.add(draft) }
}

/// Counts subscriptions from a nonisolated context.
private final class SubscriptionCounter: @unchecked Sendable {
    // `@unchecked Sendable` is justified: `count` is only touched while holding `lock`.
    private let lock = NSLock()
    private var count = 0

    var value: Int {
        lock.lock()
        defer { lock.unlock() }
        return count
    }

    func increment() {
        lock.lock()
        defer { lock.unlock() }
        count += 1
    }
}

private func recipe(
    _ id: Int,
    _ title: String,
    minutes: Int = 30,
    favorite: Bool = false
) -> Recipe {
    Recipe(
        id: RecipeID(rawValue: id),
        title: title,
        cuisine: Cuisine(name: "Other"),
        totalMinutes: minutes,
        difficulty: .easy,
        ingredients: ["Salt"],
        steps: [],
        imageURL: nil,
        servings: nil,
        rating: nil,
        isFavorite: favorite
    )
}

private let pasta = recipe(1, "Pasta", minutes: 20)
private let soup = recipe(2, "Soup", minutes: 40, favorite: true)
private let tart = recipe(3, "Tart", minutes: 60)

/// Polls on the main actor until `condition` holds or two seconds pass.
@MainActor
private func waitUntil(_ condition: @MainActor () -> Bool) async {
    for _ in 0..<200 {
        if condition() { return }
        try? await Task.sleep(for: .milliseconds(10))
    }
    if !condition() { Issue.record("waitUntil timed out after two seconds") }
}

private struct UnrelatedError: Error {}

@MainActor
@Suite("RecipeListViewModel")
struct RecipeListViewModelTests {
    private func makeViewModel(
        recipes: [Recipe] = [pasta, soup, tart],
        refreshError: RecipesError? = nil,
        favoriteError: (any Error)? = nil,
        favoritesOnly: Bool = false
    ) -> (RecipeListViewModel, FakeRecipesRepository, InMemoryRecipeSettings) {
        let repository = FakeRecipesRepository(
            recipes: recipes, refreshError: refreshError, favoriteError: favoriteError)
        let settings = InMemoryRecipeSettings(isFavoritesOnly: favoritesOnly)
        return (RecipeListViewModel(repository: repository, settings: settings), repository, settings)
    }

    @Test("starts in the loading state")
    func startsLoading() {
        let (viewModel, _, _) = makeViewModel()
        #expect(viewModel.state == .loading)
    }

    @Test("shows the sorted recipes and the stats of all recipes after loading")
    func contentAfterLoading() async {
        let (viewModel, _, _) = makeViewModel()
        let task = Task { await viewModel.start() }
        defer { task.cancel() }
        await waitUntil { viewModel.state != .loading }

        let expected = RecipeListContent(
            recipes: [pasta, soup, tart],
            stats: CookbookStats(recipes: [pasta, soup, tart]),
            favoritesOnly: false,
            refreshError: nil
        )
        #expect(viewModel.state == .content(expected))
    }

    @Test("one start subscribes once and refreshes once")
    func oneSubscription() async {
        let (viewModel, repository, _) = makeViewModel()
        let task = Task { await viewModel.start() }
        defer { task.cancel() }
        await waitUntil { viewModel.state != .loading }
        await viewModel.refresh()

        #expect(repository.subscriptionCount == 1)
        #expect(await repository.refreshCount == 2)
    }

    @Test("calling start twice subscribes once and refreshes once")
    func startIsIdempotent() async {
        let (viewModel, repository, _) = makeViewModel()
        let first = Task { await viewModel.start() }
        await waitUntil { viewModel.state != .loading }
        first.cancel()
        await first.value
        let second = Task { await viewModel.start() }
        await second.value

        #expect(repository.subscriptionCount == 1)
        #expect(await repository.refreshCount == 1)
    }

    @Test("a failing favourite toggle keeps the content and shows the storage banner",
          arguments: [
            (RecipesError.storage as any Error, RecipesError.storage),
            (RecipesError.offline as any Error, RecipesError.offline),
            (UnrelatedError() as any Error, RecipesError.storage),
          ])
    func toggleFavoriteFails(thrown: any Error, expected: RecipesError) async {
        let (viewModel, _, _) = makeViewModel(favoriteError: thrown)
        let task = Task { await viewModel.start() }
        defer { task.cancel() }
        await waitUntil { viewModel.state != .loading }

        await viewModel.toggleFavorite(pasta)

        guard case .content(let content) = viewModel.state else {
            Issue.record("expected content, got \(viewModel.state)")
            return
        }
        #expect(content.refreshError == expected)
        #expect(content.recipes == [pasta, soup, tart])
    }

    @Test("fails with offline when the first load fails and nothing is stored")
    func firstLoadFailsOffline() async {
        let (viewModel, _, _) = makeViewModel(recipes: [], refreshError: .offline)
        let task = Task { await viewModel.start() }
        defer { task.cancel() }
        await waitUntil { viewModel.state != .loading }

        #expect(viewModel.state == .failed(.offline))
    }

    @Test("retrying after a failed first load fills the list")
    func retryRecovers() async {
        let (viewModel, repository, _) = makeViewModel(recipes: [], refreshError: .offline)
        let task = Task { await viewModel.start() }
        defer { task.cancel() }
        await waitUntil { viewModel.state == .failed(.offline) }

        await repository.setRefreshError(nil)
        await viewModel.refresh()
        await waitUntil { viewModel.state != .failed(.offline) }

        guard case .content(let content) = viewModel.state else {
            Issue.record("expected content, got \(viewModel.state)")
            return
        }
        #expect(content.recipes.isEmpty)
        #expect(content.refreshError == nil)
    }

    @Test("keeps the recipes and shows a banner when a refresh fails over stored recipes")
    func refreshFailsOverStoredRecipes() async {
        let (viewModel, _, _) = makeViewModel(refreshError: .server)
        let task = Task { await viewModel.start() }
        defer { task.cancel() }
        await waitUntil {
            guard case .content(let content) = viewModel.state else { return false }
            return content.refreshError != nil
        }

        guard case .content(let content) = viewModel.state else {
            Issue.record("expected content, got \(viewModel.state)")
            return
        }
        #expect(content.recipes == [pasta, soup, tart])
        #expect(content.refreshError == .server)
    }

    @Test("dismissing the banner clears the refresh error")
    func dismissBanner() async {
        let (viewModel, _, _) = makeViewModel(refreshError: .server)
        let task = Task { await viewModel.start() }
        defer { task.cancel() }
        await waitUntil {
            guard case .content(let content) = viewModel.state else { return false }
            return content.refreshError != nil
        }

        viewModel.dismissRefreshError()

        guard case .content(let content) = viewModel.state else {
            Issue.record("expected content, got \(viewModel.state)")
            return
        }
        #expect(content.refreshError == nil)
    }

    @Test("an empty store after a successful refresh is empty content")
    func emptyAfterSuccess() async {
        let (viewModel, _, _) = makeViewModel(recipes: [])
        let task = Task { await viewModel.start() }
        defer { task.cancel() }
        await waitUntil { viewModel.state != .loading }

        #expect(
            viewModel.state
                == .content(
                    RecipeListContent(
                        recipes: [],
                        stats: CookbookStats(recipes: []),
                        favoritesOnly: false,
                        refreshError: nil
                    )))
    }

    @Test("the filter keeps only favourites but the stats keep counting all recipes")
    func filterChangesList() async {
        let (viewModel, _, _) = makeViewModel()
        let task = Task { await viewModel.start() }
        defer { task.cancel() }
        await waitUntil { viewModel.state != .loading }

        viewModel.setFavoritesOnly(true)

        let expected = RecipeListContent(
            recipes: [soup],
            stats: CookbookStats(recipes: [pasta, soup, tart]),
            favoritesOnly: true,
            refreshError: nil
        )
        #expect(viewModel.state == .content(expected))
    }

    @Test("the filter with no favourites gives an empty list")
    func filterWithNoFavourites() async {
        let (viewModel, _, _) = makeViewModel(recipes: [pasta, tart])
        let task = Task { await viewModel.start() }
        defer { task.cancel() }
        await waitUntil { viewModel.state != .loading }

        viewModel.setFavoritesOnly(true)

        guard case .content(let content) = viewModel.state else {
            Issue.record("expected content, got \(viewModel.state)")
            return
        }
        #expect(content.recipes.isEmpty)
        #expect(content.favoritesOnly)
    }

    @Test("the filter value persists through the settings")
    func filterPersists() {
        let (viewModel, _, settings) = makeViewModel()

        viewModel.setFavoritesOnly(true)
        #expect(settings.isFavoritesOnly)

        viewModel.setFavoritesOnly(false)
        #expect(!settings.isFavoritesOnly)
    }

    @Test("the stored filter value applies from the first state")
    func storedFilterApplies() async {
        let (viewModel, _, _) = makeViewModel(favoritesOnly: true)
        let task = Task { await viewModel.start() }
        defer { task.cancel() }
        await waitUntil { viewModel.state != .loading }

        guard case .content(let content) = viewModel.state else {
            Issue.record("expected content, got \(viewModel.state)")
            return
        }
        #expect(content.favoritesOnly)
        #expect(content.recipes == [soup])
    }

    @Test("toggling a favourite reaches the repository and updates the list")
    func toggleFavorite() async {
        let (viewModel, repository, _) = makeViewModel()
        let task = Task { await viewModel.start() }
        defer { task.cancel() }
        await waitUntil { viewModel.state != .loading }

        await viewModel.toggleFavorite(pasta)
        await waitUntil {
            guard case .content(let content) = viewModel.state else { return false }
            return content.stats.favoriteCount == 2
        }

        #expect(await repository.favoriteCalls == [.init(isFavorite: true, id: pasta.id)])
        guard case .content(let content) = viewModel.state else {
            Issue.record("expected content, got \(viewModel.state)")
            return
        }
        #expect(content.stats.favoriteCount == 2)
    }

    @Test("toggling an existing favourite removes it")
    func toggleOffFavorite() async {
        let (viewModel, repository, _) = makeViewModel()
        let task = Task { await viewModel.start() }
        defer { task.cancel() }
        await waitUntil { viewModel.state != .loading }

        await viewModel.toggleFavorite(soup)

        #expect(await repository.favoriteCalls == [.init(isFavorite: false, id: soup.id)])
    }

    @Test("the selection clears when the filter hides the selected recipe")
    func selectionClearsWhenHidden() async {
        let (viewModel, _, _) = makeViewModel()
        let task = Task { await viewModel.start() }
        defer { task.cancel() }
        await waitUntil { viewModel.state != .loading }
        viewModel.selection = pasta.id

        viewModel.setFavoritesOnly(true)

        #expect(viewModel.selection == nil)
    }

    @Test("the selection stays when the filter still shows the selected recipe")
    func selectionStaysWhenVisible() async {
        let (viewModel, _, _) = makeViewModel()
        let task = Task { await viewModel.start() }
        defer { task.cancel() }
        await waitUntil { viewModel.state != .loading }
        viewModel.selection = soup.id

        viewModel.setFavoritesOnly(true)

        #expect(viewModel.selection == soup.id)
    }
}
