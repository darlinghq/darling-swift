// Darling sends no feedback, so there is never an evaluation: these are the types that Photos, Reminders and the
// Feedback overlay name.
// The application names are from the main programs' import tables; neither imports a Subject name.
public final class FBKSEvaluation {
    public struct FormResponse: Equatable {}

    // The case is there only because Swift compiles a function that takes an enum without cases to a trap.
    public enum Subject {
        case darlingPlaceholder
    }

    public enum Action {
        case reportConcern
    }

    public var formResponse: FormResponse? {
        nil
    }
}
