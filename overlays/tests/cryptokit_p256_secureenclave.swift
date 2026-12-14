// CryptoKit.framework under Darling: the paths that Xcode takes. P-256 ECDSA sign and verify through the data and the
// digest overloads (SwiftPM, Notarization, XcodeCloudKit), SHA-256 against a published vector, the raw, x9.63 and DER
// representations that those clients read, and the SecureEnclave declarations that XcodeCloudKit binds, which must
// report that there is no Secure Enclave instead of failing to load.
//
// SHA-256 of "abc": NIST FIPS 180-4 example, https://csrc.nist.gov/pubs/fips/180-4/upd1/final
import CryptoKit
import Foundation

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
check(dataSignature.rawRepresentation.count == 64, "raw signature is 64 bytes")
check(publicKey.isValidSignature(dataSignature, for: message), "signature over the data verifies")
check(publicKey.isValidSignature(dataSignature, for: SHA256.hash(data: message)),
      "the same signature verifies against the SHA-256 digest")
let digestSignature = try signing.signature(for: SHA256.hash(data: message))
check(publicKey.isValidSignature(digestSignature, for: message), "signature over the digest verifies for the data")
check(!publicKey.isValidSignature(dataSignature, for: Data("abd".utf8)), "signature does not verify for other data")

let otherKey = P256.Signing.PrivateKey().publicKey
check(!otherKey.isValidSignature(dataSignature, for: message), "signature does not verify under another key")

let x963 = publicKey.x963Representation
check(x963.count == 65 && x963.first == 0x04, "x9.63 public key is 65 bytes starting 0x04")
let reloaded = try P256.Signing.PublicKey(x963Representation: x963)
check(reloaded.isValidSignature(dataSignature, for: message), "public key reloaded from x9.63 verifies")
check(publicKey.rawRepresentation.count == 64, "raw public key is 64 bytes")
let der = try P256.Signing.ECDSASignature(derRepresentation: dataSignature.derRepresentation)
check(der.rawRepresentation == dataSignature.rawRepresentation, "DER signature round trip")

let fromPEM = try P256.Signing.PrivateKey(pemRepresentation: signing.pemRepresentation)
check(fromPEM.publicKey.rawRepresentation == publicKey.rawRepresentation, "private key PEM round trip")
let fromX963 = try P256.Signing.PrivateKey(x963Representation: signing.x963Representation)
check(fromX963.publicKey.rawRepresentation == publicKey.rawRepresentation, "private key x9.63 round trip")
let compact = P256.Signing.PrivateKey(compactRepresentable: true)
check(compact.publicKey.rawRepresentation.count == 64, "init(compactRepresentable:) makes a key")

// SecureEnclave: no hardware, so unavailable and the initializers throw.
check(!SecureEnclave.isAvailable, "SecureEnclave.isAvailable is false")
var enclaveThrew = false
do { _ = try SecureEnclave.P256.Signing.PrivateKey() } catch { enclaveThrew = true }
check(enclaveThrew, "SecureEnclave.P256.Signing.PrivateKey() throws")
enclaveThrew = false
do { _ = try SecureEnclave.P256.Signing.PrivateKey(dataRepresentation: Data(), authenticationContext: nil) } catch { enclaveThrew = true }
check(enclaveThrew, "SecureEnclave.P256.Signing.PrivateKey(dataRepresentation:) throws")

print(failures == 0 ? "PASS: cryptokit_p256_secureenclave" : "FAIL: cryptokit_p256_secureenclave, \(failures) checks failed")
exit(failures == 0 ? 0 : 1)
