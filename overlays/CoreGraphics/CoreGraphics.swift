// Darling's CoreGraphics (Cocotron) has no Clang module of its own: its C types and CGFloat come through
// CoreFoundation and Foundation. This module exists so the Clang importer can map C `CGFloat` to
// `CoreGraphics.CGFloat` (defined in the CoreFoundation overlay), and so arm64 binaries that autolink
// libswiftCoreGraphics find a slice.
// Re-export the CoreGraphics Clang module. Without this, a Swift module named CoreGraphics
// shadows the Clang module of the same name and every C type behind it becomes unreachable from
// Swift, even though Darling's headers declare them all.
@_exported import CoreGraphics
@_exported import CoreFoundation

// The CGContext methods below are from release/5.2 stdlib/public/Darwin/CoreGraphics/CoreGraphics.swift
// (Copyright (c) 2014 - 2017 Apple Inc. and the Swift project authors, Apache License v2.0 with Runtime Library
// Exception), calling the C functions directly because Darling's headers have no Swift names for them.
extension CGContext {
  // Written like addLine(to:) over CGContextMoveToPoint (the public CGContext.move(to:), which begins a new subpath).
  public func move(to point: CGPoint) {
    CGContextMoveToPoint(self, point.x, point.y)
  }

  public func addLine(to point: CGPoint) {
    CGContextAddLineToPoint(self, point.x, point.y)
  }

  public func addArc(center: CGPoint, radius: CGFloat, startAngle: CGFloat,
   endAngle: CGFloat, clockwise: Bool) {
    CGContextAddArc(self, center.x, center.y, radius, startAngle, endAngle, clockwise)
  }
}

// CGRect.applying, CGPoint.applying, CGSize.applying, CGImage.width and CGImage.height are
// Clang-importer renames of C functions on macOS, driven by the SDK's CoreGraphics.apinotes
// (CGRectApplyAffineTransform becomes CGRect.applying(_:), CGImageGetWidth becomes
// getter:CGImage.width(self:)). Darling's SDK ships no such file, so they are written here over
// the same C functions, the way the CGContext methods above are. There is no Swift source for
// them in swiftlang/swift: the Darwin overlay never declared them either.
extension CGRect {
  public func applying(_ t: CGAffineTransform) -> CGRect {
    return CGRectApplyAffineTransform(self, t)
  }
}

extension CGPoint {
  public func applying(_ t: CGAffineTransform) -> CGPoint {
    return __CGPointApplyAffineTransform(self, t)
  }
}

extension CGSize {
  public func applying(_ t: CGAffineTransform) -> CGSize {
    return __CGSizeApplyAffineTransform(self, t)
  }
}

extension CGImage {
  public var width: Int { return CGImageGetWidth(self) }
  public var height: Int { return CGImageGetHeight(self) }
}

// Everything below is a Clang-importer rename on macOS, driven by the SDK's CoreGraphics.apinotes
// (CGImageGetColorSpace becomes getter:CGImage.colorSpace(self:), CGContextScaleCTM becomes
// CGContext.scaleBy(x:y:), kCGColorSpaceSRGB becomes CGColorSpace.sRGB, and so on). Darling's SDK
// ships no apinotes file, so each one is written here over the C function or constant that Darling's
// headers declare, the same way CGImage.width and CGRect.applying are written above. swiftlang/swift
// has no Swift source for any of them.

extension CGImage {
  public var colorSpace: CGColorSpace? { return CGImageGetColorSpace(self) }
  public var bitsPerComponent: Int { return CGImageGetBitsPerComponent(self) }
  public var bitsPerPixel: Int { return CGImageGetBitsPerPixel(self) }
  public var bytesPerRow: Int { return CGImageGetBytesPerRow(self) }
  public var bitmapInfo: CGBitmapInfo { return CGImageGetBitmapInfo(self) }
  public var alphaInfo: CGImageAlphaInfo { return CGImageGetAlphaInfo(self) }
  public var renderingIntent: CGColorRenderingIntent { return CGImageGetRenderingIntent(self) }
  public var shouldInterpolate: Bool { return CGImageGetShouldInterpolate(self) }
}

