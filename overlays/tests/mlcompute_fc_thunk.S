// SPDX-License-Identifier: Apache-2.0
// Test helper. Calls an initializing entry point (`fc`) with the allocated self in x20, the Swift context register,
// without making self a Swift closure context. The closure's context is a native Swift box (FcBox in
// mlcompute_overlay.swift) holding self at offset 16 and the entry point's address at offset 24; Swift's own retain and
// release then act on the box, never on the Objective-C receiver. Every other register passes through untouched.
    .text
    .globl _mlc_fc_thunk
    .p2align 2
_mlc_fc_thunk:
    ldr x9, [x20, #24]
    ldr x20, [x20, #16]
    br  x9
