// PreviewsServicesUI.framework (private), written for Darling. Xcode's PreviewsXcode uses SuppressedPresentation, so
// the type must be real. It has the names Xcode imports; the raw type String is from the SDK's .tbd.

/// A presentation that a preview asked for and that was not shown.
public enum SuppressedPresentation: String {
    // GUESS: the raw values are the case names. No permitted source shows Apple's.
    case unknown
    case appModal
    case child
    case colorPicker
    case documentBrowser
    case documentPicker
    case fontPicker
    case printPanel
    case sceneActivation
    case shareSheet
    case sheet
}
