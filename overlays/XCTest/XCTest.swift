//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2014 - 2017 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//
//===----------------------------------------------------------------------===//
@_exported import XCTest // Clang module
import Foundation
@_implementationOnly import _SwiftXCTestOverlayShims

// --- XCTest API Swiftification ---

extension XCTContext {
  /// Create and run a new activity with provided name and block.
  public class func runActivity<Result>(named name: String, block: (XCTActivity) throws -> Result) rethrows -> Result {
    let context = _XCTContextCurrent()
    if _XCTContextShouldStartActivity(context, XCTActivityTypeUserCreated) {
      return try autoreleasepool {
        let activity = _XCTContextWillStartActivity(context, name, XCTActivityTypeUserCreated)
        defer { _XCTContextDidFinishActivity(context, activity) }
        return try block(activity)
      }
    } else {
      fatalError("XCTContext.runActivity(named:block:) failed because activities are disallowed in the current configuration.")
    }
  }
}

#if os(macOS)
@available(swift 4.0)
@available(macOS 10.11, *)
extension XCUIElement {
  /// Types a single key from the XCUIKeyboardKey enumeration with the specified modifier flags.
  @nonobjc public func typeKey(_ key: XCUIKeyboardKey, modifierFlags: XCUIElement.KeyModifierFlags) {
    typeKey(key.rawValue, modifierFlags: modifierFlags)
  }
}
#endif

// --- Failure Formatting ---

enum _XCTAssertionType {
  case fail
  case `nil`
  case notNil
  case `true`
  case `false`
  case equal
  case notEqual
  case equalWithAccuracy
  case notEqualWithAccuracy
  case greaterThan
  case greaterThanOrEqual
  case lessThan
  case lessThanOrEqual
  case noThrow

  var name: String? {
    switch self {
    case .equal, .equalWithAccuracy: return "XCTAssertEqual"
    case .greaterThan: return "XCTAssertGreaterThan"
    case .greaterThanOrEqual: return "XCTAssertGreaterThanOrEqual"
    case .lessThan: return "XCTAssertLessThan"
    case .lessThanOrEqual: return "XCTAssertLessThanOrEqual"
    case .notEqual, .notEqualWithAccuracy: return "XCTAssertNotEqual"
    case .`nil`: return "XCTAssertNil"
    case .notNil: return "XCTAssertNotNil"
    case .`true`: return "XCTAssertTrue"
    case .`false`: return "XCTAssertFalse"
    case .noThrow: return "XCTAssertNoThrow"
    case .fail: return nil
    }
  }
}

/// Register the failure, expected or unexpected, of the current test case.
func _XCTRegisterFailure(_ expected: Bool, _ condition: String, _ message: @autoclosure () -> String, _ file: StaticString, _ line: UInt) {
  let test = _XCTCurrentTestCase()
  _XCTPreformattedFailureHandler(test, expected, file.description, Int(line), condition, message())
}

/// Produce a failure description for the given assertion type.
/// Format strings follow swift-corelibs-xctest XCTAssert.swift (Apache-2.0).
func _XCTFailureDescription(_ assertionType: _XCTAssertionType, _ formatIndex: Int, _ expressionStrings: CVarArg...) -> String {
  let format: String
  switch formatIndex {
  case 0:
    switch assertionType {
    case .fail: return "failed"
    case .`nil`: format = "XCTAssertNil failed: \"%@\""
    case .notNil: return "XCTAssertNotNil failed"
    case .`true`: return "XCTAssertTrue failed"
    case .`false`: return "XCTAssertFalse failed"
    case .equal: format = "XCTAssertEqual failed: (\"%@\") is not equal to (\"%@\")"
    case .notEqual: format = "XCTAssertNotEqual failed: (\"%@\") is equal to (\"%@\")"
    case .equalWithAccuracy: format = "XCTAssertEqual failed: (\"%@\") is not equal to (\"%@\") +/- (\"%@\")"
    case .notEqualWithAccuracy: format = "XCTAssertNotEqual failed: (\"%@\") is equal to (\"%@\") +/- (\"%@\")"
    case .greaterThan: format = "XCTAssertGreaterThan failed: (\"%@\") is not greater than (\"%@\")"
    case .greaterThanOrEqual: format = "XCTAssertGreaterThanOrEqual failed: (\"%@\") is less than (\"%@\")"
    case .lessThan: format = "XCTAssertLessThan failed: (\"%@\") is not less than (\"%@\")"
    case .lessThanOrEqual: format = "XCTAssertLessThanOrEqual failed: (\"%@\") is greater than (\"%@\")"
    case .noThrow: return "XCTAssertNoThrow failed"
    }
  case 1:
    format = assertionType.name.map { "\($0) failed: throwing \"%@\"" } ?? "failed: throwing \"%@\""
  case 2:
    return assertionType.name.map { "\($0) failed: throwing an unknown exception" } ?? "failed: throwing an unknown exception"
  default:
    return assertionType.name.map { "\($0) failed" } ?? "failed"
  }
  return String(format: format, arguments: expressionStrings)
}

// --- Exception Support ---

enum _XCTThrowableBlockResult {
  case success
  case failedWithError(error: Error)
  case failedWithException(className: String, name: String, reason: String)
  case failedWithUnknownException
}

func _XCTRunThrowableBlock(_ block: () throws -> Void) -> _XCTThrowableBlockResult {
  var blockErrorOptional: Error?
  let exceptionResult = _XCTRunThrowableBlockBridge({
    do {
      try block()
    } catch {
      blockErrorOptional = error
    }
  })

  if let blockError = blockErrorOptional {
    return .failedWithError(error: blockError)
  } else if let exceptionResult = exceptionResult {
    if exceptionResult["type"] == "objc" {
      return .failedWithException(
        className: exceptionResult["className"] ?? "",
        name: exceptionResult["name"] ?? "",
        reason: exceptionResult["reason"] ?? "")
    } else {
      return .failedWithUnknownException
    }
  } else {
    return .success
  }
}

public func XCTFail(_ message: String = "", file: StaticString = #file, line: UInt = #line) {
  _XCTRegisterFailure(true, _XCTFailureDescription(.fail, 0, "" as NSString), message, file, line)
}
