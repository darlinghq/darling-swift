// Copyright (C) 2026 Lubos Dolezel
@_exported import Accelerate

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public enum BNNS {
    public enum Shape {
        case vector(_: Int, stride: Int = 0)
        case matrixColumnMajor(_: Int, _: Int, stride: (Int, Int) = (0, 0))
        case matrixRowMajor(_: Int, _: Int, stride: (Int, Int) = (0, 0))
        case matrixFirstMajor(_: Int, _: Int, stride: (Int, Int) = (0, 0))
        case matrixLastMajor(_: Int, _: Int, stride: (Int, Int) = (0, 0))
        case imageCHW(_: Int, _: Int, _: Int, stride: (Int, Int, Int) = (0, 0, 0))
        case tensor3DFirstMajor(_: Int, _: Int, _: Int, stride: (Int, Int, Int) = (0, 0, 0))
        case tensor3DLastMajor(_: Int, _: Int, _: Int, stride: (Int, Int, Int) = (0, 0, 0))
        case tensor3DSNE(_: Int, _: Int, _: Int, stride: (Int, Int, Int) = (0, 0, 0))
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

        private var dimensions: (layout: BNNSDataLayout, sizes: [Int], strides: [Int]) {
            switch self {
            case let .vector(d1, steps):
                return (BNNSDataLayoutVector, [d1], [steps])
            case let .matrixColumnMajor(d1, d2, steps):
                return (BNNSDataLayoutColumnMajorMatrix, [d1, d2], [steps.0, steps.1])
            case let .matrixRowMajor(d1, d2, steps):
                return (BNNSDataLayoutRowMajorMatrix, [d1, d2], [steps.0, steps.1])
            case let .matrixFirstMajor(d1, d2, steps):
                return (BNNSDataLayout2DFirstMajor, [d1, d2], [steps.0, steps.1])
            case let .matrixLastMajor(d1, d2, steps):
                return (BNNSDataLayout2DLastMajor, [d1, d2], [steps.0, steps.1])
            case let .imageCHW(d1, d2, d3, steps):
                return (BNNSDataLayoutImageCHW, [d1, d2, d3], [steps.0, steps.1, steps.2])
            case let .tensor3DFirstMajor(d1, d2, d3, steps):
                return (BNNSDataLayout3DFirstMajor, [d1, d2, d3], [steps.0, steps.1, steps.2])
            case let .tensor3DLastMajor(d1, d2, d3, steps):
                return (BNNSDataLayout3DLastMajor, [d1, d2, d3], [steps.0, steps.1, steps.2])
            case let .tensor3DSNE(d1, d2, d3, steps):
                return (BNNSDataLayoutSNE, [d1, d2, d3], [steps.0, steps.1, steps.2])
            case let .tensor3DNSE(d1, d2, d3, steps):
                return (BNNSDataLayoutNSE, [d1, d2, d3], [steps.0, steps.1, steps.2])
            case let .convolutionWeightsOIHW(d1, d2, d3, d4, steps):
                return (BNNSDataLayoutConvolutionWeightsOIHW, [d1, d2, d3, d4], [steps.0, steps.1, steps.2, steps.3])
            case let .tensor4DFirstMajor(d1, d2, d3, d4, steps):
                return (BNNSDataLayout4DFirstMajor, [d1, d2, d3, d4], [steps.0, steps.1, steps.2, steps.3])
            case let .tensor4DLastMajor(d1, d2, d3, d4, steps):
                return (BNNSDataLayout4DLastMajor, [d1, d2, d3, d4], [steps.0, steps.1, steps.2, steps.3])
            case let .tensor5DFirstMajor(d1, d2, d3, d4, d5, steps):
                return (BNNSDataLayout5DFirstMajor, [d1, d2, d3, d4, d5], [steps.0, steps.1, steps.2, steps.3, steps.4])
            case let .tensor5DLastMajor(d1, d2, d3, d4, d5, steps):
                return (BNNSDataLayout5DLastMajor, [d1, d2, d3, d4, d5], [steps.0, steps.1, steps.2, steps.3, steps.4])
            case let .tensor6DFirstMajor(d1, d2, d3, d4, d5, d6, steps):
                return (BNNSDataLayout6DFirstMajor, [d1, d2, d3, d4, d5, d6], [steps.0, steps.1, steps.2, steps.3, steps.4, steps.5])
            case let .tensor6DLastMajor(d1, d2, d3, d4, d5, d6, steps):
                return (BNNSDataLayout6DLastMajor, [d1, d2, d3, d4, d5, d6], [steps.0, steps.1, steps.2, steps.3, steps.4, steps.5])
            case let .tensor7DFirstMajor(d1, d2, d3, d4, d5, d6, d7, steps):
                return (BNNSDataLayout7DFirstMajor, [d1, d2, d3, d4, d5, d6, d7], [steps.0, steps.1, steps.2, steps.3, steps.4, steps.5, steps.6])
            case let .tensor7DLastMajor(d1, d2, d3, d4, d5, d6, d7, steps):
                return (BNNSDataLayout7DLastMajor, [d1, d2, d3, d4, d5, d6, d7], [steps.0, steps.1, steps.2, steps.3, steps.4, steps.5, steps.6])
            case let .tensor8DFirstMajor(d1, d2, d3, d4, d5, d6, d7, d8, steps):
                return (BNNSDataLayout8DFirstMajor, [d1, d2, d3, d4, d5, d6, d7, d8], [steps.0, steps.1, steps.2, steps.3, steps.4, steps.5, steps.6, steps.7])
            case let .tensor8DLastMajor(d1, d2, d3, d4, d5, d6, d7, d8, steps):
                return (BNNSDataLayout8DLastMajor, [d1, d2, d3, d4, d5, d6, d7, d8], [steps.0, steps.1, steps.2, steps.3, steps.4, steps.5, steps.6, steps.7])
            }
        }

        public var layout: BNNSDataLayout { dimensions.layout }

        public var rank: Int { dimensions.sizes.count }

        public var size: (Int, Int, Int, Int, Int, Int, Int, Int) { Self.padded(dimensions.sizes) }

        public var stride: (Int, Int, Int, Int, Int, Int, Int, Int) { Self.padded(dimensions.strides) }

        public var batchStride: Int {
            let shape = dimensions
            var count = 1
            for factor in shape.sizes + shape.strides where factor != 0 {
                let (product, overflow) = count.multipliedReportingOverflow(by: factor)
                guard !overflow, factor >= 0 else { return 0 }
                count = product
            }
            return count
        }

        private static func padded(_ values: [Int]) -> (Int, Int, Int, Int, Int, Int, Int, Int) {
            let padded = values + Array(repeating: 0, count: 8 - values.count)
            return (padded[0], padded[1], padded[2], padded[3], padded[4], padded[5], padded[6], padded[7])
        }
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
public protocol BNNSScalar {
    static var bnnsDataType: BNNSDataType { get }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension Float: BNNSScalar {
    public static var bnnsDataType: BNNSDataType { BNNSDataTypeFloat32 }
}

#if !os(macOS) || arch(arm64)
@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension Float16: BNNSScalar {
    public static var bnnsDataType: BNNSDataType { BNNSDataTypeFloat16 }
}

#endif

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension Int8: BNNSScalar {
    public static var bnnsDataType: BNNSDataType { BNNSDataTypeInt8 }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension Int16: BNNSScalar {
    public static var bnnsDataType: BNNSDataType { BNNSDataTypeInt16 }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension Int32: BNNSScalar {
    public static var bnnsDataType: BNNSDataType { BNNSDataTypeInt32 }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension UInt8: BNNSScalar {
    public static var bnnsDataType: BNNSDataType { BNNSDataTypeUInt8 }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension UInt16: BNNSScalar {
    public static var bnnsDataType: BNNSDataType { BNNSDataTypeUInt16 }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension UInt32: BNNSScalar {
    public static var bnnsDataType: BNNSDataType { BNNSDataTypeUInt32 }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension Bool: BNNSScalar {
    public static var bnnsDataType: BNNSDataType { BNNSDataTypeBoolean }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension Int64: BNNSScalar {
    public static var bnnsDataType: BNNSDataType { BNNSDataTypeInt64 }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension UInt64: BNNSScalar {
    public static var bnnsDataType: BNNSDataType { BNNSDataTypeUInt64 }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension BNNSNDArrayDescriptor {
    public init(dataType: BNNSDataType, shape: BNNS.Shape) {
        self.init()
        layout = shape.layout
        size = shape.size
        stride = shape.stride
        data_type = dataType
        data_scale = 1
    }

    public init?<T: BNNSScalar>(data: UnsafeMutableBufferPointer<T>, shape: BNNS.Shape) {
        // QUIRK: Intel macOS 26.7.3 requires the exact batch stride, including
        // vector padding, rather than accepting a larger or minimally spanning buffer.
        // Evidence: public API probe. Test: accelerate_bnns_descriptor.swift.
        guard shape.batchStride > 0, data.count == shape.batchStride, let address = data.baseAddress else {
            return nil
        }
        self.init(dataType: T.bnnsDataType, shape: shape)
        self.data = UnsafeMutableRawPointer(address)
    }
}
