//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2014 - 2017 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//
//===----------------------------------------------------------------------===//

#import "shims/XCTestOverlay.h"
#import "shims/XCTestOverlayShims.h"
#import <objc/runtime.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>

// NOTE: This is a temporary workaround.
// XCTestCase needs the unmangled version of a test case name, so let -className
// return the demangled name for a test case class. NSStringFromClass will still
// return the mangled name.

static inline bool isAsciiDigit(char c) {
  return c >= '0' && c <= '9';
}

static char *scanIdentifier(const char *&mangled)
{
  const char *original = mangled;

  {
    if (*mangled == '0') goto fail;  // length may not be zero

    size_t length = 0;
    while (isAsciiDigit(*mangled)) {
      size_t digit = (size_t)(*mangled++ - '0');
      if (digit > 9 || length > (SIZE_MAX - digit) / 10) goto fail;  // integer overflow
      length = length * 10 + digit;
    }

    if (length == 0) goto fail;
    if (length > strlen(mangled)) goto fail;

    char *result = strndup(mangled, length);
    if (!result) goto fail;
    mangled += length;
    return result;
  }

fail:
  mangled = original;  // rewind
  return nullptr;
}


/// Demangle a mangled class name into module+class.
/// Returns true if the name was successfully decoded.
/// On success, *outModule and *outClass must be freed with free().
/// FIXME: this should be replaced by a real demangler
static bool demangleSimpleClass(const char *mangledName,
                                char **outModule, char **outClass) {
  char *moduleName = nullptr;
  char *className = nullptr;

  {
    // Prefix for a mangled class
    const char *m = mangledName;
    if (0 != strncmp(m, "_TtC", 4))
      goto fail;
    m += 4;

    // Module name
    if (strncmp(m, "Ss", 2) == 0) {
      moduleName = strndup("Swift", 5);
      if (!moduleName) goto fail;
      m += 2;
    } else {
      moduleName = scanIdentifier(m);
      if (!moduleName)
        goto fail;
    }

    // Class name
    className = scanIdentifier(m);
    if (!className)
      goto fail;

    // Nothing else
    if (strlen(m))
      goto fail;

    *outModule = moduleName;
    *outClass = className;
    return true;
  }

fail:
  if (moduleName) free(moduleName);
  if (className) free(className);
  *outModule = nullptr;
  *outClass = nullptr;
  return false;
}

@implementation XCTestCase (SwiftAdditions)

- (NSString *)className
{
  NSString *className = [super className];
  const char *utf8Name = [className UTF8String];
  if (!utf8Name) {
    return className;
  }

  char *modulePart;
  char *classPart;
  bool ok = demangleSimpleClass(utf8Name, &modulePart, &classPart);
  if (ok) {
    if (NSString *decoded = [NSString stringWithUTF8String:classPart]) {
      className = decoded;
    }

    free(modulePart);
    free(classPart);
  }

  return className;
}

@end


// Since Swift doesn't natively support exceptions, but Objective-C code can
// still throw them, use a helper to evaluate a block that may result in an
// exception being thrown that passes back the most important information about
// it.
//
// If no exception is thrown by the block, returns nil.

extern "C" __attribute__((visibility("default")))
NSDictionary<NSString *, NSString *> * _Nullable
_XCTRunThrowableBlockBridge(NS_NOESCAPE void (^ _Nonnull block)(void))
{
    NSDictionary<NSString *, NSString *> *result = nil;

    @try {
        block();
    }
    @catch (NSException *exception) {
        Class interruptionClass = objc_lookUpClass("_XCTestCaseInterruptionException");
        if (interruptionClass && [exception isKindOfClass:interruptionClass]) {
            @throw;
        }
        result = @{
                   @"type": @"objc",
                   @"className": NSStringFromClass([exception class]) ?: @"",
                   @"name": exception.name ?: @"",
                   @"reason": exception.reason ?: @"",
                   };
    }
    @catch (...) {
        result = @{
                   @"type": @"unknown",
                   };
    }

    return result;
}
