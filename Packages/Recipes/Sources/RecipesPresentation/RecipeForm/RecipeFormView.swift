import RecipesDomain
import SwiftUI

/// The new-recipe form: renders `RecipeFormViewModel` and forwards Save and Cancel.
struct RecipeFormView: View {
    @Bindable var viewModel: RecipeFormViewModel
    let onCancel: () -> Void
    let onSaved: () -> Void

    @FocusState private var focus: RecipeFormField?
    @AccessibilityFocusState private var screenReaderFocus: RecipeFormField?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var editorMinHeight = 120

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title", text: $viewModel.title)
                        .focused($focus, equals: .title)
                        .accessibilityFocused($screenReaderFocus, equals: .title)
                    issueText(for: .title)
                } header: {
                    Text("Title").accessibilityAddTraits(.isHeader)
                }
                Section {
                    TextField("Minutes", text: $viewModel.minutesText)
                        #if os(iOS)
                        .keyboardType(.numberPad)
                        #endif
                        .focused($focus, equals: .minutes)
                        .accessibilityFocused($screenReaderFocus, equals: .minutes)
                    issueText(for: .minutes)
                } header: {
                    Text("Time").accessibilityAddTraits(.isHeader)
                }
                Section {
                    difficultyPicker
                } header: {
                    Text("Difficulty").accessibilityAddTraits(.isHeader)
                }
                Section {
                    TextEditor(text: $viewModel.ingredientsText)
                        .frame(minHeight: editorMinHeight)
                        .accessibilityLabel("Ingredients")
                        .focused($focus, equals: .ingredients)
                        .accessibilityFocused($screenReaderFocus, equals: .ingredients)
                    issueText(for: .ingredients)
                } header: {
                    Text("Ingredients, one per line").accessibilityAddTraits(.isHeader)
                }
                if let error = viewModel.saveError {
                    Section {
                        Label {
                            Text(error.message)
                        } icon: {
                            Image(systemName: "exclamationmark.triangle")
                                .accessibilityHidden(true)
                        }
                        .foregroundStyle(.red)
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
        if let recipe = viewModel.savedRecipe {
            AccessibilityNotification.Announcement("Saved \(recipe.title)").post()
            onSaved()
        } else {
            focus = viewModel.firstInvalidField
            screenReaderFocus = viewModel.firstInvalidField
            if let error = viewModel.saveError {
                AccessibilityNotification.Announcement(error.text).post()
            }
        }
    }

    /// Segmented controls cut "Medium" off at accessibility sizes, so those sizes get a menu.
    @ViewBuilder
    private var difficultyPicker: some View {
        let picker = Picker("Difficulty", selection: $viewModel.difficulty) {
            Text("Easy").tag(Difficulty.easy)
            Text("Medium").tag(Difficulty.medium)
            Text("Hard").tag(Difficulty.hard)
        }
        if dynamicTypeSize.isAccessibilitySize {
            picker.pickerStyle(.menu)
        } else {
            picker.pickerStyle(.segmented)
        }
    }

    @ViewBuilder
    private func issueText(for field: RecipeFormField) -> some View {
        ForEach(viewModel.issues(for: field), id: \.self) { issue in
            Label {
                Text(issue.message)
            } icon: {
                Image(systemName: "exclamationmark.circle")
                    .accessibilityHidden(true)
            }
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

#Preview("Empty") {
    RecipeFormView(
        viewModel: RecipeFormViewModel(repository: InMemoryRecipesRepository()),
        onCancel: {},
        onSaved: {}
    )
}

#Preview("Largest text") {
    RecipeFormView(
        viewModel: RecipeFormViewModel(repository: InMemoryRecipesRepository()),
        onCancel: {},
        onSaved: {}
    )
    .environment(\.dynamicTypeSize, .accessibility5)
}
