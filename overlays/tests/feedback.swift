// Feedback and FeedbackService: every evaluation report fails through the delegate, after the call returns.
// Build with overlays/build-testing.sh's flags and link both frameworks. Exits non-zero on failure.

import Feedback
import FeedbackService
import Foundation
import ObjectiveC

setvbuf(stdout, nil, _IONBF, 0)
var failures = 0
func check(_ ok: Bool, _ what: String) {
    print("\(ok ? "PASS" : "FAIL"): \(what)")
    if !ok { failures += 1 }
}

final class Delegate: FBKEvaluationControllerDelegate {
    var errors: [Error] = []
    var controllers: [FBKEvaluationController] = []
    var completed = 0

    func evaluationDidComplete(controller: FBKEvaluationController, evaluation: FBKSEvaluation) {
        completed += 1
    }

    func evaluationDidFail(controller: FBKEvaluationController, error: Error) {
        controllers.append(controller)
        errors.append(error)
    }
}

func drain() {
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.2))
}

// No public API makes these values and none of them is read.
func made<T>(_: T.Type) -> T {
    UnsafeMutableRawPointer.allocate(byteCount: max(MemoryLayout<T>.size, 1), alignment: MemoryLayout<T>.alignment)
        .load(as: T.self)
}
let evaluation = class_createInstance(FBKSEvaluation.self, 0) as! FBKSEvaluation
check(evaluation.formResponse == nil, "an evaluation has no form response")
let formResponse = made(FBKSEvaluation.FormResponse.self)
check(formResponse == formResponse, "form responses are equal")

var delegate: Delegate? = Delegate()
let controller = FBKEvaluationController(delegate: delegate!)
let reports: [(String, () -> Void)] = [
    ("like", { controller.userDidLike(subject: .darlingPlaceholder, showFeedbackForm: true) }),
    ("dislike", { controller.userDidDislike(subject: .darlingPlaceholder, showFeedbackForm: false) }),
    ("concern", { controller.userDidReportAConcern(subject: .darlingPlaceholder, showFeedbackForm: true) }),
]
for (index, (name, report)) in reports.enumerated() {
    report()
    check(delegate!.errors.count == index, "\(name): no callback before the call returns")
    drain()
    check(delegate!.errors.count == index + 1, "\(name): one failure")
    check(delegate!.errors.last as? FBKDraftError == .submissionUnavailable, "\(name): submissionUnavailable")
    check(delegate!.controllers.last === controller, "\(name): the controller is passed")
}

func respond(_ delegate: some FBKEvaluationControllerDelegateBase) {
    delegate.evaluationDidComplete(controller: controller, response: made(FBKEvaluation.Response.self))
}
respond(delegate!)
drain()
check(delegate!.completed == 0 && delegate!.errors.count == 3, "the default response callback does nothing")

let plain = FBKEvaluationController.systemImageName(for: .reportConcern, hasResponse: false)
let filled = FBKEvaluationController.systemImageName(for: .reportConcern, hasResponse: true)
check(plain == "exclamationmark.bubble", "image without a response")
check(filled == "exclamationmark.bubble.fill", "image with a response")

controller.reset()
drain()
check(delegate!.errors.count == 3, "reset calls nothing")
weak var released = delegate
delegate = nil
check(released == nil, "the controller does not keep its delegate")
controller.userDidLike(subject: .darlingPlaceholder, showFeedbackForm: false)
drain()
check(true, "a report without a delegate returns")

print(failures == 0 ? "feedback: all passed" : "feedback: \(failures) failed")
exit(failures == 0 ? 0 : 1)
