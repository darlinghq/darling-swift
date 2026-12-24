# SafariServices overlay

`SFSafariServicesAvailable(_:)`, unmodified, with `SafariServicesOverlayShims.h` in `../shims/`.
Sources: `stdlib/public/Darwin/SafariServices` and `stdlib/public/SwiftShims` at the tag `swift-5.2.2-RELEASE` (Apache License 2.0 with Runtime Library Exception), headers kept. Built only when the main repository lists
`SafariServices` in `DARLING_SWIFT_SDK_OVERLAYS`; it needs `SafariServices/SFSwiftOverlaySupport.h` from that repository.
The function reads `_SFSafariServicesAvailable` and `_SFSafariServicesVersion`, which Darling does not define: it has no
Safari. Both stay weak imports resolved by flat lookup (`ld -U`), so their addresses are null and the function answers
false for every version. `../tests/safariservices.swift` checks that and `../tests/safariservices.exports` lists the exports.
