import Foundation

let manager = FileManager.default
let directory = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
    .appendingPathComponent("darling-replace-item-" + UUID().uuidString, isDirectory: true)
try manager.createDirectory(at: directory, withIntermediateDirectories: false)
defer { try? manager.removeItem(at: directory) }

let original = directory.appendingPathComponent("original.txt")
let replacement = directory.appendingPathComponent("replacement.txt")
let backup = directory.appendingPathComponent("backup.txt")
let oldBytes = Data("old contents".utf8)
let newBytes = Data("replacement contents".utf8)

func prepare() throws {
    try oldBytes.write(to: original)
    try newBytes.write(to: replacement)
}

func verifyReplacement(_ result: URL?) throws {
    precondition(result?.path == original.path, "replacement URL")
    let bytes = try Data(contentsOf: original)
    precondition(bytes == newBytes, "replacement contents")
    precondition(!manager.fileExists(atPath: replacement.path), "replacement was consumed")
}

try prepare()
try verifyReplacement(manager.replaceItemAt(original, withItemAt: replacement, options: [.usingNewMetadataOnly]))

try prepare()
try verifyReplacement(manager.replaceItemAt(original, withItemAt: replacement, backupItemName: "backup.txt",
    options: [.usingNewMetadataOnly, .withoutDeletingBackupItem]))
let saved = try Data(contentsOf: backup)
precondition(saved == oldBytes, "retained backup contents")

try manager.removeItem(at: backup)
try prepare()
try verifyReplacement(manager.replaceItemAt(original, withItemAt: replacement, backupItemName: "backup.txt"))
precondition(!manager.fileExists(atPath: backup.path), "successful replacement deletes the backup by default")

try oldBytes.write(to: original)
do {
    _ = try manager.replaceItemAt(original, withItemAt: replacement)
    preconditionFailure("missing replacement should throw")
} catch {
    let cocoa = error as NSError
    precondition(cocoa.domain == NSCocoaErrorDomain, "replacement error domain")
}
let originalAfterError = try Data(contentsOf: original)
precondition(originalAfterError == oldBytes, "failed replacement preserves original contents")
print("FileManager replacement passed")
