// ComparisonResult is Codable through the Foundation overlay, under Darling.
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let values: [ComparisonResult] = [.orderedAscending, .orderedSame, .orderedDescending]
do {
    let data = try JSONEncoder().encode(values)
    check(String(decoding: data, as: UTF8.self) == "[-1,0,1]", "encodes the raw values")
    check(try JSONDecoder().decode([ComparisonResult].self, from: data) == values, "decodes what it encoded")
} catch {
    check(false, "coding threw \(error)")
}
exit(failures == 0 ? 0 : 1)
