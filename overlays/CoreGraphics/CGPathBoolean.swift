// CGPathFillRule and the CGPath boolean operations union(_:using:), intersection(_:using:) and
// subtracting(_:using:), whose Swift declarations Apple documents
// (developer.apple.com/documentation/coregraphics/cgpath/union(_:using:) and its two siblings:
// `func union(_ other: CGPath, using rule: CGPathFillRule = .winding) -> CGPath`).
//
// CGPathFillRule is the declaration in swiftlang/swift release/5.4, stdlib/public/Darwin/CoreGraphics/CoreGraphics.swift
// (`public enum CGPathFillRule: Int { case winding; case evenOdd }`; Copyright (c) 2014 - 2017 Apple Inc. and the
// Swift project authors; Apache License v2.0 with Runtime Library Exception), without its documentation comments.
// A real Mac confirms the raw type and values: Int, winding 0, evenOdd 1.
//
// Applications import all three methods. Each calls Darling's C function (CGPathCreateCopyByUnioningPath,
// CGPathCreateCopyByIntersectingPath, CGPathCreateCopyBySubtractingPath), which takes the fill rule as a Bool that is
// true for even-odd. The C function returns NULL for an argument it cannot process (a coordinate that is not
// finite, for one); the Swift method returns a non-optional path, so it traps with a message naming the operation.
// Darling's result consists of line segments (curves are flattened first), where macOS keeps them.

public enum CGPathFillRule : Int {
  case winding = 0
  case evenOdd = 1
}

extension CGPath {
  public func union(_ other: CGPath, using rule: CGPathFillRule = .winding) -> CGPath {
    guard let result = CGPathCreateCopyByUnioningPath(self, other, rule == .evenOdd) else {
      fatalError("CGPath.union(_:using:): the paths cannot be combined")
    }
    return result
  }

  public func intersection(_ other: CGPath, using rule: CGPathFillRule = .winding) -> CGPath {
    guard let result = CGPathCreateCopyByIntersectingPath(self, other, rule == .evenOdd) else {
      fatalError("CGPath.intersection(_:using:): the paths cannot be combined")
    }
    return result
  }

  public func subtracting(_ other: CGPath, using rule: CGPathFillRule = .winding) -> CGPath {
    guard let result = CGPathCreateCopyBySubtractingPath(self, other, rule == .evenOdd) else {
      fatalError("CGPath.subtracting(_:using:): the paths cannot be combined")
    }
    return result
  }
}

// The rest of the documented CGPath boolean operations, over the C functions of the same names. As above, the Swift
// methods return non-optional values, so a NULL from the C function traps with a message naming the operation.
extension CGPath {
  public func intersects(_ other: CGPath, using rule: CGPathFillRule = .winding) -> Bool {
    return CGPathIntersectsPath(self, other, rule == .evenOdd)
  }

  public func symmetricDifference(_ other: CGPath, using rule: CGPathFillRule = .winding) -> CGPath {
    guard let result = CGPathCreateCopyBySymmetricDifferenceOfPath(self, other, rule == .evenOdd) else {
      fatalError("CGPath.symmetricDifference(_:using:): the paths cannot be combined")
    }
    return result
  }

  public func lineSubtracting(_ other: CGPath, using rule: CGPathFillRule = .winding) -> CGPath {
    guard let result = CGPathCreateCopyOfLineBySubtractingPath(self, other, rule == .evenOdd) else {
      fatalError("CGPath.lineSubtracting(_:using:): the paths cannot be combined")
    }
    return result
  }

  public func lineIntersection(_ other: CGPath, using rule: CGPathFillRule = .winding) -> CGPath {
    guard let result = CGPathCreateCopyOfLineByIntersectingPath(self, other, rule == .evenOdd) else {
      fatalError("CGPath.lineIntersection(_:using:): the paths cannot be combined")
    }
    return result
  }

  public func normalized(using rule: CGPathFillRule = .winding) -> CGPath {
    guard let result = CGPathCreateCopyByNormalizing(self, rule == .evenOdd) else {
      fatalError("CGPath.normalized(using:): the path cannot be normalized")
    }
    return result
  }

  public func componentsSeparated(using rule: CGPathFillRule = .winding) -> [CGPath] {
    guard let components = CGPathCreateSeparateComponents(self, rule == .evenOdd) else {
      fatalError("CGPath.componentsSeparated(using:): the path cannot be separated")
    }
    return (0..<CFArrayGetCount(components)).map {
      unsafeBitCast(CFArrayGetValueAtIndex(components, $0), to: CGPath.self)
    }
  }
}

// developer.apple.com/documentation/coregraphics/cgpath/flattened(threshold:), over CGPathCreateCopyByFlattening, which
// returns NULL only for a path with a coordinate that is not finite, or without memory.
extension CGPath {
  @available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
  public func flattened(threshold: CGFloat) -> CGPath {
    guard let result = CGPathCreateCopyByFlattening(self, threshold) else {
      fatalError("CGPath.flattened(threshold:): the path cannot be flattened")
    }
    return result
  }
}
