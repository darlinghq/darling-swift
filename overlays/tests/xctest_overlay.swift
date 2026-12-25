// SPDX-License-Identifier: Apache-2.0
// Smoke tests for the source-built libswiftXCTest overlay.

import CoreGraphics
import Foundation
import XCTest

private enum SmokeError: Error {
  case expected
}

private func throwSmokeError() throws -> Int {
  throw SmokeError.expected
}

private func raiseTestException() -> Int {
  NSException(
    name: NSExceptionName("DarlingTestException"),
    reason: "boom-objc-reason",
    userInfo: nil
  ).raise()
  return 0
}

class SmokeTestCase: XCTestCase {
  func testPassingAssertions() {
    XCTAssertNil(nil as Int?)
    XCTAssertNotNil(42 as Int?)
    XCTAssert(true)
    XCTAssertTrue(1 + 1 == 2)
    XCTAssertFalse(false)
    XCTAssertEqual(1, 1)
    XCTAssertEqual("abc", "abc")
    XCTAssertNotEqual(1, 2)
    XCTAssertThrowsError(try throwSmokeError()) { error in
      XCTAssertTrue(error is SmokeError)
    }
    XCTAssertNoThrow(1 + 2)
    XCTAssertEqual(1.0, 1.005, accuracy: 0.01)
    XCTAssertEqual(Float(1.0), Float(1.005), accuracy: Float(0.01))
    XCTAssertEqual(CGFloat(1.0), CGFloat(1.005), accuracy: CGFloat(0.01))
    XCTAssertEqualWithAccuracy(1.0, 1.005, accuracy: 0.01)
    XCTAssertNotEqual(1.0, 2.0, accuracy: 0.01)
    XCTAssertNotEqual(Float(1.0), Float(2.0), accuracy: Float(0.01))
    XCTAssertNotEqual(CGFloat(1.0), CGFloat(2.0), accuracy: CGFloat(0.01))
    XCTAssertNotEqualWithAccuracy(1.0, 2.0, 0.01)
    XCTAssertGreaterThan(2, 1)
    XCTAssertGreaterThanOrEqual(2, 2)
    XCTAssertLessThan(1, 2)
    XCTAssertLessThanOrEqual(2, 2)
  }

  func runContextActivityWhenEnabled() -> Int {
    return XCTContext.runActivity(named: "smoke-activity") { activity in
      return activity.name.isEmpty ? 0 : 1
    }
  }
}

class FailureTestCase: XCTestCase {
  func testControlledFailures() {
    XCTFail("controlled-fail")
    XCTAssertEqual(1, 2)
    XCTAssertTrue(false)
    XCTAssertNoThrow(raiseTestException())
  }
}
