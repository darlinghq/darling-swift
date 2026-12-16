import AppKit
import Foundation

public enum FBKDraftError: Error {
    case submissionUnavailable
}

open class FBKFeedbackForm {
    public enum Question: Hashable {
        case title
        case description
        case area
        case custom(String)
    }

    public let identifier: String
    open var attachments: [URL] = []
    open var localizedAttachmentLegalText: String?
    private var answers: [Question: String] = [:]

    public init(identifier: String) {
        self.identifier = identifier
    }

    open func prefill(question: Question, answer: String) {
        answers[question] = answer
    }

    public func answer(for question: Question) -> String? {
        answers[question]
    }
}

public protocol FBKFeedbackDraftViewControllerDelegate: AnyObject {}

@MainActor
open class FBKFeedbackDraftViewController: NSViewController {
    public let feedbackForm: FBKFeedbackForm
    open weak var delegate: FBKFeedbackDraftViewControllerDelegate?

    public init(feedbackForm: FBKFeedbackForm) {
        self.feedbackForm = feedbackForm
        super.init(nibName: nil, bundle: nil)
    }

    public required init?(coder: NSCoder) {
        return nil
    }

    open override func loadView() {
        let title = feedbackForm.answer(for: .title) ?? feedbackForm.identifier
        let details = feedbackForm.answer(for: .description) ?? ""
        let message = [title, details].filter { !$0.isEmpty }.joined(separator: "\n\n")
        let label = NSTextField(frame: .zero)
        label.stringValue = message
        label.isEditable = false
        label.isSelectable = true
        label.isBezeled = false
        label.drawsBackground = false
        view = label
    }
}
