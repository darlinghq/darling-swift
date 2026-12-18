// Copyright (C) 2026 Lubos Dolezel
import Accelerate
import CoreGraphics

// The Swift vImage wrappers of the 5.2.2 overlay: options, buffers, CGImage formats and converters.
precondition(vImage.Options.noFlags.rawValue == vImage_Flags(kvImageNoFlags))
precondition(vImage.Options.leaveAlphaUnchanged.rawValue == vImage_Flags(kvImageLeaveAlphaUnchanged))

var buffer = try vImage_Buffer(width: 4, height: 3, bitsPerPixel: 32)
precondition(buffer.width == 4 && buffer.height == 3 && buffer.rowBytes >= 16)
buffer.free()

let format = vImage_CGImageFormat(bitsPerComponent: 8, bitsPerPixel: 32, colorSpace: CGColorSpaceCreateDeviceRGB(),
    bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue))!
precondition(format.bitsPerPixel == 32 && format.bitsPerComponent == 8)

let converter = try vImageConverter.make(sourceFormat: format, destinationFormat: format)
var source = try vImage_Buffer(width: 2, height: 2, bitsPerPixel: 32)
var destination = try vImage_Buffer(width: 2, height: 2, bitsPerPixel: 32)
memset(source.data, 0x7f, source.rowBytes * Int(source.height))
try converter.convert(source: source, destination: &destination)
let first = destination.data.assumingMemoryBound(to: UInt8.self)[0]
precondition(first == 0x7f)
source.free(); destination.free()
print("PASS Swift Accelerate vImage wrappers")
