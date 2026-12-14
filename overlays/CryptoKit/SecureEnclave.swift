// Copyright (C) 2026 Lubos Dolezel
//
// The Secure Enclave API of CryptoKit, for a system that has no Secure Enclave. swift-crypto has no equivalent, and
// applications (Xcode's XcodeCloudKit and XcodeCloudCombineAPI among them) bind these symbols at load time even when
// they only ever ask `SecureEnclave.isAvailable` first. The declarations follow the public CryptoKit.swiftinterface of
// the macOS SDK, so the mangled names equal the ones those applications import.
//
// Behaviour: `isAvailable` is false, as on a Mac without a Secure Enclave, and both initializers throw, so no key
// exists and the members that need one are unreachable. The error is INFERRED, not observed: Apple documents no
// error for this case, so it is `underlyingCoreCryptoError` carrying errSecUnimplemented (-4).
//
// LAContext comes from the _SwiftCryptoKitOverlayShims module (shims/CryptoKitOverlayShims.h), because the SDK has no
// module map for LocalAuthentication.

import Foundation
import _SwiftCryptoKitOverlayShims
import Security

@available(macOS 10.15, *)
public enum SecureEnclave: Sendable {
    public static var isAvailable: Bool { false }

    // errSecUnimplemented
    private static var unavailableError: CryptoKitError { .underlyingCoreCryptoError(error: -4) }

    public enum P256: Sendable {
        public enum Signing: Sendable {
            public struct PrivateKey: Sendable {
                public let publicKey: CryptoKit.P256.Signing.PublicKey
                public let dataRepresentation: Data

                public init(dataRepresentation: Data, authenticationContext: LAContext? = nil) throws {
                    throw SecureEnclave.unavailableError
                }

                public init(
                    compactRepresentable: Bool = true,
                    accessControl: SecAccessControl = SecAccessControlCreateWithFlags(
                        nil, kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly, [], nil)!,
                    authenticationContext: LAContext? = nil
                ) throws {
                    throw SecureEnclave.unavailableError
                }
            }
        }

        public enum KeyAgreement: Sendable {
            public struct PrivateKey: Sendable {
                public let publicKey: CryptoKit.P256.KeyAgreement.PublicKey
                public let dataRepresentation: Data

                public init(dataRepresentation: Data, authenticationContext: LAContext? = nil) throws {
                    throw SecureEnclave.unavailableError
                }

                public init(
                    compactRepresentable: Bool = true,
                    accessControl: SecAccessControl = SecAccessControlCreateWithFlags(
                        nil, kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly, [], nil)!,
                    authenticationContext: LAContext? = nil
                ) throws {
                    throw SecureEnclave.unavailableError
                }
            }
        }
    }
}

@available(macOS 10.15, *)
extension SecureEnclave.P256.KeyAgreement.PrivateKey: DiffieHellmanKeyAgreement {
    public typealias PublicKey = CryptoKit.P256.KeyAgreement.PublicKey

    public func sharedSecretFromKeyAgreement(with publicKeyShare: CryptoKit.P256.KeyAgreement.PublicKey) throws
        -> SharedSecret
    {
        throw SecureEnclave.unavailableError
    }
}

@available(macOS 14.0, *)
extension SecureEnclave.P256.KeyAgreement.PrivateKey: HPKEDiffieHellmanPrivateKey {}

@available(macOS 10.15, *)
extension SecureEnclave.P256.Signing.PrivateKey {
    public func signature<D: Digest>(for digest: D) throws -> CryptoKit.P256.Signing.ECDSASignature {
        throw SecureEnclave.unavailableError
    }
}

@available(macOS 10.15, *)
extension SecureEnclave.P256.Signing.PrivateKey {
    public func signature<D: DataProtocol>(for data: D) throws -> CryptoKit.P256.Signing.ECDSASignature {
        throw SecureEnclave.unavailableError
    }
}
