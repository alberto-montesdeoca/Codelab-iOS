import APIClient
import Foundation
import RecipesDomain

extension RecipesError {
    /// Translates a transport or decoding failure into a domain error.
    ///
    /// - A `RecipesError` comes out unchanged.
    /// - `APIError.offline` and connectivity `URLError`s (no connection, lost connection, data
    ///   not allowed, timeout, cannot connect, cannot find host, DNS failure) map to `.offline`.
    /// - Any other `URLError`, other `APIError` cases and any unrecognised error map to `.server`.
    /// - `DecodingError` maps to `.invalidData`.
    init(translating error: any Error) {
        switch error {
        case let error as RecipesError:
            self = error
        case let error as APIError:
            self = error == .offline ? .offline : .server
        case is DecodingError:
            self = .invalidData
        case let error as URLError:
            self = Self.offlineURLErrorCodes.contains(error.code) ? .offline : .server
        default:
            self = .server
        }
    }

    private static let offlineURLErrorCodes: Set<URLError.Code> = [
        .notConnectedToInternet,
        .networkConnectionLost,
        .dataNotAllowed,
        .timedOut,
        .cannotConnectToHost,
        .cannotFindHost,
        .dnsLookupFailed,
    ]
}
