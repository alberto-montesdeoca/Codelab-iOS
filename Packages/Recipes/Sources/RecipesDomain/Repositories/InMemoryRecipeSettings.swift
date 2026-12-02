import Foundation

/// Recipe settings that live in memory only, for previews, tests, and UI-test launches.
///
/// The settings are a reference type so that a copy handed out as ``RecipeSettings`` and the
/// original see the same value, like the `UserDefaults`-backed settings do.
public final class InMemoryRecipeSettings: RecipeSettings, @unchecked Sendable {
    // `@unchecked Sendable` is justified: the only stored mutable state, `favoritesOnly`, is
    // read and written exclusively while holding `lock`.
    private let lock = NSLock()
    private var favoritesOnly: Bool

    /// Creates settings that start with `isFavoritesOnly`.
    public init(isFavoritesOnly: Bool = false) {
        favoritesOnly = isFavoritesOnly
    }

    public var isFavoritesOnly: Bool {
        get {
            lock.lock()
            defer { lock.unlock() }
            return favoritesOnly
        }
        set {
            lock.lock()
            defer { lock.unlock() }
            favoritesOnly = newValue
        }
    }
}