extension CGContext {
  public var ctm: CGAffineTransform { return CGContextGetCTM(self) }

  public func scaleBy(x sx: CGFloat, y sy: CGFloat) {
    CGContextScaleCTM(self, sx, sy)
  }

  public func translateBy(x tx: CGFloat, y ty: CGFloat) {
    CGContextTranslateCTM(self, tx, ty)
  }

  public func rotate(by angle: CGFloat) {
    CGContextRotateCTM(self, angle)
  }

  public func concatenate(_ transform: CGAffineTransform) {
    CGContextConcatCTM(self, transform)
  }

  public func draw(_ image: CGImage, in rect: CGRect) {
    CGContextDrawImage(self, rect, image)
  }

  public func draw(_ image: CGImage, in rect: CGRect, byTiling: Bool = false) {
    if byTiling {
      CGContextDrawTiledImage(self, rect, image)
    } else {
      CGContextDrawImage(self, rect, image)
    }
  }

  // CGBitmapContextCreateImage, which Apple's apinotes renames onto CGContext rather than onto a
  // bitmap-context type: CGBitmapContext is not a separate type in C. Darling's CGBitmapContext.h is
  // outside a CF_IMPLICIT_BRIDGING region, so the importer hands back an Unmanaged; the C function
  // follows the Create rule and returns +1, so the reference is taken retained.
  public func makeImage() -> CGImage? {
    return CGBitmapContextCreateImage(self)?.takeRetainedValue()
  }
}

extension CGColor {
  public static var white: CGColor { return CGColorGetConstantColor(kCGColorWhite)! }
  public static var black: CGColor { return CGColorGetConstantColor(kCGColorBlack)! }
  public static var clear: CGColor { return CGColorGetConstantColor(kCGColorClear)! }

  public var alpha: CGFloat { return CGColorGetAlpha(self) }

  public var colorSpace: CGColorSpace? { return CGColorGetColorSpace(self) }

  public var numberOfComponents: Int { return CGColorGetNumberOfComponents(self) }

  // Body from swiftlang/swift release/5.4, stdlib/public/Darwin/CoreGraphics/CoreGraphics.swift,
  // with __unsafeComponents (the apinotes name for CGColorGetComponents) spelled as the C function.
  public var components: [CGFloat]? {
    guard let pointer = CGColorGetComponents(self) else { return nil }
    let buffer = UnsafeBufferPointer(start: pointer, count: self.numberOfComponents)
    return Array(buffer)
  }

  public func copy(alpha: CGFloat) -> CGColor? {
    return CGColorCreateCopyWithAlpha(self, alpha)
  }
}

extension CGColorSpace {
  public var model: CGColorSpaceModel { return CGColorSpaceGetModel(self) }

  public static var sRGB: CFString { return kCGColorSpaceSRGB }
  public static var displayP3: CFString { return kCGColorSpaceDisplayP3 }
  public static var linearSRGB: CFString { return kCGColorSpaceLinearSRGB }
  public static var extendedSRGB: CFString { return kCGColorSpaceExtendedSRGB }
  public static var extendedLinearSRGB: CFString { return kCGColorSpaceExtendedLinearSRGB }
}

extension CGPath {
  public var isEmpty: Bool { return CGPathIsEmpty(self) }

  public var boundingBoxOfPath: CGRect { return CGPathGetPathBoundingBox(self) }

  public var boundingBox: CGRect { return CGPathGetBoundingBox(self) }

  public func copy() -> CGPath? { return CGPathCreateCopy(self) }

  public func mutableCopy() -> CGMutablePath? { return CGPathCreateMutableCopy(self) }

  // swift release/5.4 CoreGraphics.swift, lines 599 and 607: the C functions return NULL only for input
  // that these signatures cannot express, so the result is not optional.
  public func copy(dashingWithPhase phase: CGFloat, lengths: [CGFloat],
                   transform: CGAffineTransform = .identity) -> CGPath {
    return withUnsafePointer(to: transform) {
      CGPathCreateCopyByDashingPath(self, $0, phase, lengths, lengths.count)!
    }
  }

