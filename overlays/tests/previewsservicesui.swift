// SuppressedPresentation of the private PreviewsServicesUI, under Darling. The raw values are Darling's own.
import PreviewsServicesUI

let all: [SuppressedPresentation] = [.unknown, .appModal, .child, .colorPicker, .documentBrowser, .documentPicker,
                                     .fontPicker, .printPanel, .sceneActivation, .shareSheet, .sheet]
var failures = 0
if Set(all).count != 11 { print("FAIL: the cases are not distinct"); failures += 1 }
for one in all where SuppressedPresentation(rawValue: one.rawValue) != one {
    print("FAIL: \(one) does not come back from its raw value"); failures += 1
}
if SuppressedPresentation(rawValue: "no such case") != nil { print("FAIL: an unknown raw value gives a case"); failures += 1 }
print(failures == 0 ? "PASS" : "FAIL")
if failures != 0 { fatalError() }
