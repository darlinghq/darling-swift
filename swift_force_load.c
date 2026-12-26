// Copyright (C) 2026 Lubos Dolezel
//
// The force-load symbol of one of the libraries the Darwin overlay is split into, named after the library
// (SWIFT_FORCE_LOAD_LIB, e.g. swift_DarwinFoundation1), as Apple's copies export it. A client built with
// -autolink-force-load against that library references it. The re-exporting libraries (_math, _stdio, ...) hold
// nothing else: they re-export the libswift_DarwinFoundation library that holds their symbols (see CMakeLists.txt).

#ifndef SWIFT_FORCE_LOAD_LIB
#error "SWIFT_FORCE_LOAD_LIB names the library (e.g. swift_DarwinFoundation1)"
#endif

#define SWIFT_STR2(x) #x
#define SWIFT_STR(x) SWIFT_STR2(x)

__attribute__((visibility("default"), used))
void swift_force_load(void) __asm__("__swift_FORCE_LOAD_$_" SWIFT_STR(SWIFT_FORCE_LOAD_LIB));
void swift_force_load(void) {}
