// NSFileHandle.seekToEnd() through the Foundation overlay, under Darling.
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let path = NSTemporaryDirectory() + "file_handle_seek_to_end-\(getpid()).txt"
FileManager.default.createFile(atPath: path, contents: Data("hello".utf8))
defer { try? FileManager.default.removeItem(atPath: path) }

let handle = (NSFileHandle.fileHandleForReading(atPath: path) as! NSFileHandle)
do {
    check(try handle.seekToEnd() == 5, "seekToEnd returns the size")
    check(try handle.seekToEnd() == 5, "seekToEnd at the end stays at the size")
} catch {
    check(false, "unexpected error \(error)")
}
try? handle.close()

// Declared `func seekToEnd() throws -> UInt64` in the public API, so a closed handle must throw, not raise.
do {
    _ = try handle.seekToEnd()
    check(false, "seekToEnd on a closed handle throws")
} catch {
    check(true, "seekToEnd on a closed handle throws")
}

print(failures == 0 ? "PASS: file handle seekToEnd" : "FAILED: \(failures)")
exit(failures == 0 ? 0 : 1)
