/// Identifies a recipe.
///
/// Wraps the identifier so that recipe IDs cannot be mixed up with other integers. Treat it as
/// opaque and keep `rawValue` out of presentation code.
public struct RecipeID: Hashable, Sendable {
    /// The underlying identifier value.
    public let rawValue: Int

    /// Creates an identifier from its underlying value.
    public init(rawValue: Int) {
        self.rawValue = rawValue
    }
}
