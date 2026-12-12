// Copyright (C) 2026 Lubos Dolezel

import Foundation
import System

let file = URL(fileURLWithPath: "/tmp/darling overlay #é")
precondition(FilePath(file) == file.withUnsafeFileSystemRepresentation {
    $0.map { FilePath(platformString: $0) }
})
precondition(FilePath(file) != nil)

let escaped = URL(string: "file:///tmp/one%20two%23three")!
precondition(FilePath(escaped) == FilePath("/tmp/one two#three"))

let base = URL(fileURLWithPath: "/tmp/parent", isDirectory: true)
let relative = URL(string: "child%20file", relativeTo: base)!
precondition(FilePath(relative) == FilePath("/tmp/parent/child file"))

let localhost = URL(string: "file://LOCALHOST/tmp/one%20two")!
precondition(FilePath(localhost) == FilePath("/tmp/one two"))

let web = URL(string: "https://example.invalid/tmp/one%20two")!
let remoteFile = URL(string: "file://example.invalid/tmp/one%20two")!
precondition(FilePath(web) == nil)
precondition(FilePath(remoteFile) == nil)
