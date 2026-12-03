import RecipesDomain
import SwiftUI

extension RecipesError {
    /// The user-facing explanation of the error as a string, for announcements.
    var text: String {
        switch self {
        case .offline: String(localized: "You are offline. Check your connection and try again.")
        case .server: String(localized: "The server had a problem. Try again later.")
        case .invalidData: String(localized: "The server sent data the app cannot read.")
        case .storage: String(localized: "The recipes could not be saved on this device.")
        case .invalidDraft: String(localized: "The recipe is not valid.")
        }
    }

    /// The user-facing explanation of the error, shared by every screen.
    var message: LocalizedStringKey { LocalizedStringKey(text) }
}
