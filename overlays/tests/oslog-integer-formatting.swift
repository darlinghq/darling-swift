// Copyright (C) 2026 Lubos Dolezel
import os

@inline(never)
func check(_ value: OSLogIntegerFormatting, radix: Int, positiveSign: Bool = false,
           prefix: Bool = false, uppercase: Bool = false, hasMinimumDigits: Bool = false) {
    let fields = Dictionary(uniqueKeysWithValues: Mirror(reflecting: value).children.compactMap {
        child in child.label.map { ($0, child.value) }
    })
    precondition(fields["radix"] as? Int == radix, "unexpected radix")
    precondition(fields["explicitPositiveSign"] as? Bool == positiveSign, "unexpected sign flag")
    precondition(fields["includePrefix"] as? Bool == prefix, "unexpected prefix flag")
    precondition(fields["uppercase"] as? Bool == uppercase, "unexpected case flag")
    guard let digits = fields["minDigits"] else { preconditionFailure("missing digit setting") }
    precondition(Mirror(reflecting: digits).children.count == (hasMinimumDigits ? 1 : 0),
                 "unexpected minimum digit setting")
}

precondition(MemoryLayout<OSLogIntegerFormatting>.size == 32)
precondition(MemoryLayout<OSLogIntegerFormatting>.stride == 32)
precondition(MemoryLayout<OSLogIntegerFormatting>.alignment == 8)
check(.decimal, radix: 10)
check(.hex, radix: 16)
check(.octal, radix: 8)
let digits = CommandLine.arguments.count + 3
check(.decimal(explicitPositiveSign: true, minDigits: digits),
      radix: 10, positiveSign: true, hasMinimumDigits: true)
check(.hex(includePrefix: true, uppercase: true, minDigits: digits),
      radix: 16, prefix: true, uppercase: true, hasMinimumDigits: true)
check(.octal(includePrefix: true), radix: 8, prefix: true)
print("PASS os integer formats, layout and minimum digit settings")
