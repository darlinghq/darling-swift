// OSLogMessageComponent.argument maps each argumentCategory to its Argument case with the matching typed value,
// under Darling. The components are instances of a runtime subclass whose accessors return fixed values, since the
// class has no public initializer. A data or string category without a value, and an unknown category, read as
// undefined; the category values and the redacted case are those a Mac reports (probe X121).
// Marker: SWIFTOVL-OSLOG-ARG-91a2.
import Foundation
import ObjectiveC
import OSLog

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

var classIndex = 0
func component(category: Int, data: Data? = nil, double: Double = 0, int64: Int64 = 0, string: String? = nil,
               uint64: UInt64 = 0) -> OSLogMessageComponent {
    classIndex += 1
    let cls: AnyClass = objc_allocateClassPair(OSLogMessageComponent.self, "SwiftOVLComponent\(classIndex)", 0)!
    func add(_ name: String, _ block: Any, _ types: String) {
        precondition(class_addMethod(cls, NSSelectorFromString(name), imp_implementationWithBlock(block), types))
    }
    let categoryBlock: @convention(block) (AnyObject) -> Int = { _ in category }
    let dataBlock: @convention(block) (AnyObject) -> NSData? = { _ in data.map { $0 as NSData } }
    let doubleBlock: @convention(block) (AnyObject) -> Double = { _ in double }
    let int64Block: @convention(block) (AnyObject) -> Int64 = { _ in int64 }
    let stringBlock: @convention(block) (AnyObject) -> NSString? = { _ in string.map { $0 as NSString } }
    let uint64Block: @convention(block) (AnyObject) -> UInt64 = { _ in uint64 }
    add("argumentCategory", categoryBlock, "q@:")
    add("argumentDataValue", dataBlock, "@@:")
    add("argumentDoubleValue", doubleBlock, "d@:")
    add("argumentInt64Value", int64Block, "q@:")
    add("argumentStringValue", stringBlock, "@@:")
    add("argumentUInt64Value", uint64Block, "Q@:")
    objc_registerClassPair(cls)
    return (cls as AnyObject).perform(NSSelectorFromString("new")).takeRetainedValue() as! OSLogMessageComponent
}

let bytes = Data([0xde, 0xad, 0xbe, 0xef])
if case .data(let d) = component(category: 1, data: bytes).argument { check(d == bytes, "data carries the bytes") }
else { check(false, "data category gives .data") }
if case .double(let v) = component(category: 2, double: -2.5).argument { check(v == -2.5, "double carries the value") }
else { check(false, "double category gives .double") }
if case .signed(let v) = component(category: 3, int64: Int64.min).argument { check(v == Int64.min, "signed carries Int64.min") }
else { check(false, "int64 category gives .signed") }
if case .string(let s) = component(category: 4, string: "caf\u{e9}").argument { check(s == "caf\u{e9}", "string carries the text") }
else { check(false, "string category gives .string") }
if case .unsigned(let v) = component(category: 5, uint64: UInt64.max).argument { check(v == UInt64.max, "unsigned carries UInt64.max") }
else { check(false, "uint64 category gives .unsigned") }
if case .undefined = component(category: 0).argument { check(true, "undefined category gives .undefined") }
else { check(false, "undefined category gives .undefined") }
// A redacted (private) string, object or data argument reads back on macOS as category 0 with nil string and data
// values (Mac probe X121), so it is undefined.
if case .undefined = component(category: 0, data: nil, string: nil).argument { check(true, "redacted argument gives .undefined") }
else { check(false, "redacted argument gives .undefined") }
if case .undefined = component(category: 1, data: nil).argument { check(true, "data without a value gives .undefined") }
else { check(false, "data without a value gives .undefined") }
if case .undefined = component(category: 4, string: nil).argument { check(true, "string without a value gives .undefined") }
else { check(false, "string without a value gives .undefined") }
if case .undefined = component(category: 99).argument { check(true, "unknown category gives .undefined") }
else { check(false, "unknown category gives .undefined") }

print("SWIFTOVL-OSLOG-ARG-91a2", failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
