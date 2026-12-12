import CoreFoundation
import Foundation

func check(_ url: URL, _ bytes: [UInt8], _ label: String) {
    precondition(Array(url.dataRepresentation) == bytes, label)
}

let base = URL(string: "https://example.test/a/")!
let relative = "../caf%C3%A9/?a=1#heading"
check(URL(string: relative, relativeTo: base)!, Array(relative.utf8), "relative URL")

let absolute = "https://example.test/%E2%9C%93?q=a%20b#c"
check(URL(string: absolute)!, Array(absolute.utf8), "absolute URL")

check(URL(fileURLWithPath: "/tmp/URLData"), Array("file:///tmp/URLData".utf8), "file URL")
let escapedFile = "file:///tmp/URL%20Data%20%23"
check(URL(string: escapedFile)!, Array(escapedFile.utf8), "escaped file URL")

let long = String(repeating: "segment/", count: 40) + "leaf%20name"
check(URL(string: long, relativeTo: base)!, Array(long.utf8), "long relative URL")

let latinBytes: [UInt8] = [99, 97, 102, 233]
let cf = latinBytes.withUnsafeBufferPointer {
    CFURLCreateWithBytes(nil, $0.baseAddress, $0.count, CFStringBuiltInEncodings.isoLatin1.rawValue, nil)!
}
check(unsafeBitCast(cf, to: NSURL.self) as URL, latinBytes, "original Latin-1 bytes")
let filePath = "/tmp/café+?#% name"
let filePathData = Array("file:///tmp/cafe\u{301}+?#% name".utf8)
let filePathURL = URL(fileURLWithPath: filePath, isDirectory: false)
check(filePathURL, filePathData, "original file path bytes")
check(filePathURL.standardizedFileURL, filePathData, "standardized file path bytes")
let relativeFilePath = URL(fileURLWithPath: "literal%20 name", isDirectory: false,
                           relativeTo: URL(fileURLWithPath: "/tmp", isDirectory: true))
check(relativeFilePath, Array("literal%20 name".utf8), "original relative file path bytes")
let bridgedFilePath = filePathURL._bridgeToObjectiveC()
check(bridgedFilePath as URL, Array(bridgedFilePath.dataRepresentation), "Objective-C URL round trip")
check(URL(string: filePathURL.relativeString)!, Array(filePathURL.relativeString.utf8), "escaped URL string")
filePath.withCString {
    check(URL(fileURLWithFileSystemRepresentation: $0, isDirectory: false, relativeTo: nil),
          Array(("file://" + filePath).utf8), "file-system path bytes")
}
print("URL data representation passed")
