// CryptoTokenKit overlay: the three TKSmartCard methods are exported (no card is needed: they are not called).
// Exits non-zero on failure.

import CryptoTokenKit
import Foundation

var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

func use(_ card: TKSmartCard) throws {
	card.send(ins: 0xa4, p1: 4, p2: 0) { _, _, _ in }
	_ = try card.send(ins: 0xa4, p1: 4, p2: 0)
	_ = try card.withSession { 1 }
}

// Calls bind lazily, so linking them does not show that the functions exist: look their names up.
let overlay = dlopen("/usr/lib/swift/libswiftCryptoTokenKit.dylib", RTLD_NOW)
check(overlay != nil, "libswiftCryptoTokenKit loads")
for name in [
	"$sSo11TKSmartCardC14CryptoTokenKitE4send3ins2p12p24data2le5replyys5UInt8V_A2L10Foundation4DataVSgSiSgyAP_s6UInt16Vs5Error_pSgtctF",
	"$sSo11TKSmartCardC14CryptoTokenKitE4send3ins2p12p24data2les6UInt16V2sw_10Foundation4DataV8responsets5UInt8V_A2RAOSgSiSgtKF",
	"$sSo11TKSmartCardC14CryptoTokenKitE11withSessionyxxyKcKlF",
] {
	check(overlay != nil && dlsym(overlay, name) != nil, name)
}

exit(failures == 0 ? 0 : 1)
