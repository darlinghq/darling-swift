# OpenCL overlay

`clSetKernelArgsListAPPLE`, unmodified.
Sources: `stdlib/public/Darwin/OpenCL` at the tag `swift-5.2.2-RELEASE` (Apache License 2.0 with Runtime Library Exception), headers kept. Built only when the main repository lists
`OpenCL` in `DARLING_SWIFT_SDK_OVERLAYS`. The test passes an empty argument list, which needs no device. `../tests/opencl.exports` lists the exports.
