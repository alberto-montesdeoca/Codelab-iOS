/// The culinary tradition a recipe belongs to, such as Italian or Thai.
public struct Cuisine: Hashable, Sendable {
    /// The display name of the cuisine.
    public let name: String

    /// Creates a cuisine with the given display name.
    public init(name: String) {
        self.name = name
    }
}
