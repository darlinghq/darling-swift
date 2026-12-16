// NSString(string:) and Substring bridging through the Foundation overlay, under Darling.
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let source: NSMutableString = "abc"
let copy = NSString(string: source as NSString)
source.append("def")
check(copy as String == "abc", "NSString(string:) copies, so mutating the source leaves the copy alone")
check(source as String == "abcdef", "the source mutated")

let sub = ("xxhelloxx" as String).dropFirst(2).dropLast(2)
let bridged = sub as NSString
check(bridged as String == "hello", "a Substring bridges to NSString")
check((bridged as Substring) == "hello", "an NSString bridges back to Substring")

print(failures == 0 ? "PASS: string nsstring init" : "FAILED: \(failures)")
exit(failures == 0 ? 0 : 1)
