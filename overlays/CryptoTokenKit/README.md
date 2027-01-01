# CryptoTokenKit overlay

The `TKSmartCard` `send(ins:...)` and `withSession` wrappers, unmodified.
Sources: `stdlib/public/Darwin/CryptoTokenKit` at the tag `swift-5.2.2-RELEASE` (Apache License 2.0 with Runtime Library Exception), headers kept. Built only when the main repository lists
`CryptoTokenKit` in `DARLING_SWIFT_SDK_OVERLAYS`. The test calls no card: it looks the mangled names up with `dlsym`, since calls bind lazily. `../tests/cryptotokenkit.exports` lists the exports.
