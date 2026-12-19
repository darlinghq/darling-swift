// CryptoKit.framework under Darling: the paths that Xcode takes. P-256 ECDSA signing through the data and the digest
// overloads (SwiftPM, Notarization, XcodeCloudKit) and the private key initializers they call (PEM, x9.63,
// compactRepresentable), SHA-256 against a published vector, and the SecureEnclave declarations that Apple's images
// bind, which must report that there is no Secure Enclave, with one exact error, instead of failing to load.
// cryptokit_kat_curves.swift covers verification against the RFC vectors, DER and the key sizes, and
// cryptokit_smoke.swift covers SHA-256, so none of that is repeated here beyond the one SHA-256 vector.
//
// SHA-256 of "abc": NIST FIPS 180-4 example, https://csrc.nist.gov/pubs/fips/180-4/upd1/final
import CryptoKit
import Foundation
import Security

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func hex<S: Sequence>(_ bytes: S) -> String where S.Element == UInt8 {
    bytes.map { String(format: "%02x", $0) }.joined()
}

let message = Data("abc".utf8)
check(hex(SHA256.hash(data: message)) == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
      "SHA256 of \"abc\" (FIPS 180-4)")

let signing = P256.Signing.PrivateKey()
let publicKey = signing.publicKey
let dataSignature = try signing.signature(for: message)
check(publicKey.isValidSignature(dataSignature, for: message), "signature over the data verifies")
let digestSignature = try signing.signature(for: SHA256.hash(data: message))
check(publicKey.isValidSignature(digestSignature, for: message), "signature over the digest verifies for the data")
check(!publicKey.isValidSignature(dataSignature, for: Data("abd".utf8)), "signature does not verify for other data")
check(!P256.Signing.PrivateKey().publicKey.isValidSignature(dataSignature, for: message),
      "signature does not verify under another key")

let fromPEM = try P256.Signing.PrivateKey(pemRepresentation: signing.pemRepresentation)
check(fromPEM.publicKey.rawRepresentation == publicKey.rawRepresentation, "private key PEM round trip")
let fromX963 = try P256.Signing.PrivateKey(x963Representation: signing.x963Representation)
check(fromX963.publicKey.rawRepresentation == publicKey.rawRepresentation, "private key x9.63 round trip")
check(P256.Signing.PrivateKey(compactRepresentable: true).publicKey.rawRepresentation.count == 64,
      "init(compactRepresentable:) makes a key")

// SecureEnclave: no hardware, so unavailable and every initializer throws the same error.
let unavailable = CryptoKitError.underlyingCoreCryptoError(error: -4)
func throwsUnavailable(_ label: String, _ body: () throws -> Void) {
    do {
        try body()
        check(false, "\(label) throws")
    } catch {
        check((error as? CryptoKitError) == unavailable, "\(label) throws underlyingCoreCryptoError(-4), got \(error)")
    }
}

check(!SecureEnclave.isAvailable, "SecureEnclave.isAvailable is false")
let data = Data()
let parameters: [String: AnyObject]? = nil
throwsUnavailable("SecureEnclave.P256.Signing.PrivateKey()") { _ = try SecureEnclave.P256.Signing.PrivateKey() }
throwsUnavailable("SecureEnclave.P256.Signing.PrivateKey(dataRepresentation:)") {
    _ = try SecureEnclave.P256.Signing.PrivateKey(dataRepresentation: data, authenticationContext: nil)
}
throwsUnavailable("SecureEnclave.P256.Signing.PrivateKey(dataRepresentation:parameters:)") {
    _ = try SecureEnclave.P256.Signing.PrivateKey(dataRepresentation: data, parameters: parameters, authenticationContext: nil)
}
throwsUnavailable("SecureEnclave.P256.KeyAgreement.PrivateKey()") { _ = try SecureEnclave.P256.KeyAgreement.PrivateKey() }
throwsUnavailable("SecureEnclave.P256.KeyAgreement.PrivateKey(dataRepresentation:)") {
    _ = try SecureEnclave.P256.KeyAgreement.PrivateKey(dataRepresentation: data, authenticationContext: nil)
}
throwsUnavailable("SecureEnclave.P256.KeyAgreement.PrivateKey(dataRepresentation:parameters:)") {
    _ = try SecureEnclave.P256.KeyAgreement.PrivateKey(dataRepresentation: data, parameters: parameters, authenticationContext: nil)
}
throwsUnavailable("SecureEnclave.P384.Signing.PrivateKey(dataRepresentation:)") {
    _ = try SecureEnclave.P384.Signing.PrivateKey(dataRepresentation: data, authenticationContext: nil)
}
throwsUnavailable("SecureEnclave.P384.Signing.PrivateKey(dataRepresentation:parameters:)") {
    _ = try SecureEnclave.P384.Signing.PrivateKey(dataRepresentation: data, parameters: parameters, authenticationContext: nil)
}
throwsUnavailable("SecureEnclave.P384.KeyAgreement.PrivateKey(dataRepresentation:parameters:)") {
    _ = try SecureEnclave.P384.KeyAgreement.PrivateKey(dataRepresentation: data, parameters: parameters, authenticationContext: nil)
}
throwsUnavailable("SecureEnclave.Curve25519.Signing.PrivateKey(dataRepresentation:parameters:)") {
    _ = try SecureEnclave.Curve25519.Signing.PrivateKey(dataRepresentation: data, parameters: parameters, authenticationContext: nil)
}
throwsUnavailable("SecureEnclave.Curve25519.KeyAgreement.PrivateKey(dataRepresentation:parameters:)") {
    _ = try SecureEnclave.Curve25519.KeyAgreement.PrivateKey(dataRepresentation: data, parameters: parameters, authenticationContext: nil)
}

// init(from: SecKey): a key made by SecKeyCreateRandomKey would need Security's SecKey support, which Darling has not
// shown here, so it is only compiled, not called.
_ = { (key: SecKey) throws in
    _ = try SecureEnclave.P256.KeyAgreement.PrivateKey(from: key)
    _ = try SecureEnclave.P384.KeyAgreement.PrivateKey(from: key)
    _ = try SecureEnclave.Curve25519.Signing.PrivateKey(from: key)
    _ = try SecureEnclave.Curve25519.KeyAgreement.PrivateKey(from: key)
}

print(failures == 0 ? "PASS: cryptokit_p256_secureenclave" : "FAIL: cryptokit_p256_secureenclave, \(failures) checks failed")
exit(failures == 0 ? 0 : 1)
