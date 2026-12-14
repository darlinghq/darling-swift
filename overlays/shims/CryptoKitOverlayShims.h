// Copyright (C) 2026 Lubos Dolezel
//
// LAContext for CryptoKit's SecureEnclave initializers. Darling's SDK has no Clang module for LocalAuthentication
// (Security has one), so `import LocalAuthentication` fails; this module carries the same declarations. The imported
// class is mangled with the C module name `__C` (`So9LAContextC`), the same as through the real module.

#import <LocalAuthentication/LAContext.h>
