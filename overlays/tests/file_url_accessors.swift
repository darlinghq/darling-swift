// SPDX-License-Identifier: Apache-2.0 WITH Swift-exception
// SPDX-FileCopyrightText: 2026 Lubos Dolezel

import Foundation

let root = FileManager.default.temporaryDirectory
precondition(URL.homeDirectory.path == NSHomeDirectory())
precondition(URL.homeDirectory.hasDirectoryPath)

let literal = URL(filePath: "space #?.txt", directoryHint: .notDirectory, relativeTo: root)
precondition(literal.lastPathComponent == "space #?.txt")
precondition(literal.baseURL == root)
precondition(!literal.hasDirectoryPath)

let inferredDirectory = URL(filePath: "child/", relativeTo: root)
precondition(inferredDirectory.hasDirectoryPath)
let inferredFile = URL(filePath: "child", relativeTo: root)
precondition(!inferredFile.hasDirectoryPath)

let checkedDirectory = URL(filePath: root.path, directoryHint: .checkFileSystem)
precondition(checkedDirectory.hasDirectoryPath)
print("File URL accessors passed")
