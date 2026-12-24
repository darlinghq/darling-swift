// SPDX-License-Identifier: Apache-2.0 WITH Swift-exception

import Foundation

precondition(URLResourceValues().addedToDirectoryDate == nil)

var template = Array((NSTemporaryDirectory() + "url-added-date.XXXXXX").utf8CString)
let fd = mkstemp(&template)
precondition(fd >= 0)
close(fd)
let path = String(cString: template)
defer { unlink(path) }

let fileURL = URL(fileURLWithPath: path)
let unseeded = try fileURL.resourceValues(forKeys: [.addedToDirectoryDateKey])
precondition(unseeded.addedToDirectoryDate == (unseeded.allValues[.addedToDirectoryDateKey] as? Date))
let nameOnly = try fileURL.resourceValues(forKeys: [.nameKey])
precondition(nameOnly.addedToDirectoryDate == nil)

// Darling's CoreFoundation does not shadow computed properties with temporary values.
if unseeded.addedToDirectoryDate == nil {
    let expected = Date(timeIntervalSinceReferenceDate: 750_000_000)
    var url = URL(fileURLWithPath: path)
    url.setTemporaryResourceValue(expected, forKey: .addedToDirectoryDateKey)
    let unrequested = try url.resourceValues(forKeys: [.nameKey])
    precondition(unrequested.addedToDirectoryDate == nil)
    let seeded = try url.resourceValues(forKeys: [.addedToDirectoryDateKey])
    precondition(seeded.addedToDirectoryDate == expected)

    var wrongUrl = URL(fileURLWithPath: path)
    wrongUrl.setTemporaryResourceValue("not-a-date", forKey: .addedToDirectoryDateKey)
    let wrong = try wrongUrl.resourceValues(forKeys: [.addedToDirectoryDateKey])
    precondition(wrong.addedToDirectoryDate == nil)
}

print("PASS addedToDirectoryDate")
