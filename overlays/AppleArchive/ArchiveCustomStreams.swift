// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

import Darwin
import DarlingAppleArchive
import System

// Streams implemented by a Swift object: the C stream is a DarlingByteStream / DarlingArchiveStream (see
// DarlingAppleArchiveCustom.h) whose operations call back into the object. A failure of the object sets errno to EIO.

private final class ByteStreamBox {
    let instance: any ArchiveByteStreamProtocol

    init(_ instance: any ArchiveByteStreamProtocol) {
        self.instance = instance
    }
}

private final class ArchiveStreamBox {
    let instance: any ArchiveStreamProtocol

    init(_ instance: any ArchiveStreamProtocol) {
        self.instance = instance
    }
}

private func byteStream(_ handle: OpaquePointer?) -> UnsafeMutablePointer<DarlingByteStream> {
    UnsafeMutablePointer<DarlingByteStream>(handle!)
}

private func archiveStream(_ handle: OpaquePointer?) -> UnsafeMutablePointer<DarlingArchiveStream> {
    UnsafeMutablePointer<DarlingArchiveStream>(handle!)
}

private func byteInstance(_ handle: OpaquePointer?) -> any ArchiveByteStreamProtocol {
    Unmanaged<ByteStreamBox>.fromOpaque(byteStream(handle).pointee.context!).takeUnretainedValue().instance
}

private func archiveInstance(_ handle: OpaquePointer?) -> any ArchiveStreamProtocol {
    Unmanaged<ArchiveStreamBox>.fromOpaque(archiveStream(handle).pointee.context!).takeUnretainedValue().instance
}

/// Runs a throwing operation of a custom stream; failure sets errno and gives `failure`.
private func attempt<T>(_ failure: T, _ operation: () throws -> T) -> T {
    do {
        return try operation()
    } catch {
        errno = EIO
        return failure
    }
}

private let byteStreamOps: UnsafePointer<DarlingByteStreamOps> = {
    let ops = UnsafeMutablePointer<DarlingByteStreamOps>.allocate(capacity: 1)
    ops.initialize(to: DarlingByteStreamOps(
        read: { handle, buffer, count in
            attempt(-1) { try byteInstance(handle).read(into: UnsafeMutableRawBufferPointer(start: buffer, count: count)) }
        },
        pread: { handle, buffer, count, offset in
            attempt(-1) { try byteInstance(handle).read(into: UnsafeMutableRawBufferPointer(start: buffer, count: count), atOffset: Int64(offset)) }
        },
        write: { handle, buffer, count in
            attempt(-1) { try byteInstance(handle).write(from: UnsafeRawBufferPointer(start: buffer, count: count)) }
        },
        pwrite: { handle, buffer, count, offset in
            attempt(-1) { try byteInstance(handle).write(from: UnsafeRawBufferPointer(start: buffer, count: count), atOffset: Int64(offset)) }
        },
        seek: { handle, offset, whence in
            attempt(-1) {
                return off_t(try byteInstance(handle).seek(toOffset: Int64(offset), relativeTo: FileDescriptor.SeekOrigin(rawValue: whence)))
            }
        },
        close: { handle in
            let stream = byteStream(handle)
            let box = Unmanaged<ByteStreamBox>.fromOpaque(stream.pointee.context!).takeRetainedValue()
            let result = attempt(-1 as Int32) { try box.instance.close(); return 0 }
            stream.deallocate()
            return result
        }))
    return UnsafePointer(ops)
}()

private let archiveStreamOps: UnsafePointer<DarlingArchiveStreamOps> = {
    let ops = UnsafeMutablePointer<DarlingArchiveStreamOps>.allocate(capacity: 1)
    ops.initialize(to: DarlingArchiveStreamOps(
        read_header: { handle, header in
            guard let header else { errno = EINVAL; return -1 }
            return attempt(-1 as Int32) {
                guard let result = try archiveInstance(handle).readHeader() else { return 0 }
                // AAArchiveStreamProcess passes the previous entry's header back in: replace it.
                if let previous = header.pointee { AAHeaderDestroy(previous) }
                header.pointee = AAHeaderCreateWithEncodedData(AAHeaderGetEncodedSize(result.aaObject), AAHeaderGetEncodedData(result.aaObject))
                return header.pointee == nil ? -1 : 1
            }
        },
        read_blob: { handle, key, buffer, count in
            attempt(-1 as Int32) {
                try archiveInstance(handle).readBlob(key: ArchiveHeader.FieldKey(cKey: key), into: UnsafeMutableRawBufferPointer(start: buffer, count: count))
                return 0
            }
        },
        write_header: { handle, header in
            attempt(-1 as Int32) {
                guard let copy = AAHeaderCreateWithEncodedData(AAHeaderGetEncodedSize(header), AAHeaderGetEncodedData(header)) else {
                    throw ArchiveError.ioError
                }
                try archiveInstance(handle).writeHeader(ArchiveHeader(object: copy, owned: true))
                return 0
            }
        },
        write_blob: { handle, key, buffer, count in
            attempt(-1 as Int32) {
                try archiveInstance(handle).writeBlob(key: ArchiveHeader.FieldKey(cKey: key), from: UnsafeRawBufferPointer(start: buffer, count: count))
                return 0
            }
        },
        close: { handle in
            let stream = archiveStream(handle)
            let box = Unmanaged<ArchiveStreamBox>.fromOpaque(stream.pointee.context!).takeRetainedValue()
            let result = attempt(-1 as Int32) { try box.instance.close(); return 0 }
            stream.deallocate()
            return result
        }))
    return UnsafePointer(ops)
}()

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension ArchiveByteStream {
    /// A stream whose operations are those of `instance`; closing the stream closes `instance`.
    public static func customStream<C>(instance: C) -> ArchiveByteStream? where C: AnyObject, C: ArchiveByteStreamProtocol {
        let stream = UnsafeMutablePointer<DarlingByteStream>.allocate(capacity: 1)
        stream.initialize(to: DarlingByteStream(
            ops: byteStreamOps, cancelled: false, context: Unmanaged.passRetained(ByteStreamBox(instance)).toOpaque()))
        let result = ArchiveByteStream(OpaquePointer(stream))
        result.customInstance = instance
        return result
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension ArchiveStream {
    /// A stream whose operations are those of `instance`; closing the stream closes `instance`.
    public static func customStream<C>(instance: C) -> ArchiveStream? where C: AnyObject, C: ArchiveStreamProtocol {
        let stream = UnsafeMutablePointer<DarlingArchiveStream>.allocate(capacity: 1)
        stream.initialize(to: DarlingArchiveStream(
            ops: archiveStreamOps, error: 0, cancelled: false, context: Unmanaged.passRetained(ArchiveStreamBox(instance)).toOpaque()))
        let result = ArchiveStream(OpaquePointer(stream))
        result.customInstance = instance
        return result
    }
}
