// Copyright (C) 2026 Lubos Dolezel

import Darwin
import Dispatch
import Foundation
import XPC

open class XPCFileDescriptor: Codable {
    let descriptor: Int32
    private let closeWhenDone: Bool

    public init(fileDescriptor: Int32, closeWhenDone: Bool) {
        descriptor = fileDescriptor
        self.closeWhenDone = closeWhenDone
    }

    public convenience init(duplicatingFileDescriptor descriptor: Int32) throws {
        let copy = dup(descriptor)
        guard copy >= 0 else { throw fileError() }
        self.init(fileDescriptor: copy, closeWhenDone: true)
    }

    #if DARLING_MERCURY
    public convenience init(duplicating handle: NSFileHandle) throws {
        try self.init(duplicatingFileDescriptor: handle.fileDescriptor())
    }
    #else
    public convenience init(duplicating handle: FileHandle) throws {
        try self.init(duplicatingFileDescriptor: handle.fileDescriptor)
    }
    #endif

    deinit {
        if closeWhenDone { close(descriptor) }
    }

    /// Borrows the descriptor for the duration of the closure.
    open func withUnsafeUnderlyingFileDescriptor<Result>(
        _ body: (Int32) throws -> Result
    ) rethrows -> Result {
        try withExtendedLifetime(self) { try body(descriptor) }
    }

    open func duplicate() throws -> Int32 {
        let copy = dup(descriptor)
        guard copy >= 0 else { throw fileError() }
        return copy
    }

    // The native getter exposes O_NONBLOCK; the setter accepts the desired blocking mode.
    open var isBlocking: Bool {
        get {
            let flags = fcntl(descriptor, F_GETFL)
            return flags >= 0 && flags & O_NONBLOCK != 0
        }
        set {
            let flags = fcntl(descriptor, F_GETFL)
            guard flags >= 0 else { return }
            let updated = newValue ? flags & ~O_NONBLOCK : flags | O_NONBLOCK
            _ = fcntl(descriptor, F_SETFL, updated)
        }
    }

    open func setSignalling(_ enabled: Bool) throws {
        guard fcntl(descriptor, F_SETNOSIGPIPE, Int32(enabled ? 0 : 1)) >= 0 else { throw fileError() }
    }

    public final func read(into buffer: UnsafeMutableRawBufferPointer, polling: Bool) throws -> Int? {
        var size: Int
        repeat {
            size = Darwin.read(descriptor, buffer.baseAddress, buffer.count)
        } while size < 0 && errno == EINTR
        if size > 0 { return size }
        if size == 0 { return nil }
        if polling && errno == EAGAIN { return 0 }
        throw fileError()
    }

    public required convenience init(from decoder: Decoder) throws {
        let carrier = try XPCObjectContainer(from: decoder)
        guard xpc_get_type(carrier.wrappedValue) == ObjectType.fileDescriptor else {
            throw DecodingError.typeMismatch(XPCFileDescriptor.self, .init(codingPath: decoder.codingPath,
                debugDescription: "Expected an XPC file descriptor."))
        }
        let copy = xpc_fd_dup(carrier.wrappedValue)
        guard copy >= 0 else { throw fileError() }
        self.init(fileDescriptor: copy, closeWhenDone: true)
    }

    public final func encode(to encoder: Encoder) throws {
        let object: xpc_object_t? = xpc_fd_create(descriptor)
        guard let object else { throw fileError() }
        try XPCObjectContainer(wrappedValue: object).encode(to: encoder)
    }

    public static func splice(
        from source: XPCFileDescriptor, to destination: XPCFileDescriptor, on queue: DispatchQueue?,
        reportingProgressUsing progress: ((UInt64, inout Bool) -> Void)?,
        completion: @escaping (UInt64, Error?) -> Void
    ) {
        (queue ?? DispatchQueue.global(qos: .utility)).async {
            var total: UInt64 = 0
            var buffer = [UInt8](repeating: 0, count: 16 * 1024)
            do {
                while true {
                    var cancelled = false
                    progress?(total, &cancelled)
                    if cancelled { throw fileError(ECANCELED) }
                    let received = try buffer.withUnsafeMutableBytes { try source.read(into: $0, polling: true) }
                    guard let received else { break }
                    if received == 0 {
                        try source.waitForEvent(Int16(POLLIN))
                    } else {
                        try buffer.withUnsafeBytes { bytes in
                            var remaining = UnsafeRawBufferPointer(rebasing: bytes[..<received])
                            while !remaining.isEmpty {
                                let written = try destination.write(remaining)
                                total += UInt64(written)
                                remaining = UnsafeRawBufferPointer(rebasing: remaining[written...])
                            }
                        }
                    }
                }
                if let progress {
                    var cancelled = false
                    progress(total, &cancelled)
                }
                completion(total, nil)
            } catch {
                completion(total, error)
            }
        }
    }

    private func write(_ bytes: UnsafeRawBufferPointer) throws -> Int {
        while true {
            let written = Darwin.write(descriptor, bytes.baseAddress, bytes.count)
            if written > 0 { return written }
            if written == 0 { throw fileError(EIO) }
            switch errno {
            case EINTR: continue
            case EAGAIN: try waitForEvent(Int16(POLLOUT))
            default: throw fileError()
            }
        }
    }

    private func waitForEvent(_ events: Int16) throws {
        var event = pollfd(fd: descriptor, events: events, revents: 0)
        var result: Int32
        repeat {
            result = poll(&event, 1, -1)
        } while result < 0 && errno == EINTR
        guard result >= 0 else { throw fileError() }
    }
}

func fileError(_ error: Int32 = errno) -> NSError {
    NSError(domain: NSPOSIXErrorDomain, code: Int(error))
}
