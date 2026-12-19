// Accelerate overlay: BNNS.Shape, BNNSScalar and BNNSNDArrayDescriptor.init(data:shape:). The Swift declarations
// follow the SDK's Accelerate.swiftinterface; the layout values and descriptor fields follow the public BNNS headers
// (bnns_constants.h, bnns_structures.h), with no text taken from them. Darling's BNNS.h lacks the descriptor and its
// enums, so overlays/Accelerate/shims declares them. A Shape's arguments become the descriptor's size[] values in order.
// Not included: Shape.init(_:dataLayout:stride:), ExpressibleByArrayLiteral, the rest of the BNNS and vDSP/vImage API.

@_exported import _DarlingBNNSShims
import Swift

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public enum BNNS {}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension BNNS {
  public enum Shape {
    case vector(_: Int, stride: Int = 0)
    case matrixColumnMajor(_: Int, _: Int, stride: (Int, Int) = (0, 0))
    case matrixRowMajor(_: Int, _: Int, stride: (Int, Int) = (0, 0))
    case matrixFirstMajor(_: Int, _: Int, stride: (Int, Int) = (0, 0))
    case matrixLastMajor(_: Int, _: Int, stride: (Int, Int) = (0, 0))
    case imageCHW(_: Int, _: Int, _: Int, stride: (Int, Int, Int) = (0, 0, 0))
    case tensor3DFirstMajor(_: Int, _: Int, _: Int, stride: (Int, Int, Int) = (0, 0, 0))
    case tensor3DLastMajor(_: Int, _: Int, _: Int, stride: (Int, Int, Int) = (0, 0, 0))
    @available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
    case tensor3DSNE(_: Int, _: Int, _: Int, stride: (Int, Int, Int) = (0, 0, 0))
    @available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
    case tensor3DNSE(_: Int, _: Int, _: Int, stride: (Int, Int, Int) = (0, 0, 0))
    case convolutionWeightsOIHW(_: Int, _: Int, _: Int, _: Int, stride: (Int, Int, Int, Int) = (0, 0, 0, 0))
    case tensor4DFirstMajor(_: Int, _: Int, _: Int, _: Int, stride: (Int, Int, Int, Int) = (0, 0, 0, 0))
    case tensor4DLastMajor(_: Int, _: Int, _: Int, _: Int, stride: (Int, Int, Int, Int) = (0, 0, 0, 0))
    case tensor5DFirstMajor(_: Int, _: Int, _: Int, _: Int, _: Int, stride: (Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0))
    case tensor5DLastMajor(_: Int, _: Int, _: Int, _: Int, _: Int, stride: (Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0))
    case tensor6DFirstMajor(_: Int, _: Int, _: Int, _: Int, _: Int, _: Int, stride: (Int, Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0, 0))
    case tensor6DLastMajor(_: Int, _: Int, _: Int, _: Int, _: Int, _: Int, stride: (Int, Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0, 0))
    case tensor7DFirstMajor(_: Int, _: Int, _: Int, _: Int, _: Int, _: Int, _: Int, stride: (Int, Int, Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0, 0, 0))
    case tensor7DLastMajor(_: Int, _: Int, _: Int, _: Int, _: Int, _: Int, _: Int, stride: (Int, Int, Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0, 0, 0))
    case tensor8DFirstMajor(_: Int, _: Int, _: Int, _: Int, _: Int, _: Int, _: Int, _: Int, stride: (Int, Int, Int, Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0, 0, 0, 0))
    case tensor8DLastMajor(_: Int, _: Int, _: Int, _: Int, _: Int, _: Int, _: Int, _: Int, stride: (Int, Int, Int, Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0, 0, 0, 0))

    // layout, the sizes and the strides of the case, in size[] order
    private var _parts: (layout: BNNSDataLayout, sizes: [Int], strides: [Int]) {
      switch self {
        case .vector(let a, let s): return (BNNSDataLayout(rawValue: 0x10000), [a], [s])
        case .matrixColumnMajor(let a, let b, let s): return (BNNSDataLayout(rawValue: 0x20001), [a, b], [s.0, s.1])
        case .matrixRowMajor(let a, let b, let s): return (BNNSDataLayout(rawValue: 0x20000), [a, b], [s.0, s.1])
        case .matrixFirstMajor(let a, let b, let s): return (BNNSDataLayout(rawValue: 0x28001), [a, b], [s.0, s.1])
        case .matrixLastMajor(let a, let b, let s): return (BNNSDataLayout(rawValue: 0x28000), [a, b], [s.0, s.1])
        case .imageCHW(let a, let b, let c, let s): return (BNNSDataLayout(rawValue: 0x30000), [a, b, c], [s.0, s.1, s.2])
        case .tensor3DFirstMajor(let a, let b, let c, let s): return (BNNSDataLayout(rawValue: 0x38001), [a, b, c], [s.0, s.1, s.2])
        case .tensor3DLastMajor(let a, let b, let c, let s): return (BNNSDataLayout(rawValue: 0x38000), [a, b, c], [s.0, s.1, s.2])
        case .tensor3DSNE(let a, let b, let c, let s): return (BNNSDataLayout(rawValue: 0x30001), [a, b, c], [s.0, s.1, s.2])
        case .tensor3DNSE(let a, let b, let c, let s): return (BNNSDataLayout(rawValue: 0x30002), [a, b, c], [s.0, s.1, s.2])
        case .convolutionWeightsOIHW(let a, let b, let c, let d, let s): return (BNNSDataLayout(rawValue: 0x40000), [a, b, c, d], [s.0, s.1, s.2, s.3])
        case .tensor4DFirstMajor(let a, let b, let c, let d, let s): return (BNNSDataLayout(rawValue: 0x48001), [a, b, c, d], [s.0, s.1, s.2, s.3])
        case .tensor4DLastMajor(let a, let b, let c, let d, let s): return (BNNSDataLayout(rawValue: 0x48000), [a, b, c, d], [s.0, s.1, s.2, s.3])
        case .tensor5DFirstMajor(let a, let b, let c, let d, let e, let s): return (BNNSDataLayout(rawValue: 0x58001), [a, b, c, d, e], [s.0, s.1, s.2, s.3, s.4])
        case .tensor5DLastMajor(let a, let b, let c, let d, let e, let s): return (BNNSDataLayout(rawValue: 0x58000), [a, b, c, d, e], [s.0, s.1, s.2, s.3, s.4])
        case .tensor6DFirstMajor(let a, let b, let c, let d, let e, let f, let s): return (BNNSDataLayout(rawValue: 0x68001), [a, b, c, d, e, f], [s.0, s.1, s.2, s.3, s.4, s.5])
        case .tensor6DLastMajor(let a, let b, let c, let d, let e, let f, let s): return (BNNSDataLayout(rawValue: 0x68000), [a, b, c, d, e, f], [s.0, s.1, s.2, s.3, s.4, s.5])
        case .tensor7DFirstMajor(let a, let b, let c, let d, let e, let f, let g, let s): return (BNNSDataLayout(rawValue: 0x78001), [a, b, c, d, e, f, g], [s.0, s.1, s.2, s.3, s.4, s.5, s.6])
        case .tensor7DLastMajor(let a, let b, let c, let d, let e, let f, let g, let s): return (BNNSDataLayout(rawValue: 0x78000), [a, b, c, d, e, f, g], [s.0, s.1, s.2, s.3, s.4, s.5, s.6])
        case .tensor8DFirstMajor(let a, let b, let c, let d, let e, let f, let g, let h, let s): return (BNNSDataLayout(rawValue: 0x88001), [a, b, c, d, e, f, g, h], [s.0, s.1, s.2, s.3, s.4, s.5, s.6, s.7])
        case .tensor8DLastMajor(let a, let b, let c, let d, let e, let f, let g, let h, let s): return (BNNSDataLayout(rawValue: 0x88000), [a, b, c, d, e, f, g, h], [s.0, s.1, s.2, s.3, s.4, s.5, s.6, s.7])
      }
    }

    public var rank: Int { return _parts.sizes.count }

    public var size: (Int, Int, Int, Int, Int, Int, Int, Int) { return Shape._tuple8(_parts.sizes) }

    public var stride: (Int, Int, Int, Int, Int, Int, Int, Int) { return Shape._tuple8(_parts.strides) }

    /// Number of elements a batch item spans. Observed on macOS 26.7.3 (shapes and strides of rank 1 to 3, with and without
    /// strides): the product of the sizes times the product of the strides that are not 0, so a stride of 0 stands for the
    /// contiguous default and `matrixRowMajor(3, 2, stride: (1, 8))` spans 48. Test: tests/accelerate_bnns_shape.swift
    public var batchStride: Int {
      var span = 1
      for size in _parts.sizes { span *= size }
      for stride in _parts.strides where stride != 0 { span *= stride }
      return span
    }

    public var layout: BNNSDataLayout { return _parts.layout }

    private static func _tuple8(_ v: [Int]) -> (Int, Int, Int, Int, Int, Int, Int, Int) {
      let p = v + [Int](repeating: 0, count: 8 - v.count)
      return (p[0], p[1], p[2], p[3], p[4], p[5], p[6], p[7])
    }
  }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public protocol BNNSScalar {
  static var bnnsDataType: BNNSDataType { get }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension Float: BNNSScalar {
  public static var bnnsDataType: BNNSDataType { return BNNSDataType(rawValue: 0x10020) }
}

#if arch(arm64)
@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension Float16: BNNSScalar {
  public static var bnnsDataType: BNNSDataType { return BNNSDataType(rawValue: 0x10010) }
}
#endif

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension Int8: BNNSScalar {
  public static var bnnsDataType: BNNSDataType { return BNNSDataType(rawValue: 0x20008) }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension Int16: BNNSScalar {
  public static var bnnsDataType: BNNSDataType { return BNNSDataType(rawValue: 0x20010) }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension Int32: BNNSScalar {
  public static var bnnsDataType: BNNSDataType { return BNNSDataType(rawValue: 0x20020) }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension UInt8: BNNSScalar {
  public static var bnnsDataType: BNNSDataType { return BNNSDataType(rawValue: 0x40008) }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension UInt16: BNNSScalar {
  public static var bnnsDataType: BNNSDataType { return BNNSDataType(rawValue: 0x40010) }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension UInt32: BNNSScalar {
  public static var bnnsDataType: BNNSDataType { return BNNSDataType(rawValue: 0x40020) }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension Bool: BNNSScalar {
  public static var bnnsDataType: BNNSDataType { return BNNSDataType(rawValue: 0x100008) }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension Int64: BNNSScalar {
  public static var bnnsDataType: BNNSDataType { return BNNSDataType(rawValue: 0x20040) }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension UInt64: BNNSScalar {
  public static var bnnsDataType: BNNSDataType { return BNNSDataType(rawValue: 0x40040) }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension BNNSNDArrayDescriptor {
  /// Describes `data` as an array of `shape`; nil when `data` has no storage or fewer elements than the shape spans.
  public init?<T>(data: UnsafeMutableBufferPointer<T>, shape: BNNS.Shape) where T: BNNSScalar {
    guard let base = data.baseAddress, data.count >= shape.batchStride else { return nil }
    let sizes = shape.size, strides = shape.stride
    self.init(flags: BNNSNDArrayFlags(rawValue: 0), layout: shape.layout,
              size: (sizes.0, sizes.1, sizes.2, sizes.3, sizes.4, sizes.5, sizes.6, sizes.7),
              stride: (strides.0, strides.1, strides.2, strides.3, strides.4, strides.5, strides.6, strides.7),
              data: UnsafeMutableRawPointer(base), data_type: T.bnnsDataType, table_data: nil,
              table_data_type: BNNSDataType(rawValue: 0), data_scale: 1, data_bias: 0)
  }
}
