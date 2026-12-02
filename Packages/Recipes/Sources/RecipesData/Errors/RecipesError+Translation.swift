import APIClient
import Foundation
import RecipesDomain

extension RecipesError {
    /// Translates a transport or decoding failure into a domain error.
    ///
    /// - A `RecipesError` comes out unchanged.
    /// - `APIError.offline` and any other `URLError` (such as a timeout) map to `.offline`.
    /// - Other `APIError` cases and any unrecognised error map to `.server`.
    /// - `DecodingError` maps to `.invalidData`.
    init(translating error: any Error) {
        switch error {
        case let error as RecipesError:
            self = error
        case let error as APIError:
            self = error == .offline ? .offline : .server
        case is DecodingError:
            self = .invalidData
        case is URLError:
            self = .offline
        default:
            self = .server
        }
    }
}
