/// How hard a recipe is to cook.
public enum Difficulty: String, Sendable {
    /// Suitable for beginners.
    case easy = "Easy"
    /// Needs some cooking experience.
    case medium = "Medium"
    /// Needs advanced technique or a lot of attention.
    case hard = "Hard"
}
