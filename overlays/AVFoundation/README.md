# AVFoundation overlay

This directory is `stdlib/public/Darwin/AVFoundation` of `swift-5.2.2-RELEASE` (d66af16429153d81a8f5791a6da9d9b3d4b61bc7),
Apache License v2.0 with Runtime Library Exception, with two adaptations:

- `AVCaptureVideoDataOutput.swift`: `availableVideoPixelFormatTypes` reads `unsignedIntValue` for `uint32Value`,
  which Darling's NSNumber API notes do not provide. The same spelling in the iOS-only branches of
  `AVCapturePhotoOutput.swift` is not compiled and is left as upstream has it.
- `NSValue.swift` is `NSValue.swift.gyb` expanded with that tag's `utils/gyb.py`.

It is built only when the main repository lists `AVFoundation` in `DARLING_SWIFT_SDK_OVERLAYS`, because it needs
declarations of that repository's AVFoundation: the `NSValue` CMTime, CMTimeRange and CMTimeMapping members with
their Swift names, `availableVideoCVPixelFormatTypes`, `AVError` as an `NS_ERROR_ENUM`, and `AVMediaType` and
`AVFileType` as `NS_EXTENSIBLE_STRING_ENUM`. Without the last, `AVError.fileType` still compiles but has another mangled name.
The prebuilt-install rule of darling-swift#231 is also required; without it the x86_64 prebuilt is installed over the
built library.
Of the `AVError.Code` values only `unknown` is declared so far, the one that Darling's headers give a number.

`../tests/avfoundation.swift` covers the accessors and the NSValue bridging. `../tests/exact_exports.py
../tests/avfoundation.exports <dylib>` checks that the linked library exports exactly the listed names.
