// kCFStringEncodingASCII through the Foundation overlay, under Darling (CFString.h: 0x0600).
import Foundation

let encoding: CFStringEncoding = Foundation.kCFStringEncodingASCII
guard encoding == 0x0600 else {
    fatalError("kCFStringEncodingASCII is \(encoding), expected 0x0600")
}

var buffer = [CChar](repeating: 0, count: 16)
guard CFStringGetCString("darling" as CFString, &buffer, buffer.count, encoding),
      String(cString: buffer) == "darling" else {
    fatalError("CFStringGetCString with kCFStringEncodingASCII failed")
}

print("PASS")
