// SuppressedPresentation of the private PreviewsServicesUI, under Darling. The raw values are Darling's own.
import PreviewsServicesUI

let all: [SuppressedPresentation] = [.unknown, .appModal, .child, .colorPicker, .documentBrowser, .documentPicker,
                                     .fontPicker, .printPanel, .sceneActivation, .shareSheet, .sheet]
var failures: [String] = []
if Set(all).count != 11 { failures.append("the cases are not distinct") }
for one in all where SuppressedPresentation(rawValue: one.rawValue) != one {
    failures.append("\(one) does not come back from its raw value")
}
if SuppressedPresentation(rawValue: "no such case") != nil { failures.append("an unknown raw value gives a case") }
if !failures.isEmpty { fatalError(failures.joined(separator: "; ")) }
print("PASS")
