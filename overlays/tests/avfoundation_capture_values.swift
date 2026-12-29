// Copyright (C) 2026 Lubos Dolezel
//
// The typed forms of the capture values: flash modes, pixel formats, color spaces and barcode corners.
import AVFoundation
import Foundation

var failures = 0
func check(_ condition: Bool, _ message: String) {
    print("\(condition ? "ok" : "FAIL"): \(message)")
    if !condition { failures += 1 }
}

let output = AVCapturePhotoOutput()
let modes: [AVCaptureDevice.FlashMode] = output.supportedFlashModes
let formats: [OSType] = output.availablePhotoPixelFormatTypes
let raw: [OSType] = output.availableRawPhotoPixelFormatTypes
check(modes.isEmpty && formats.isEmpty && raw.isEmpty, "no flash mode or pixel format without a video source")

let spaces: [AVCaptureColorSpace] = AVCaptureDeviceFormat().supportedColorSpaces
check(spaces == [.sRGB], "sRGB only")

let corners: [CGPoint] = AVMetadataMachineReadableCodeObject().corners
check(corners.isEmpty, "no corners")

print(failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
