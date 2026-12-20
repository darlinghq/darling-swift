// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

import CryptoKit
import DarlingAppleArchive
import Foundation

/// The settings of an encryption context. Darling's C library has no context type, only the decryption of a
/// symmetric-key profile (DarlingAEA*), so the context is a Swift object and encryption is not supported.
@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
final class _EncryptionContextState {
    var profile: ArchiveEncryptionContext.Profile
    var compressionAlgorithm: ArchiveCompression
    var compressionBlockSize: Int
    var paddingSize = 0
    var checksumMode = ArchiveEncryptionContext.ChecksumMode.none
    var symmetricKey: SymmetricKey?
    var password: String?
    var signingPublicKey: P256.Signing.PublicKey?
    var signingPrivateKey: P256.Signing.PrivateKey?
    var recipientPublicKey: P256.KeyAgreement.PublicKey?
    var recipientPrivateKey: P256.KeyAgreement.PrivateKey?
    var signatureEncryptionKey: SymmetricKey?
    var mainKey: SymmetricKey?
    var authData: Data?
    /// The header of an encrypted stream the context was read from.
    var header: DarlingAEAHeader?

    init(profile: ArchiveEncryptionContext.Profile, compressionAlgorithm: ArchiveCompression, compressionBlockSize: Int) {
        self.profile = profile
        self.compressionAlgorithm = compressionAlgorithm
        self.compressionBlockSize = compressionBlockSize
    }

    deinit {
        if let header { DarlingAEAHeaderDestroy(header) }
    }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
public class ArchiveEncryptionContext: _AAObjectWrapper<AEAContextTraits> {
    var state: _EncryptionContextState { _AABox.get(aaObject) }

    public init(profile: Profile, compressionAlgorithm: ArchiveCompression, compressionBlockSize: Int = 1 << 20) {
        let state = _EncryptionContextState(profile: profile, compressionAlgorithm: compressionAlgorithm, compressionBlockSize: compressionBlockSize)
        super.init(object: _AABox.make(state), owned: true)
    }

    /// Reads the header of an encrypted stream, which Darling can decrypt for the symmetric-key profile only.
    public init?(from stream: ArchiveByteStream) {
        guard let input = stream.openHandle, let header = DarlingAEAHeaderRead(input) else { return nil }
        let state = _EncryptionContextState(
            profile: .hkdf_sha256_aesctr_hmac__symmetric__none, compressionAlgorithm: .lzfse, compressionBlockSize: 1 << 20)
        state.header = header
        super.init(object: _AABox.make(state), owned: true)
    }

    override public init(object aaObject: OpaquePointer, owned aaObjectOwned: Bool) {
        super.init(object: aaObject, owned: aaObjectOwned)
    }

    public var profile: Profile { state.profile }

    public var signatureMode: SignatureMode {
        switch state.profile {
        case .hkdf_sha256_hmac__none__ecdsa_p256, .hkdf_sha256_aesctr_hmac__symmetric__ecdsa_p256,
             .hkdf_sha256_aesctr_hmac__ecdhe_p256__ecdsa_p256:
            return .ecdsa_p256
        default:
            return .none
        }
    }

    public var encryptionMode: EncryptionMode {
        switch state.profile {
        case .hkdf_sha256_aesctr_hmac__symmetric__none, .hkdf_sha256_aesctr_hmac__symmetric__ecdsa_p256: return .symmetric
        case .hkdf_sha256_aesctr_hmac__ecdhe_p256__none, .hkdf_sha256_aesctr_hmac__ecdhe_p256__ecdsa_p256: return .ecdhe_p256
        case .hkdf_sha256_aesctr_hmac__scrypt__none: return .scrypt
        default: return .none
        }
    }

    public var paddingSize: Int {
        get { state.paddingSize }
        set(value) { state.paddingSize = value }
    }

    public var checksumMode: ChecksumMode {
        get { state.checksumMode }
        set(value) { state.checksumMode = value }
    }

    public var compressionAlgorithm: ArchiveCompression {
        get { state.compressionAlgorithm }
        set(value) { state.compressionAlgorithm = value }
    }

    public var compressionBlockSize: Int {
        get { state.compressionBlockSize }
        set(value) { state.compressionBlockSize = value }
    }

