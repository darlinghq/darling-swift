// Copyright (C) 2026 Darling Developers
//
// AVAssetExportSession.export(to:as:isolation:): it returns when the file is there, throws the session's error when the export
// failed and CancellationError when the task or the session was cancelled, and leaves no file behind then. The errors are the
// ones macOS 26.7.3 throws. Needs an AVFoundation whose AVAssetExportSession exports. Run with `darling shell`; it prints a line
// per check and ends with PASS or FAIL.
// The movie is 0.6 s of 16 x 16 H.264 and 8 kHz mono AAC, made with FFmpeg.
import AVFoundation
import Foundation

let movie = Data(base64Encoded: """
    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
    """, options: .ignoreUnknownCharacters)!

@MainActor var failures = 0
@MainActor func check(_ condition: Bool, _ message: String) {
    print("\(condition ? "ok" : "FAIL"): \(message)")
    if !condition { failures += 1 }
}

let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
let source = directory.appendingPathComponent("in.mp4")
func exists(_ url: URL) -> Bool { FileManager.default.fileExists(atPath: url.path) }
func asset(_ url: URL) -> AVURLAsset {
    let asset: AVURLAsset? = AVURLAsset(url: url) // optional in Darling's headers
    return asset!
}
func newSession(_ url: URL = source) -> AVAssetExportSession {
    AVAssetExportSession(asset: asset(url), presetName: AVAssetExportPresetPassthrough)!
}

@MainActor func thrown(_ session: AVAssetExportSession, _ url: URL, _ type: AVFileType = .mp4) async -> (any Error)? {
    do { try await session.export(to: url, as: type); return nil } catch { return error }
}

@main struct Test {
    @MainActor static func main() async throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try movie.write(to: source)

        let output = directory.appendingPathComponent("out.mp4")
        var session = newSession()
        var error = await thrown(session, output)
        check(error == nil && session.status == .completed && session.error == nil, "an export succeeds (\(String(describing: error)))")
        check(Thread.isMainThread, "and returns to the caller's actor")
        check(session.outputURL == output && session.outputFileType == .mp4, "the session has the URL and the file type")
        let tracks = asset(output).tracks.map(\.mediaType)
        check(tracks == asset(source).tracks.map(\.mediaType) && tracks.count == 2,
              "the file has the tracks of the source")

        session = newSession()
        let size = try Data(contentsOf: output).count
        error = await thrown(session, output)
        check((error as? AVError)?.code == .fileAlreadyExists, "an existing file is AVError.fileAlreadyExists (\(String(describing: error)))")
        check(session.status == .failed && (error as NSError?) == session.error as NSError?, "which is the session's error")
        check(try Data(contentsOf: output).count == size, "and the file is left alone")

        let wave = directory.appendingPathComponent("out.wav")
        error = await thrown(newSession(), wave, .wav)
        check((error as? AVError)?.code == .operationNotSupportedForAsset && !exists(wave), "a file type that cannot be written throws")

        let junk = directory.appendingPathComponent("junk.mp4")
        try Data("not a movie".utf8).write(to: junk)
        error = await thrown(newSession(junk), directory.appendingPathComponent("junk-out.mp4"))
        check((error as? AVError)?.code == .unknown, "a source that is no movie throws")

        // A task that is cancelled before it exports.
        let early = newSession(), earlyURL = directory.appendingPathComponent("early.mp4")
        let task = Task { @MainActor in
            while !Task.isCancelled { await Task.yield() }
            return await thrown(early, earlyURL)
        }
        task.cancel()
        error = await task.value
        check(error is CancellationError && early.status == .cancelled && !exists(earlyURL), "a cancelled task throws CancellationError")

        // One that is cancelled at any later time: it ends either way, and says which.
        var consistent = true, cancelled = 0
        for i in 0..<30 {
            let session = newSession(), url = directory.appendingPathComponent("task\(i).mp4")
            let task = Task { @MainActor in await thrown(session, url) }
            while session.status == .unknown { await Task.yield() }
            try await Task.sleep(nanoseconds: UInt64(i) * 200_000)
            if i % 2 == 0 { task.cancel() } else { session.cancelExport() }
            let error = await task.value
            cancelled += error == nil ? 0 : 1
            consistent = consistent && (error == nil ? session.status == .completed && exists(url)
                : error is CancellationError && session.status == .cancelled && !exists(url))
        }
        check(consistent && cancelled > 0, "a cancelled export throws CancellationError and leaves no file (\(cancelled) of 30 were in time)")

        print(failures == 0 ? "PASS: avfoundation_export" : "FAIL: \(failures) checks")
        exit(failures == 0 ? 0 : 1)
    }
}
