/// The ways a recipes operation can fail, free of transport and storage details.
public enum RecipesError: Error, Equatable, Sendable {
    /// The device has no usable network connection.
    case offline
    /// The server failed or could not be reached correctly.
    case server
    /// The server answered with data the app cannot use.
    case invalidData
    /// Saving to or reading from local storage failed.
    case storage
    /// The draft breaks a validation rule, so nothing was saved.
    case invalidDraft
}
