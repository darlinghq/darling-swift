// Copyright (C) 2026 Lubos Dolezel
//
// vImage.PixelBuffer: multidimensional lookup tables.
// Written from Apple's public Accelerate documentation.

import Accelerate.vImage

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension vImage {
    /// A table with one dimension per source channel. The entries of the last channel follow each other.
    ///
    /// As on macOS (guest probe G-XM82), the first count is that of the last channel: the C function applies them in reverse.
    public struct MultidimensionalLookupTable {
        public enum InterpolationMethod {
            case none, full, half

            var vImageInterpolationMethod: vImage_InterpolationMethod {
                switch self {
                case .none: return kvImageNoInterpolation
                case .full: return kvImageFullInterpolation
                case .half: return kvImageHalfInterpolation
                }
            }
        }

        final class LookupTableReference {
            let lookupTable: vImage_MultidimensionalTable

            init(_ lookupTable: vImage_MultidimensionalTable) { self.lookupTable = lookupTable }
            deinit { vImageMultidimensionalTable_Release(lookupTable) }
        }

        public let entryCountPerSourceChannel: [UInt8]
        public let destinationChannelCount: Int
        public let sourceChannelCount: Int
        let lookupTableReference: LookupTableReference

        /// data has destinationChannelCount values for each entry of the table; 0 ... 65535 stand for 0 ... 1.
        public init<T: AccelerateBuffer>(entryCountPerSourceChannel: [UInt8], destinationChannelCount: Int, data: T) where T.Element == UInt16 {
            let count = entryCountPerSourceChannel.reduce(destinationChannelCount) { $0 * Int($1) }
            precondition(count > 0 && data.count == count, "vImage.MultidimensionalLookupTable: data must have \(count) values")
            var error = vImage_Error(kvImageNoError)
            let table = data.withUnsafeBufferPointer {
                vImageMultidimensionalTable_Create($0.baseAddress!, UInt32(entryCountPerSourceChannel.count), UInt32(destinationChannelCount),
                                                   entryCountPerSourceChannel, kvImageMDTableHint_Float, vImage_Flags(kvImageNoFlags), &error)
            }
            guard let table = table else { preconditionFailure("vImage.MultidimensionalLookupTable: vImage error \(error)") }
            self.entryCountPerSourceChannel = entryCountPerSourceChannel
            self.destinationChannelCount = destinationChannelCount
            sourceChannelCount = entryCountPerSourceChannel.count
            lookupTableReference = LookupTableReference(table)
        }

        public func apply(sources: [PixelBuffer<PlanarF>], destinations: [PixelBuffer<PlanarF>], interpolation: InterpolationMethod) {
            withExtendedLifetime((sources, destinations)) {
                apply(sources.map { $0.planes[0] }, destinations.map { $0.planes[0] }, interpolation)
            }
        }

        public func apply<SrcFormat: MultiplePlanePixelFormat, DestFormat: MultiplePlanePixelFormat>(
            source: PixelBuffer<SrcFormat>, destination: PixelBuffer<DestFormat>, interpolation: InterpolationMethod
        ) where SrcFormat.ComponentType == Float, DestFormat.ComponentType == Float {
            source.withUnsafeVImageBuffers { sources in
                destination.withUnsafeVImageBuffers { apply(sources, $0, interpolation) }
            }
        }

        private func apply(_ sources: [vImage_Buffer], _ destinations: [vImage_Buffer], _ interpolation: InterpolationMethod) {
            precondition(sources.count == sourceChannelCount && destinations.count == destinationChannelCount,
                         "vImage.MultidimensionalLookupTable.apply: one buffer per channel is needed")
            withExtendedLifetime(lookupTableReference) {
                vImage.check(vImageMultiDimensionalInterpolatedLookupTable_PlanarF(
                    sources, destinations, nil, $0.lookupTable, interpolation.vImageInterpolationMethod, vImage_Flags(kvImageNoFlags)))
            }
        }
    }
}