    /// The sizes are known once an encrypted stream was written, which Darling cannot do.
    public var rawSize: Int { 0 }
    public var containerSize: Int { 0 }

    public var symmetricKey: SymmetricKey? {
        get { state.symmetricKey }
        set(key) { state.symmetricKey = key }
    }

    public var password: String? {
        get { state.password }
        set(s) { state.password = s }
    }

    public func generateSymmetricKey() throws -> SymmetricKey {
        let key = SymmetricKey(size: .bits256)
        state.symmetricKey = key
        return key
    }

    public func generatePassword() throws -> String {
        let password = SymmetricKey(size: .bits256).withUnsafeBytes { Data($0).base64EncodedString() }
        state.password = password
        return password
    }

    public func setSymmetricKey(_ key: SymmetricKey) throws {
        guard key.bitCount == 256 else { throw ArchiveError.invalidValue }
        state.symmetricKey = key
    }

    public func setPassword(_ password: String) throws {
        state.password = password
    }

    public func setSigningPublicKey(_ key: P256.Signing.PublicKey) throws {
        state.signingPublicKey = key
    }

    public func setSigningPrivateKey(_ key: P256.Signing.PrivateKey) throws {
        state.signingPrivateKey = key
    }

    public func setRecipientPublicKey(_ key: P256.KeyAgreement.PublicKey) throws {
        state.recipientPublicKey = key
    }

    public func setRecipientPrivateKey(_ key: P256.KeyAgreement.PrivateKey) throws {
        state.recipientPrivateKey = key
    }

    public var authData: Data? {
        get { state.authData }
        set(data) { state.authData = data }
    }

    /// Set when an archive is written, which Darling cannot do.
    public var archiveIdentifier: Data? { nil }

    public var signatureEncryptionKey: SymmetricKey? {
        get { state.signatureEncryptionKey }
        set(key) { state.signatureEncryptionKey = key }
    }

