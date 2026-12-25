# CloudKit overlay

`CloudKit` is the 13 `.swift` files of `stdlib/public/Darwin/CloudKit` at the tag `swift-5.2.2-RELEASE` (Apache License 2.0 with Runtime
Library Exception; the file headers are kept). It is built only when the main repository lists `CloudKit` in
`DARLING_SWIFT_SDK_OVERLAYS` and the CoreLocation overlay is a target; without the latter the configuration warns and
keeps the prebuilt. It compiles against Darling's CloudKit headers, which declare the C types under the names 5.2.2
uses (`CKShare_Participant_Role` and the others, by `NS_SWIFT_NAME`), so none needs renaming. The edits, each marked
`Darling:` in the source, are all inside bodies and leave the exported names as the declarations give them:

| File | Edit | Reason |
|---|---|---|
| `CKRecordValue.swift`, `fromObjcRecordValue` of `Int`, `UInt`, `Int8`, `UInt8`, `Int16`, `UInt16`, `Int32`, `UInt32`, `Int64`, `UInt64` | `intValue`, `uintValue`, `int8Value`, ... `uint64Value` become `integerValue`, `unsignedIntegerValue`, `charValue`, `unsignedCharValue`, `shortValue`, `unsignedShortValue`, `intValue`, `unsignedIntValue`, `longLongValue`, `unsignedLongLongValue` | Darling's Foundation does not give `NSNumber` the sized Swift accessors, and its `intValue` is `Int32` |
| `CKRecordValue.swift`, `NSNumber.swiftNativeValue()` | `int64Value` becomes `longLongValue` | the same |
| `CKRecordValue.swift`, `Array.objcRecordValue()` | `NSMutableArray()` is force unwrapped | Darling's `init` imports as optional |
| `TypealiasStrings.swift`, the getters of `modifySubscriptionsCompletionBlock` and `fetchSubscriptionCompletionBlock` | the stored block is wrapped in one that converts the error to `NSError?` | Darling's headers declare these blocks with a parameter that imports as `NSError?`, not `Error?` |

A getter of one of the two completion blocks therefore returns a new closure each time.
`../tests/cloudkit.swift` covers record values of every number type, the `CKError` accessors, identifiers and the two
blocks, without a server or an account. `../tests/cloudkit.exports` lists the exports for `../tests/exact_exports.py`.
