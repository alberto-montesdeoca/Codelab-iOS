import RecipesDomain
import SwiftUI

/// The new-recipe form: renders `RecipeFormViewModel` and forwards Save and Cancel.
struct RecipeFormView: View {
    @Bindable var viewModel: RecipeFormViewModel
    let onCancel: () -> Void
    let onSaved: () -> Void

    @FocusState private var focus: RecipeFormField?

    var body: some View {
        NavigationStack {
            Form {
                Section("Title") {
                    TextField("Title", text: $viewModel.title)
                        .focused($focus, equals: .title)
                    issueText(for: .title)
                }
                Section("Time") {
                    TextField("Minutes", text: $viewModel.minutesText)
                        #if os(iOS)
                        .keyboardType(.numberPad)
                        #endif
                        .focused($focus, equals: .minutes)
                    issueText(for: .minutes)
                }
                Section("Difficulty") {
                    Picker("Difficulty", selection: $viewModel.difficulty) {
                        Text("Easy").tag(Difficulty.easy)
                        Text("Medium").tag(Difficulty.medium)
                        Text("Hard").tag(Difficulty.hard)
                    }
                    .pickerStyle(.segmented)
                }
                Section("Ingredients, one per line") {
                    TextEditor(text: $viewModel.ingredientsText)
                        .frame(minHeight: 120)
                        .focused($focus, equals: .ingredients)
                    issueText(for: .ingredients)
                }
                if let error = viewModel.saveError {
                    Section {
                        Text(error.formMessage).foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("New recipe")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { Task { await save() } }
                }
                #if os(iOS)
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focus = nil }
                }
                #endif
            }
        }
    }

    private func save() async {
        await viewModel.save()
        if viewModel.savedRecipe != nil {
            onSaved()
        } else {
            focus = viewModel.firstInvalidField
        }
    }

    @ViewBuilder
    private func issueText(for field: RecipeFormField) -> some View {
        ForEach(viewModel.issues(for: field), id: \.self) { issue in
            Text(issue.message)
                .font(.footnote)
                .foregroundStyle(.red)
        }
    }
}

private extension RecipeValidationIssue {
    var message: LocalizedStringKey {
        switch self {
        case .titleBlank: "Enter a title."
        case .titleTooLong: "The title can have at most 80 characters."
        case .minutesOutOfRange: "Enter a time from 1 to 600 minutes."
        case .noIngredients: "Add at least one ingredient."
        }
    }
}

private extension RecipesError {
    var formMessage: LocalizedStringKey {
        switch self {
        case .invalidDraft: "The recipe is not valid."
        default: "The recipe could not be saved. Try again."
        }
    }
}

#Preview("Empty") {
    RecipeFormView(
        viewModel: RecipeFormViewModel(repository: InMemoryRecipesRepository()),
        onCancel: {},
        onSaved: {}
    )
}