    public var mainKey: SymmetricKey? {
        get { state.mainKey }
        set(key) { state.mainKey = key }
    }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension ArchiveEncryptionContext {
    public struct Profile: Equatable, Hashable, RawRepresentable, CustomStringConvertible {
        public static let hkdf_sha256_hmac__none__ecdsa_p256 = Profile(rawValue: 0)
        public static let hkdf_sha256_aesctr_hmac__symmetric__none = Profile(rawValue: 1)
        public static let hkdf_sha256_aesctr_hmac__symmetric__ecdsa_p256 = Profile(rawValue: 2)
        public static let hkdf_sha256_aesctr_hmac__ecdhe_p256__none = Profile(rawValue: 3)
        public static let hkdf_sha256_aesctr_hmac__ecdhe_p256__ecdsa_p256 = Profile(rawValue: 4)
        public static let hkdf_sha256_aesctr_hmac__scrypt__none = Profile(rawValue: 5)

        public var rawValue: UInt32

        public init(rawValue: UInt32) {
            self.rawValue = rawValue
        }

        public var description: String {
            switch self {
            case .hkdf_sha256_hmac__none__ecdsa_p256: return "hkdf_sha256_hmac__none__ecdsa_p256"
            case .hkdf_sha256_aesctr_hmac__symmetric__none: return "hkdf_sha256_aesctr_hmac__symmetric__none"
            case .hkdf_sha256_aesctr_hmac__symmetric__ecdsa_p256: return "hkdf_sha256_aesctr_hmac__symmetric__ecdsa_p256"
            case .hkdf_sha256_aesctr_hmac__ecdhe_p256__none: return "hkdf_sha256_aesctr_hmac__ecdhe_p256__none"
            case .hkdf_sha256_aesctr_hmac__ecdhe_p256__ecdsa_p256: return "hkdf_sha256_aesctr_hmac__ecdhe_p256__ecdsa_p256"
            case .hkdf_sha256_aesctr_hmac__scrypt__none: return "hkdf_sha256_aesctr_hmac__scrypt__none"
            default: return String(rawValue)
            }
        }

        public typealias RawValue = UInt32
    }

    public struct EncryptionMode: Equatable, Hashable, RawRepresentable, CustomStringConvertible {
        public static let none = EncryptionMode(rawValue: 0)
        public static let symmetric = EncryptionMode(rawValue: 1)
        public static let ecdhe_p256 = EncryptionMode(rawValue: 2)
        public static let scrypt = EncryptionMode(rawValue: 3)

        public var rawValue: UInt32

        public init(rawValue: UInt32) {
            self.rawValue = rawValue
        }

        public var description: String {
            switch self {
            case .none: return "none"
            case .symmetric: return "symmetric"
            case .ecdhe_p256: return "ecdhe_p256"
            case .scrypt: return "scrypt"
            default: return String(rawValue)
            }
        }

        public typealias RawValue = UInt32
    }

    public struct ChecksumMode: Equatable, Hashable, RawRepresentable, CustomStringConvertible {
        public static let none = ChecksumMode(rawValue: 0)
        public static let murmurhash64 = ChecksumMode(rawValue: 1)
        public static let sha256 = ChecksumMode(rawValue: 2)

        public var rawValue: UInt32

        public init(rawValue: UInt32) {
            self.rawValue = rawValue
        }

        public var description: String {
            switch self {
            case .none: return "none"
            case .murmurhash64: return "murmurhash64"
            case .sha256: return "sha256"
            default: return String(rawValue)
            }
        }

        public typealias RawValue = UInt32
    }

    public struct SignatureMode: Equatable, Hashable, RawRepresentable, CustomStringConvertible {
        public static let none = SignatureMode(rawValue: 0)
        public static let ecdsa_p256 = SignatureMode(rawValue: 1)

        public var rawValue: UInt32

        public init(rawValue: UInt32) {
            self.rawValue = rawValue
        }

        public var description: String {
            switch self {
            case .none: return "none"
            case .ecdsa_p256: return "ecdsa_p256"
            default: return String(rawValue)
            }
        }

        public typealias RawValue = UInt32
    }

    /// Not implemented: Darling cannot sign an encrypted stream.
    public static func sign(encryptedStream: ArchiveByteStream, encryptionContext context: ArchiveEncryptionContext) throws {
        throw ArchiveError.invalidValue
    }

    /// Attribute encryption is not implemented.
    @available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
    public func decryptAttributes() -> Bool {
        false
    }
}

@available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *)
extension ArchiveByteStream {
    /// Not implemented: Darling cannot encrypt, so this returns nil.
    @available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
    public static func encryptionStream(
        writingTo encryptedStream: ArchiveByteStream, encryptionContext context: ArchiveEncryptionContext,
        flags: ArchiveFlags = [], threadCount: Int = 0
    ) -> ArchiveByteStream? {
        nil
    }

    /// Not implemented, see `encryptionStream(writingTo:...)`.
    @available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
    public static func encryptionStream(
        appendingTo encryptedStream: ArchiveByteStream, encryptionContext context: ArchiveEncryptionContext,
        flags: ArchiveFlags = [], threadCount: Int = 0
    ) -> ArchiveByteStream? {
        nil
    }

    /// Decrypts a stream of the symmetric-key profile, with the key set on `context`.
    @available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
    public static func decryptionStream(
        readingFrom encryptedStream: ArchiveByteStream, encryptionContext context: ArchiveEncryptionContext,
        flags: ArchiveFlags = [], threadCount: Int = 0
    ) -> ArchiveByteStream? {
        guard let input = encryptedStream.openHandle, let header = context.state.header, let key = context.state.symmetricKey,
              let threads = CInt(exactly: threadCount) else {
            return nil
        }
        let decrypted = key.withUnsafeBytes { bytes in
            DarlingAEADecryptionOpen(input, header, bytes.baseAddress, bytes.count, flags.rawValue, threads)
        }
        return decrypted.map { ArchiveByteStream($0, source: encryptedStream) }
    }

    /// Not implemented: Darling's decryption streams are sequential, so this returns nil.
    @available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
    public static func randomAccessDecryptionStream(
        readingFrom encryptedStream: ArchiveByteStream, encryptionContext context: ArchiveEncryptionContext,
        allocationLimit: Int = Int.max, flags: ArchiveFlags = [], threadCount: Int = 0
    ) -> ArchiveByteStream? {
        nil
    }

    /// Closes the stream; the context's sizes are not updated (Darling cannot write encrypted streams).
    @available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
    public func close(updatingContext context: ArchiveEncryptionContext) throws {
        try close()
    }
}
