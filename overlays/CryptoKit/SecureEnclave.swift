// Copyright (C) 2026 Lubos Dolezel
//
// The Secure Enclave API of CryptoKit, for a system that has no Secure Enclave. swift-crypto has no equivalent, and
// images that Apple ships bind these symbols at load time even when they only ever ask `SecureEnclave.isAvailable`
// first (Xcode's XcodeCloudKit and XcodeCloudCombineAPI, and the cached system frameworks).
//
// Two sources for the declarations. The P256 types, `isAvailable` and the initializers with defaults follow the public
// CryptoKit.swiftinterface of the macOS SDK. The rest (the P384 and Curve25519 types, the `parameters:` and
// `from: SecKey` initializers, `signature(for:)` of those types) is not in any public interface: it is INFERRED from the
// mangled names that a dyld run of Xcode recorded (exports the loaded images expected that no Darling image defined), as overlays/Symbols does, so only what the
// names show is declared, with the property types the protocol conformances need. Mangled names equal Apple's;
// argument labels and result types come from the demangled names.
//
// Behaviour: `isAvailable` is false, as on a Mac without a Secure Enclave, and every initializer throws, so no key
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
    fileprivate static var unavailableError: CryptoKitError { .underlyingCoreCryptoError(error: -4) }

    public enum P256: Sendable {
        public enum Signing: Sendable {
            public struct PrivateKey: Sendable {
                public let publicKey: CryptoKit.P256.Signing.PublicKey
                public let dataRepresentation: Data

                public init(dataRepresentation: Data, authenticationContext: LAContext? = nil) throws {
                    throw SecureEnclave.unavailableError
                }

                public init(
                    dataRepresentation: Data, parameters: [String: AnyObject]?, authenticationContext: LAContext?
                ) throws {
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
                    dataRepresentation: Data, parameters: [String: AnyObject]?, authenticationContext: LAContext?
                ) throws {
                    throw SecureEnclave.unavailableError
                }

                public init(from key: SecKey) throws {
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

    public enum P384: Sendable {
        public enum Signing: Sendable {
            public struct PrivateKey: Sendable {
                public let publicKey: CryptoKit.P384.Signing.PublicKey
                public let dataRepresentation: Data

                public init(dataRepresentation: Data, authenticationContext: LAContext?) throws {
                    throw SecureEnclave.unavailableError
                }

                public init(
                    dataRepresentation: Data, parameters: [String: AnyObject]?, authenticationContext: LAContext?
                ) throws {
                    throw SecureEnclave.unavailableError
                }
            }
        }

        public enum KeyAgreement: Sendable {
            public struct PrivateKey: Sendable {
                public let publicKey: CryptoKit.P384.KeyAgreement.PublicKey
                public let dataRepresentation: Data

                public init(
                    dataRepresentation: Data, parameters: [String: AnyObject]?, authenticationContext: LAContext?
                ) throws {
                    throw SecureEnclave.unavailableError
                }

                public init(from key: SecKey) throws {
                    throw SecureEnclave.unavailableError
                }
            }
        }
    }

    public enum Curve25519: Sendable {
        public enum Signing: Sendable {
            public struct PrivateKey: Sendable {
                public let publicKey: CryptoKit.Curve25519.Signing.PublicKey
                public let dataRepresentation: Data

                public init(
                    dataRepresentation: Data, parameters: [String: AnyObject]?, authenticationContext: LAContext?
                ) throws {
                    throw SecureEnclave.unavailableError
                }

                public init(from key: SecKey) throws {
                    throw SecureEnclave.unavailableError
                }
            }
        }

        public enum KeyAgreement: Sendable {
            public struct PrivateKey: Sendable {
                public let publicKey: CryptoKit.Curve25519.KeyAgreement.PublicKey
                public let dataRepresentation: Data

                public init(
                    dataRepresentation: Data, parameters: [String: AnyObject]?, authenticationContext: LAContext?
                ) throws {
                    throw SecureEnclave.unavailableError
                }

                public init(from key: SecKey) throws {
                    throw SecureEnclave.unavailableError
                }
            }
        }
    }
}

// signature(for:): no key can exist, so these are unreachable.
@available(macOS 10.15, *)
extension SecureEnclave.P256.Signing.PrivateKey {
    public func signature<D: Digest>(for digest: D) throws -> CryptoKit.P256.Signing.ECDSASignature {
        throw SecureEnclave.unavailableError
    }

    public func signature<D: DataProtocol>(for data: D) throws -> CryptoKit.P256.Signing.ECDSASignature {
        throw SecureEnclave.unavailableError
    }
}

extension SecureEnclave.P384.Signing.PrivateKey {
    public func signature<D: DataProtocol>(for data: D) throws -> CryptoKit.P384.Signing.ECDSASignature {
        throw SecureEnclave.unavailableError
    }
}

extension SecureEnclave.Curve25519.Signing.PrivateKey {
    public func signature<D: DataProtocol>(for data: D) throws -> Data {
        throw SecureEnclave.unavailableError
    }
}

// Key agreement: the DiffieHellmanKeyAgreement and HPKEDiffieHellmanPrivateKey conformances of the key agreement types.
@available(macOS 10.15, *)
extension SecureEnclave.P256.KeyAgreement.PrivateKey: DiffieHellmanKeyAgreement {
    public typealias PublicKey = CryptoKit.P256.KeyAgreement.PublicKey

    public func sharedSecretFromKeyAgreement(with publicKeyShare: CryptoKit.P256.KeyAgreement.PublicKey) throws
        -> SharedSecret
    {
        throw SecureEnclave.unavailableError
    }
}

extension SecureEnclave.P384.KeyAgreement.PrivateKey: DiffieHellmanKeyAgreement {
    public typealias PublicKey = CryptoKit.P384.KeyAgreement.PublicKey

    public func sharedSecretFromKeyAgreement(with publicKeyShare: CryptoKit.P384.KeyAgreement.PublicKey) throws
        -> SharedSecret
    {
        throw SecureEnclave.unavailableError
    }
}

extension SecureEnclave.Curve25519.KeyAgreement.PrivateKey: DiffieHellmanKeyAgreement {
    public typealias PublicKey = CryptoKit.Curve25519.KeyAgreement.PublicKey

    public func sharedSecretFromKeyAgreement(with publicKeyShare: CryptoKit.Curve25519.KeyAgreement.PublicKey) throws
        -> SharedSecret
    {
        throw SecureEnclave.unavailableError
    }
}

@available(macOS 14.0, *)
extension SecureEnclave.P256.KeyAgreement.PrivateKey: HPKEDiffieHellmanPrivateKey {}
@available(macOS 14.0, *)
extension SecureEnclave.P384.KeyAgreement.PrivateKey: HPKEDiffieHellmanPrivateKey {}
@available(macOS 14.0, *)
extension SecureEnclave.Curve25519.KeyAgreement.PrivateKey: HPKEDiffieHellmanPrivateKey {}
