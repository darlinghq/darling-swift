//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2014 - 2019 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//
//===----------------------------------------------------------------------===//

//===----------------------------------------------------------------------===//
//
//  vImageCVImageFormat
//
//===----------------------------------------------------------------------===//

@available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
extension vImage {
    /// Type codes for what is in a `vImage_Buffer`, such as red or luminance.
    public enum BufferType: Int {

        /// The buffer contains the alpha channel / coverage component
        case alpha

        /// The buffer contains data describable as a `vImage_CGImageFormat` as a
        /// single (likely chunky) buffer.
        case coreGraphics

        /// If the image has a CMYK color model, the buffer contains the black channel.
        case cmykBlack

        /// If the image has a CMYK color model, the buffer contains the cyan channel.
        case cmykCyan

        /// If the image has a CMYK color model, the buffer contains the magenta channel.
        case cmykMagenta

        /// If the image has a CMYK color model, the buffer contains the yellow channel.
        case cmykYellow

        /// The buffer contains luminance, and both chroma channels interleaved
        /// according to the vImageConstCVImageFormatRef image type.
        case YCbCr

        /// The buffer contains the blue chrominance channel.
        case Cb

        /// The buffer contains the red chrominance channel.
        case Cr

        /// The buffer contains both chrominance channels, interleaved.
        case chroma

        /// The buffer contains chunky data not describable as a `vImage_CGImageFormat`.
        case chunky

        /// The buffer contains data in an indexed colorspace.
        case indexed

        /// If the image has a LAB color model, the buffer contains the a* channel.
        case labA

        /// If the image has a LAB color model, the buffer contains the b* channel.
        case labB

        /// If the image has a LAB color model, the buffer contains the L* channel.
        case labL

        /// The buffer contains only luminance data.
        case luminance

        /// The buffer contains monochrome data.
        case monochrome

        /// If the image has a RGB color model, the buffer contains the red channel.
        case rgbRed

        /// If the image has a RGB color model, the buffer contains the green channel.
        case rgbGreen

        /// If the image has a RGB color model, the buffer contains the blue channel.
        case rgbBlue

        ///  If the image has a XYZ color model, the buffer contains the X channel.
        case xyzX

        /// If the image has a XYZ color model, the buffer contains the Y channel.
        case xyzY

        /// If the image has a XYZ color model, the buffer contains the Z channel.
        case xyzZ

        public init?(rawValue: Int) {
            fatalError("Not supported, use `BufferType.init(bufferTypeCode:model:)`.")
        }

        /// Returns a new `BufferType` enum from the supplied code and color
        /// space model.
        public init?(bufferTypeCode: Int, model: CGColorSpaceModel?) {

            switch bufferTypeCode {

                //    kvImageBufferTypeCode_RGB_Red
                //    kvImageBufferTypeCode_CMYK_Cyan
                //    kvImageBufferTypeCode_LAB_L
                //    kvImageBufferTypeCode_XYZ_X
            //    kvImageBufferTypeCode_Monochrome
            case kvImageBufferTypeCode_ColorSpaceChannel1:
                switch model ?? .unknown {
                case .monochrome:
                    self = .monochrome
                case .cmyk:
                    self = .cmykCyan
                case .lab:
                    self = .labL
                case .XYZ:
                    self = .xyzX
                default:
                    self = .rgbRed
                }

                //    kvImageBufferTypeCode_RGB_Green
                //    kvImageBufferTypeCode_CMYK_Magenta
                //    kvImageBufferTypeCode_LAB_A
            //    kvImageBufferTypeCode_XYZ_Y
            case kvImageBufferTypeCode_ColorSpaceChannel2:
                switch model ?? .unknown {
                case .cmyk:
                    self = .cmykMagenta
                case .lab:
                    self = .labA
                case .XYZ:
                    self = .xyzY
                default:
                    self = .rgbGreen
                }

                //    kvImageBufferTypeCode_RGB_Blue
                //    kvImageBufferTypeCode_CMYK_Yellow
                //    kvImageBufferTypeCode_LAB_B
            //    kvImageBufferTypeCode_XYZ_Z
            case kvImageBufferTypeCode_ColorSpaceChannel3:
                switch model ?? .unknown {
                case .cmyk:
                    self = .cmykYellow
                case .lab:
                    self = .labB
                case .XYZ:
                    self = .xyzZ
                default:
                    self = .rgbBlue
                }

            case kvImageBufferTypeCode_Alpha:
                self = .alpha
            case kvImageBufferTypeCode_CGFormat:
                self = .coreGraphics
            case kvImageBufferTypeCode_CMYK_Black:
                self = .cmykBlack
            case kvImageBufferTypeCode_CVPixelBuffer_YCbCr:
                self = .YCbCr
            case kvImageBufferTypeCode_Cb:
                self = .Cb
            case kvImageBufferTypeCode_Cr:
                self = .Cr
            case kvImageBufferTypeCode_Chroma:
                self = .chroma
            case kvImageBufferTypeCode_Chunky:
                self = .chunky
            case kvImageBufferTypeCode_Indexed:
                self = .indexed
            case kvImageBufferTypeCode_Luminance:
                self = .luminance

            default:
                return nil
            }
        }

        /// The `vImageBufferTypeCode` for this `BufferType` enum.
        public var bufferTypeCode: vImageBufferTypeCode {
            var code = -1
            switch self {
            case .alpha:
                code = kvImageBufferTypeCode_Alpha
            case .coreGraphics:
                code = kvImageBufferTypeCode_CGFormat
            case .cmykBlack:
                code = kvImageBufferTypeCode_CMYK_Black
            case .cmykCyan:
                code = kvImageBufferTypeCode_CMYK_Cyan
            case .cmykMagenta:
                code = kvImageBufferTypeCode_CMYK_Magenta
            case .cmykYellow:
                code = kvImageBufferTypeCode_CMYK_Yellow
            case .YCbCr:
                code = kvImageBufferTypeCode_CVPixelBuffer_YCbCr
            case .Cb:
                code = kvImageBufferTypeCode_Cb
            case .Cr:
                code = kvImageBufferTypeCode_Cr
            case .chroma:
                code = kvImageBufferTypeCode_Chroma
            case .chunky:
                code = kvImageBufferTypeCode_Chunky
            case .indexed:
                code = kvImageBufferTypeCode_Indexed
            case .labA:
                code = kvImageBufferTypeCode_LAB_A
            case .labB:
                code = kvImageBufferTypeCode_LAB_B
            case .labL:
                code = kvImageBufferTypeCode_LAB_L
            case .luminance:
                code = kvImageBufferTypeCode_Luminance
            case .monochrome:
                code = kvImageBufferTypeCode_Monochrome
            case .rgbRed:
                code = kvImageBufferTypeCode_RGB_Red
            case .rgbGreen:
                code = kvImageBufferTypeCode_RGB_Green
            case .rgbBlue:
                code = kvImageBufferTypeCode_RGB_Blue
            case .xyzX:
                code = kvImageBufferTypeCode_XYZ_X
            case .xyzY:
                code = kvImageBufferTypeCode_XYZ_Y
            case .xyzZ:
                code = kvImageBufferTypeCode_XYZ_Z
            }

            return vImageBufferTypeCode(code)
        }
    }
}
