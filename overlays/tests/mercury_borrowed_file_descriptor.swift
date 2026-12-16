// Copyright (C) 2026 Lubos Dolezel

import Darwin
import Mercury

private enum TestError: Error {
    case expected
}

private func borrowTemporary(_ descriptor: Int32) -> Int32 {
    XPCFileDescriptor(fileDescriptor: descriptor, closeWhenDone: true)
        .withUnsafeUnderlyingFileDescriptor { borrowed in
            precondition(borrowed == descriptor)
            precondition(fcntl(borrowed, F_GETFD) >= 0)
            return 42
        }
}

let owned = open("/dev/null", O_RDONLY)
precondition(owned >= 0)
precondition(borrowTemporary(owned) == 42)
precondition(fcntl(owned, F_GETFD) == -1 && errno == EBADF)

let callerOwned = open("/dev/null", O_RDONLY)
precondition(callerOwned >= 0)
do {
    let wrapper = XPCFileDescriptor(fileDescriptor: callerOwned, closeWhenDone: false)
    _ = try wrapper.withUnsafeUnderlyingFileDescriptor { borrowed in
        precondition(borrowed == callerOwned)
        throw TestError.expected
    }
    fatalError("The error thrown by the closure was lost")
} catch TestError.expected {
    precondition(fcntl(callerOwned, F_GETFD) >= 0)
}
precondition(close(callerOwned) == 0)

print("PASS: Mercury file descriptor borrowing and thrown errors")
