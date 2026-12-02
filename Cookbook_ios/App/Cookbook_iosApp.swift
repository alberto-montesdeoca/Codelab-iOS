import RecipesPresentation
import SwiftUI

@main
struct Cookbook_iosApp: App {
    private let dependencies = Result { try AppDependencies() }

    var body: some Scene {
        WindowGroup {
            switch dependencies {
            case .success(let dependencies):
                RecipesRootView(repository: dependencies.repository, settings: dependencies.settings)
            case .failure:
                ContentUnavailableView(
                    "Cookbook cannot start",
                    systemImage: "exclamationmark.triangle",
                    description: Text("The recipe storage could not be opened.")
                )
            }
        }
    }
}
