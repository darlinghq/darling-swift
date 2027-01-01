// AVAssetExportSession.export(to:as:isolation:) over -exportAsynchronouslyWithCompletionHandler:, written for Darling from
// Apple's public documentation (developer.apple.com/documentation/avfoundation/avassetexportsession/export(to:as:isolation:)).
// The errors were observed on macOS 26.7.3: the session's own error, or CancellationError for a cancelled export.

@_exported import AVFoundation // Clang module
import Foundation

extension AVAssetExportSession {
    @available(macOS 10.15, iOS 13.0, tvOS 13.0, visionOS 1.0, *)
    @backDeployed(before: macOS 26.0, iOS 26.0, tvOS 26.0, visionOS 26.0)
    public final func export(to url: URL, as fileType: AVFileType,
                             isolation: isolated (any Actor)? = #isolation) async throws {
        outputURL = url
        outputFileType = fileType
        nonisolated(unsafe) let session = self
        await withTaskCancellationHandler {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                session.exportAsynchronously { continuation.resume() }
                // The task may have been cancelled before the export could be.
                if Task.isCancelled { session.cancelExport() }
            }
        } onCancel: {
            // A session that is cancelled before its export starts cannot be started any more.
            if session.status != .unknown { session.cancelExport() }
        }
        if let error { throw error }
        if status == .cancelled { throw CancellationError() }
    }
}
