// Copyright (C) 2026 Lubos Dolezel

import Darwin
import Dispatch
import Foundation

extension XPCFileDescriptor {
    public struct WriteOptions {
        #if DARLING_MERCURY
        public var fileProtection: NSString?
        #else
        public var fileProtection: URLFileProtection?
        #endif
        public var fileSecurity: NSFileSecurity?

        public init() {}
    }
}

open class XPCFileTransfer: Codable {
    private let file: XPCFileDescriptor
    private let length: UInt64?

    open var expectedLength: UInt64? { length }

    public init(forFileAt url: URL) throws {
        let descriptor = try Self.openFile(url, flags: O_RDONLY | O_CLOEXEC)
        let file = XPCFileDescriptor(fileDescriptor: descriptor, closeWhenDone: true)
        var info = stat()
        guard fstat(descriptor, &info) == 0 else { throw fileError() }
        let kind = info.st_mode & S_IFMT
        guard kind != S_IFDIR else { throw fileError(EISDIR) }
        self.file = file
        length = kind == S_IFREG ? UInt64(exactly: info.st_size) : nil
    }

    private enum CodingKeys: String, CodingKey {
        case xpcFileDescriptor
        case expectedLength
    }

    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        file = try container.decode(XPCFileDescriptor.self, forKey: .xpcFileDescriptor)
        length = try container.decodeIfPresent(UInt64.self, forKey: .expectedLength)
    }

    public final func encode(to encoder: Encoder) throws {
        guard let connection = (encoder as? ObjectEncoder)?.connection else {
            throw XPCError(code: 1005, userInfo: [
                NSLocalizedDescriptionKey: "When encoding an XPCFileTransfer, you must specify an underlying XPC connection for the encoder.",
            ])
        }
        #if DARLING_MERCURY_REMOTEXPC
        if connection is RemoteXPCPeerConnection {
            throw fileError(ENOTSUP)
        }
        #endif
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(file, forKey: .xpcFileDescriptor)
        try container.encodeIfPresent(expectedLength, forKey: .expectedLength)
    }

    open func write(
        to url: URL, options: XPCFileDescriptor.WriteOptions,
        reportingProgressUsing progress: ((Double) -> Bool)?,
        completion: @escaping (Error?) -> Void
    ) {
        DispatchQueue.global(qos: .utility).async {
            do {
                guard options.fileProtection == nil, options.fileSecurity == nil else {
                    throw fileError(ENOTSUP)
                }
                let descriptor = try Self.openFile(url, flags: O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC)
                let destination = XPCFileDescriptor(fileDescriptor: descriptor, closeWhenDone: true)
                if progress?(0) == false { throw fileError(ECANCELED) }
                let length = self.expectedLength
                var lastProgress = 0.0
                XPCFileDescriptor.splice(
                    from: self.file, to: destination, on: nil,
                    reportingProgressUsing: { amount, cancelled in
                        guard let progress, let length, length > 0 else { return }
                        lastProgress = min(Double(amount) / Double(length), 1)
                        cancelled = !progress(lastProgress)
                    },
                    completion: { _, error in
                        if error == nil && lastProgress < 1 { _ = progress?(1) }
                        completion(error)
                    }
                )
            } catch {
                completion(error)
            }
        }
    }

    private static func openFile(_ url: URL, flags: Int32) throws -> Int32 {
        guard url.isFileURL else { throw fileError(EINVAL) }
        return try url.withUnsafeFileSystemRepresentation { path in
            guard let path else { throw fileError(EINVAL) }
            let descriptor = open(path, flags, 0o666)
            guard descriptor >= 0 else { throw fileError() }
            return descriptor
        }
    }
}
