// The Result-typed JavaScript methods of WKWebView, written for Darling from Apple's public WebKit
// documentation.

import _DarlingWebKitShim
import Foundation

extension WKWebView {
    // Frames and content worlds are not separated: the script runs in the main frame's page world.
    public func evaluateJavaScript(_ javaScript: String, in frame: WKFrameInfo? = nil, in contentWorld: WKContentWorld,
                                   completionHandler: ((Result<Any, Error>) -> Void)? = nil) {
        evaluateJavaScript(javaScript) { value, error in
            guard let completionHandler = completionHandler else { return }
            if let error = error {
                completionHandler(.failure(error))
            } else {
                completionHandler(.success(value as Any))
            }
        }
    }

    public func callAsyncJavaScript(_ functionBody: String, arguments: [String: Any] = [:], in frame: WKFrameInfo? = nil,
                                    in contentWorld: WKContentWorld,
                                    completionHandler: ((Result<Any, Error>) -> Void)? = nil) {
        // Waiting for the promise of an async function needs support that Darling's WebKit lacks, so the call
        // fails as a script that threw would (WKErrorJavaScriptExceptionOccurred).
        DispatchQueue.main.async {
            completionHandler?(.failure(NSError(domain: "WKErrorDomain", code: 4)))
        }
    }

    public func callAsyncJavaScript(_ functionBody: String, arguments: [String: Any] = [:], in frame: WKFrameInfo? = nil,
                                    contentWorld: WKContentWorld) async throws -> Any? {
        throw NSError(domain: "WKErrorDomain", code: 4)
    }
}
