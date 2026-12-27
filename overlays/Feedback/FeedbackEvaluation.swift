import FeedbackService
import Foundation

public struct FBKEvaluation {
    public struct Response {}
}

public protocol FBKEvaluationControllerDelegateBase: AnyObject {
    func evaluationDidComplete(controller: FBKEvaluationController, evaluation: FBKSEvaluation)
    func evaluationDidComplete(controller: FBKEvaluationController, response: FBKEvaluation.Response)
    func evaluationDidFail(controller: FBKEvaluationController, error: Error)
}

public protocol FBKEvaluationControllerDelegate: FBKEvaluationControllerDelegateBase {}

extension FBKEvaluationControllerDelegate {
    public func evaluationDidComplete(controller: FBKEvaluationController, response: FBKEvaluation.Response) {}
}

// Darling sends no feedback: every report fails, on the main queue and after the call returns.
open class FBKEvaluationController {
    private weak var delegate: (any FBKEvaluationControllerDelegate)?

    public init(delegate: any FBKEvaluationControllerDelegate) {
        self.delegate = delegate
    }

    open func userDidLike(subject: FBKSEvaluation.Subject, showFeedbackForm: Bool) {
        fail()
    }

    open func userDidDislike(subject: FBKSEvaluation.Subject, showFeedbackForm: Bool) {
        fail()
    }

    open func userDidReportAConcern(subject: FBKSEvaluation.Subject, showFeedbackForm: Bool) {
        fail()
    }

    open func reset() {}

    // The two SF Symbol names are INFERRED, not measured on macOS.
    public static func systemImageName(for action: FBKSEvaluation.Action, hasResponse: Bool) -> String {
        hasResponse ? "exclamationmark.bubble.fill" : "exclamationmark.bubble"
    }

    private func fail() {
        DispatchQueue.main.async {
            self.delegate?.evaluationDidFail(controller: self, error: FBKDraftError.submissionUnavailable)
        }
    }
}
