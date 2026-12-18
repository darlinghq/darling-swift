// NSItemProvider.loadDataRepresentation(for:completionHandler:) from the UniformTypeIdentifiers overlay.
// When the provider's Foundation implements data loading, the call is forwarded and registered NSData round-trips.
// Otherwise (Darling's Foundation today) the documented failure is the contract: no data, an NSItemProviderErrorDomain
// "item unavailable" error, and a finished progress. The test prints which path ran.
import Foundation
import UniformTypeIdentifiers

let marker = "SMALLGAPS_UTI_ITEMPROVIDER_MARKER_7c3e"
var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

let selector = Selector(("loadDataRepresentationForTypeIdentifier:completionHandler:"))
let provider = NSItemProvider(item: nil, typeIdentifier: nil)
let foundationLoads = provider.responds(to: selector)
print("path: \(foundationLoads ? "Foundation loadDataRepresentationForTypeIdentifier" : "item-unavailable fallback")")
let done = DispatchSemaphore(value: 0)
nonisolated(unsafe) var gotData: Data? = Data()
nonisolated(unsafe) var gotError: NSError?
let progress = provider.loadDataRepresentation(for: .png) { data, error in
	gotData = data
	gotError = error as NSError?
	done.signal()
}
check(done.wait(timeout: .now() + 5) == .success, "completion handler runs")
check(gotData == nil && gotError != nil, "no data and an error for a provider without representations")
if !foundationLoads {
	check(gotError?.domain() == "NSItemProviderErrorDomain" && gotError?.code() == -1000, "item unavailable error")
	check(progress.isFinished, "progress is finished")
} else {
	// Foundation can load data: a provider holding NSData for a type returns the bytes.
	let bytes = Data([1, 2, 3, 4, 5])
	let holder = NSItemProvider(item: bytes as NSData, typeIdentifier: UTType.png.identifier)
	let loaded = DispatchSemaphore(value: 0)
	nonisolated(unsafe) var loadedData: Data?
	_ = holder.loadDataRepresentation(for: .png) { data, _ in
		loadedData = data
		loaded.signal()
	}
	check(loaded.wait(timeout: .now() + 5) == .success, "load handler runs for a provider with data")
	check(loadedData == bytes, "loaded bytes equal the registered NSData")
}
print(marker)
exit(failures == 0 ? 0 : 1)