  public func copy(strokingWithWidth lineWidth: CGFloat, lineCap: CGLineCap, lineJoin: CGLineJoin,
                   miterLimit: CGFloat, transform: CGAffineTransform = .identity) -> CGPath {
    return withUnsafePointer(to: transform) {
      CGPathCreateCopyByStrokingPath(self, $0, lineWidth, lineCap, lineJoin, miterLimit)!
    }
  }
}

// Apple spells these with a defaulted `transform:` argument, which a C swift_name cannot express.
// Written over the C entry points, which take the transform by pointer.
extension CGMutablePath {
  public func move(to point: CGPoint, transform: CGAffineTransform = .identity) {
    withUnsafePointer(to: transform) { CGPathMoveToPoint(self, $0, point.x, point.y) }
  }

  public func addLine(to point: CGPoint, transform: CGAffineTransform = .identity) {
    withUnsafePointer(to: transform) { CGPathAddLineToPoint(self, $0, point.x, point.y) }
  }

  public func addPath(_ path: CGPath, transform: CGAffineTransform = .identity) {
    withUnsafePointer(to: transform) { CGPathAddPath(self, $0, path) }
  }

  public func addQuadCurve(to end: CGPoint, control: CGPoint, transform: CGAffineTransform = .identity) {
    withUnsafePointer(to: transform) {
      CGPathAddQuadCurveToPoint(self, $0, control.x, control.y, end.x, end.y)
    }
  }

  public func addCurve(to end: CGPoint, control1: CGPoint, control2: CGPoint,
                       transform: CGAffineTransform = .identity) {
    withUnsafePointer(to: transform) {
      CGPathAddCurveToPoint(self, $0, control1.x, control1.y, control2.x, control2.y, end.x, end.y)
    }
  }

  public func addRect(_ rect: CGRect, transform: CGAffineTransform = .identity) {
    withUnsafePointer(to: transform) { CGPathAddRect(self, $0, rect) }
  }

  public func addRoundedRect(in rect: CGRect, cornerWidth: CGFloat, cornerHeight: CGFloat,
                             transform: CGAffineTransform = .identity) {
    withUnsafePointer(to: transform) { CGPathAddRoundedRect(self, $0, rect, cornerWidth, cornerHeight) }
  }

  public func addRects(_ rects: [CGRect], transform: CGAffineTransform = .identity) {
    guard !rects.isEmpty else { return }
    withUnsafePointer(to: transform) { t in
      rects.withUnsafeBufferPointer { CGPathAddRects(self, t, $0.baseAddress!, $0.count) }
    }
  }

  public func addLines(between points: [CGPoint], transform: CGAffineTransform = .identity) {
    guard !points.isEmpty else { return }
    withUnsafePointer(to: transform) { t in
      points.withUnsafeBufferPointer { CGPathAddLines(self, t, $0.baseAddress!, $0.count) }
    }
  }

  public func addEllipse(in rect: CGRect, transform: CGAffineTransform = .identity) {
    withUnsafePointer(to: transform) { CGPathAddEllipseInRect(self, $0, rect) }
  }
}

// More of the CoreGraphics Swift API that applications bind, from the public CoreGraphics documentation: the
// fill-rule overloads, and the path and context members whose C functions take a transform pointer, a count or a
// pair of coordinates. Each is a thin wrapper over the C function it documents. CGPathFillRule is in CGPathBoolean.swift.
extension CGContext {
  // swift release/5.4 CoreGraphics.swift, line 186: strokes each consecutive pair of points as one segment.
  public func strokeLineSegments(between points: [CGPoint]) {
    CGContextStrokeLineSegments(self, points, UInt32(points.count))
  }

  public func setLineDash(phase: CGFloat, lengths: [CGFloat]) {
    CGContextSetLineDash(self, phase, lengths, UInt32(lengths.count))
  }

  public var textPosition: CGPoint {
    get { return CGContextGetTextPosition(self) }
    set { CGContextSetTextPosition(self, newValue.x, newValue.y) }
  }

