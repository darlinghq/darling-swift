//===----------------------------------------------------------*- swift -*-===//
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
// simd.h overlays for Swift
//===----------------------------------------------------------------------===//

import Swift
import Darwin
@_exported import simd

public extension SIMD {
  @available(swift, deprecated:5, renamed: "init(repeating:)")
  @_transparent
  init(_ scalar: Scalar) { self.init(repeating: scalar) }
}

internal extension SIMD2 {
  @inlinable
  var _descriptionAsArray: String { return "[\(x), \(y)]" }
}

internal extension SIMD3 {
  @inlinable
  var _descriptionAsArray: String { return "[\(x), \(y), \(z)]" }
}

internal extension SIMD4 {
  @inlinable
  var _descriptionAsArray: String { return "[\(x), \(y), \(z), \(w)]" }
}

public extension SIMD where Scalar : FixedWidthInteger {
  @available(swift, deprecated:5, message: "use 0 &- rhs")
  @_transparent
  static prefix func -(rhs: Self) -> Self { return 0 &- rhs }
}
