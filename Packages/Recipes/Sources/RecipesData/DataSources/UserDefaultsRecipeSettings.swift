import Foundation
import RecipesDomain

/// Stores the recipe settings in a `UserDefaults` suite.
///
/// The struct keeps the suite name, not the `UserDefaults` object, because `UserDefaults`
/// is not `Sendable` in this SDK. `UserDefaults` is thread-safe, and instances on the same
/// suite share their values, so opening it per access is cheap and race-free.
public struct UserDefaultsRecipeSettings: RecipeSettings {
    private static let favoritesOnlyKey = "recipes.isFavoritesOnly"

    private let suiteName: String?

    /// Creates settings backed by the suite named `suiteName`; `nil` uses the standard defaults.
    public init(suiteName: String? = nil) {
        self.suiteName = suiteName
    }

    private var defaults: UserDefaults {
        suiteName.flatMap { UserDefaults(suiteName: $0) } ?? .standard
    }

    public var isFavoritesOnly: Bool {
        get { defaults.bool(forKey: Self.favoritesOnlyKey) }
        nonmutating set { defaults.set(newValue, forKey: Self.favoritesOnlyKey) }
    }
}
