// ModelCatalog answers as a Mac without any model: lookups find nothing, requests throw, no update comes.
import Dispatch
import Foundation
import ModelCatalog

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func missingAsset(_ body: () throws -> Void) -> String? {
    do { try body() } catch CatalogErrors.AssetErrors.failedToFindAsset(let identifier) {
        return identifier
    } catch {}
    return nil
}

enum TestAsset: CatalogAssetProtocol {
    var version: AssetVersion { switch self {} }
    var reportedDownloadSize: Int64 { switch self {} }
    var description: String { switch self {} }
}

struct TestResource: AssetBackedResource {
    let id: String
    var subscription: AssetSubscription {
        Catalog.Resource.TokenInputDenyList.CodeIntelligenceBaseInputDenyList().subscription
    }
    func fetchAsset() throws -> TestAsset { throw CatalogErrors.AssetErrors.failedToFindAsset(id) }
}

func use<R: AssetBackedResource>(_ resource: R, _ label: String) {
    check(missingAsset { _ = try resource.fetchAsset() } == resource.id, "\(label): no asset")
    if case .unknown = resource.subscription.status() {
        check(true, "\(label): status not available")
    } else {
        check(false, "\(label): status not available")
    }
}

let client = CatalogClient()
do {
    check(try client.resource(for: "a") == nil, "no resource")
    check(try client.resourceBundle(for: "a") == nil, "no bundle")
} catch {
    check(false, "lookups do not throw")
}
check(missingAsset { _ = try Catalog.requestResource(identifier: "b") } == "b", "request throws")
check(missingAsset { _ = try Catalog.releaseResource(identifier: "c") } == "c", "release throws")
let key = RequestResourcesKey(rawValue: "d")!
check(key.rawValue == "d", "a key keeps its text")
check(missingAsset { try client.requestResources(for: key) } == "d", "requesting by key throws")
check(missingAsset { try client.releaseResources(for: key) } == "d", "releasing by key throws")

use(Catalog.Resource.TokenInputDenyList.CodeIntelligenceBaseInputDenyList(), "input deny list")
use(Catalog.Resource.TokenOutputDenyList.CodeIntelligenceBaseOutputDenyList(), "output deny list")

let own: Any = TestResource(id: "e")
if let resource = own as? any AssetBackedResource {
    use(resource, "own resource")
} else {
    check(false, "cast to AssetBackedResource")
}
func assetType<R: AssetBackedResource>(_: R.Type) -> any CatalogAssetProtocol.Type { R.CatalogAssetType.self }
check(assetType(TestResource.self) == TestAsset.self, "associated asset type")

check(missingAsset { _ = try Catalog.requestDownload(for: [TestResource(id: "f")], on: nil) } == "f", "download throws")
var updates = 0
for await _ in try Catalog.monitorUpdates(for: [TestResource(id: "g")], on: .main) { updates += 1 }
check(updates == 0, "update stream is empty")

check(String(reflecting: type(of: client)) == "ModelCatalog.CatalogClient", "class metadata")
if case .pending(.stalled) = AssetSubscriptionStatus.pending(.stalled) {
    check(true, "enum payload")
} else {
    check(false, "enum payload")
}
if case .success(let identifier) = CatalogResourceResult.success("h") {
    check(identifier == "h", "result payload")
} else {
    check(false, "result payload")
}
check(MemoryLayout<AssetBackedLLMBundle>.size == 0 && MemoryLayout<RequestDownloadProgressInformation>.size > 0
    && MemoryLayout<AssetVersion>.size == MemoryLayout<String>.size, "struct metadata")

if failures == 0 { print("PASS: modelcatalog") }
exit(failures == 0 ? 0 : 1)
