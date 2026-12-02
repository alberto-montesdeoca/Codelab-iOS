import RecipesDomain
import SwiftUI

extension RecipesError {
    /// The user-facing explanation of the error, shared by every screen.
    var message: LocalizedStringKey {
        switch self {
        case .offline: "You are offline. Check your connection and try again."
        case .server: "The server had a problem. Try again later."
        case .invalidData: "The server sent data the app cannot read."
        case .storage: "The recipes could not be saved on this device."
        case .invalidDraft: "The recipe is not valid."
        }
    }
}