  public func clip(using rule: CGPathFillRule = .winding) {
    switch rule {
    case .winding: CGContextClip(self)
    case .evenOdd: CGContextEOClip(self)
    }
  }

  public func fill(_ rects: [CGRect]) {
    CGContextFillRects(self, rects, numericCast(rects.count))
  }

  public func addArc(tangent1End: CGPoint, tangent2End: CGPoint, radius: CGFloat) {
    CGContextAddArcToPoint(self, tangent1End.x, tangent1End.y, tangent2End.x, tangent2End.y, radius)
  }

  public func fillPath(using rule: CGPathFillRule = .winding) {
    switch rule {
    case .winding: CGContextFillPath(self)
    case .evenOdd: CGContextEOFillPath(self)
    }
  }

  public func addCurve(to end: CGPoint, control1: CGPoint, control2: CGPoint) {
    CGContextAddCurveToPoint(self, control1.x, control1.y, control2.x, control2.y, end.x, end.y)
  }

  public func addLines(between points: [CGPoint]) {
    guard !points.isEmpty else { return }
    CGContextAddLines(self, points, UInt32(points.count))
  }
}

extension CGPath {
  public func contains(_ point: CGPoint, using rule: CGPathFillRule = .winding,
                       transform: CGAffineTransform = .identity) -> Bool {
    return withUnsafePointer(to: transform) {
      CGPathContainsPoint(self, $0, point, rule == .evenOdd)
    }
  }

  // Apple's signature returns a non-optional path; the C function returns nil only for a non-finite phase or length.
  public func copy(dashingWithPhase phase: CGFloat, lengths: [CGFloat],
                   transform: CGAffineTransform = .identity) -> CGPath {
    let dashed = withUnsafePointer(to: transform) {
      CGPathCreateCopyByDashingPath(self, $0, phase, lengths, lengths.count)
    }
    guard let result = dashed else {
      fatalError("CGPath.copy(dashingWithPhase:lengths:transform:): the phase and lengths must be finite")
    }
    return result
  }
}

extension CGMutablePath {
  public func addRelativeArc(center: CGPoint, radius: CGFloat, startAngle: CGFloat, delta: CGFloat,
                             transform: CGAffineTransform = .identity) {
    withUnsafePointer(to: transform) {
      CGPathAddRelativeArc(self, $0, center.x, center.y, radius, startAngle, delta)
    }
  }

  public func addArc(center: CGPoint, radius: CGFloat, startAngle: CGFloat, endAngle: CGFloat,
                     clockwise: Bool, transform: CGAffineTransform = .identity) {
    withUnsafePointer(to: transform) {
      CGPathAddArc(self, $0, center.x, center.y, radius, startAngle, endAngle, clockwise)
    }
  }

  public func addArc(tangent1End: CGPoint, tangent2End: CGPoint, radius: CGFloat,
                     transform: CGAffineTransform = .identity) {
    withUnsafePointer(to: transform) {
      CGPathAddArcToPoint(self, $0, tangent1End.x, tangent1End.y, tangent2End.x, tangent2End.y, radius)
    }
  }
}

// `#colorLiteral(red:green:blue:alpha:)` reaches a CGColor through this protocol: the literal initializer is
// declared once on the protocol, over the protocol's own init(red:green:blue:alpha:), which CGColor satisfies with
// CGColor.init(red:green:blue:alpha:) (CGColorCreateGenericRGB, imported as an initializer by CoreGraphics.apinotes).
// The protocol and both conformances are from swiftlang/swift release/5.2, stdlib/public/Darwin/CoreGraphics/CoreGraphics.swift
// (Copyright (c) 2014 - 2017 Apple Inc. and the Swift project authors, Apache License v2.0 with Runtime Library Exception).
public protocol _CGColorInitTrampoline {
  init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat)
}

extension _CGColorInitTrampoline {
  public init(_colorLiteralRed red: Float, green: Float, blue: Float, alpha: Float) {
    self.init(red: CGFloat(red), green: CGFloat(green), blue: CGFloat(blue), alpha: CGFloat(alpha))
  }
}

extension CGColor : _CGColorInitTrampoline, _ExpressibleByColorLiteral {}
