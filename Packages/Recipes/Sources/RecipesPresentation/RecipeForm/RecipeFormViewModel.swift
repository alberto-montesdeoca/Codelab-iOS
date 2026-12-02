import Observation
import RecipesDomain

/// A field of the new-recipe form, in the order the form shows them.
enum RecipeFormField: Hashable, CaseIterable {
    case title
    case minutes
    case ingredients
}

/// Drives the new-recipe form: tracks edited fields, validates, and saves through the repository.
@Observable
final class RecipeFormViewModel {
    /// The recipe's title as typed.
    var title = "" { didSet { markEdited(.title) } }
    /// The total time as typed; anything that is not a whole number counts as missing.
    var minutesText = "" { didSet { markEdited(.minutes) } }
    /// How hard the recipe is.
    var difficulty: Difficulty = .easy
    /// The ingredients as typed, one per line.
    var ingredientsText = "" { didSet { markEdited(.ingredients) } }

    /// The first field with an issue after a failed Save, in form order; `nil` otherwise.
    private(set) var firstInvalidField: RecipeFormField?
    /// The recipe that was saved, once Save succeeds.
    private(set) var savedRecipe: Recipe?
    /// The error the repository threw while saving, if any.
    private(set) var saveError: RecipesError?
    /// Whether a save is in flight.
    private(set) var isSaving = false

    private let repository: any RecipesRepository
    private var editedFields: Set<RecipeFormField> = []
    private var saveAttempted = false

    /// Creates a form view model that saves into `repository`.
    init(repository: any RecipesRepository) {
        self.repository = repository
    }

    /// The issues to show for `field`: none until it was edited or a Save failed.
    func issues(for field: RecipeFormField) -> [RecipeValidationIssue] {
        guard saveAttempted || editedFields.contains(field) else { return [] }
        return currentIssues.filter { Self.field(of: $0) == field }.sorted { $0.order < $1.order }
    }

    /// Validates and saves. A failed rule saves nothing, reveals every issue, and sets `firstInvalidField`.
    func save() async {
        guard !isSaving else { return }
        saveAttempted = true
        saveError = nil
        let issues = currentIssues
        if !issues.isEmpty {
            firstInvalidField = RecipeFormField.allCases.first { field in
                issues.contains { Self.field(of: $0) == field }
            }
            return
        }
        firstInvalidField = nil
        isSaving = true
        defer { isSaving = false }
        do {
            savedRecipe = try await repository.add(draft)
        } catch {
            saveError = error as? RecipesError ?? .storage
        }
    }

    private var draft: RecipeDraft {
        RecipeDraft(
            title: title,
            minutes: Int(minutesText.trimmingCharacters(in: .whitespacesAndNewlines)),
            difficulty: difficulty,
            ingredients: ingredientsText.split(whereSeparator: \.isNewline).map(String.init)
        )
    }

    private var currentIssues: Set<RecipeValidationIssue> {
        if case .invalid(let issues) = draft.validation { return issues }
        return []
    }

    private func markEdited(_ field: RecipeFormField) {
        editedFields.insert(field)
    }

    private static func field(of issue: RecipeValidationIssue) -> RecipeFormField {
        switch issue {
        case .titleBlank, .titleTooLong: .title
        case .minutesOutOfRange: .minutes
        case .noIngredients: .ingredients
        }
    }
}

private extension RecipeValidationIssue {
    var order: Int {
        switch self {
        case .titleBlank: 0
        case .titleTooLong: 1
        case .minutesOutOfRange: 2
        case .noIngredients: 3
        }
    }
}
