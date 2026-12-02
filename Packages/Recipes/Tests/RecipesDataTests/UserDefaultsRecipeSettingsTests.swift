import Foundation
import Testing

@testable import RecipesData

@Suite
struct UserDefaultsRecipeSettingsTests {
    /// Runs `body` on a uniquely named suite and removes its persistent domain afterwards.
    private func withSuite(_ body: (String) throws -> Void) rethrows {
        let name = "UserDefaultsRecipeSettingsTests.\(UUID().uuidString)"
        defer { UserDefaults(suiteName: name)?.removePersistentDomain(forName: name) }
        try body(name)
    }

    @Test func defaultsToFalse() {
        withSuite { suite in
            #expect(UserDefaultsRecipeSettings(suiteName: suite).isFavoritesOnly == false)
        }
    }

    @Test func valueWrittenThroughOneInstanceReadsBackFromAnother() {
        withSuite { suite in
            let first = UserDefaultsRecipeSettings(suiteName: suite)
            first.isFavoritesOnly = true
            #expect(UserDefaultsRecipeSettings(suiteName: suite).isFavoritesOnly == true)

            first.isFavoritesOnly = false
            #expect(UserDefaultsRecipeSettings(suiteName: suite).isFavoritesOnly == false)
        }
    }
}
