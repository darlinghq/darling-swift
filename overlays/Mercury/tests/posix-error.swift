import Darwin
import Foundation
import Mercury

let originalErrno = errno

errno = 0
let absent = POSIXError.current
let absentErrno = errno
precondition(absent == nil && absentErrno == 0)

let fallback = POSIXError.current(or: EIO)
let fallbackErrno = errno
precondition(fallback._nsError._code == Int(EIO) && fallbackErrno == 0)
precondition(fallback._nsError._domain == NSPOSIXErrorDomain)

for code: Int32 in [ENOENT, -1, 2000] {
    errno = code
    let current = POSIXError.current
    let currentErrno = errno
    let preferred = POSIXError.current(or: EIO)
    let preferredErrno = errno
    precondition(current?._nsError._code == Int(code) && currentErrno == code)
    precondition(preferred._nsError._code == Int(code) && preferredErrno == code)
}

errno = 0
let unusualFallback = POSIXError.current(or: -1234)
let unusualErrno = errno
precondition(unusualFallback._nsError._code == -1234 && unusualErrno == 0)

errno = EBADF
let explicit = POSIXError(uncheckedCode: 2000, userInfo: ["fixture": "value"])
let explicitErrno = errno
precondition(explicit._nsError._code == 2000 && explicitErrno == EBADF)
precondition(explicit._nsError._domain == NSPOSIXErrorDomain)
precondition(explicit.userInfo["fixture"] as? String == "value")

errno = originalErrno
print("PASS Mercury POSIX errors preserve errno, fallback, raw codes and user info")
