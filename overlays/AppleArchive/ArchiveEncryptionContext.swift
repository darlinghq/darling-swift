// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

import CryptoKit
import DarlingAppleArchive

@available(macOS 11.0, *)
public class ArchiveEncryptionContext {
    fileprivate let header: DarlingAEAHeader
    fileprivate var key: SymmetricKey?

    public init?(from stream: ArchiveByteStream) {
        guard let input = stream.openHandle, let header = DarlingAEAHeaderRead(input) else {
            return nil
        }
        self.header = header
    }

    deinit {
        DarlingAEAHeaderDestroy(header)
    }

    public func setSymmetricKey(_ key: SymmetricKey) throws {
        guard key.bitCount == 256 else { throw ArchiveError.invalidValue }
        self.key = key
    }
}

@available(macOS 11.0, *)
extension ArchiveByteStream {
    public static func decryptionStream(
        readingFrom encryptedStream: ArchiveByteStream, encryptionContext context: ArchiveEncryptionContext,
        flags: ArchiveFlags = [], threadCount: Int = 0
    ) -> ArchiveByteStream? {
        guard let input = encryptedStream.openHandle, let key = context.key,
              let threads = CInt(exactly: threadCount) else {
            return nil
        }
        let decrypted = key.withUnsafeBytes { bytes in
            DarlingAEADecryptionOpen(input, context.header, bytes.baseAddress, bytes.count, flags.rawValue, threads)
        }
        return decrypted.map { ArchiveByteStream($0, source: encryptedStream) }
    }
}
