// Copyright (C) 2026 Lubos Dolezel
//
// AppState.framework. Build it against the overlay module directory and link the installed AppState binary like the
// other overlay tests; it prints one line per check and PASS when all hold.
import AppState

var failures = 0
func check(_ name: String, _ ok: Bool) {
    if ok { print("ok: \(name)") } else { print("FAIL: \(name)"); failures += 1 }
}

final class Logger: RegulatoryLogger {}

// The size that macOS gives each existential: 40 bytes without a class bound, 16 with one.
check("size of any AppStateDataSource", MemoryLayout<any AppStateDataSource>.size == 40)
check("size of any DeviceAppFetcher", MemoryLayout<any DeviceAppFetcher>.size == 40)
check("size of any UpdateRegistry", MemoryLayout<(any UpdateRegistry)>.size == 40)
check("size of any RegulatoryLogger", MemoryLayout<any RegulatoryLogger>.size == 40)

var sources: [any AppStateDataSource] = [DefaultAppStateDataSource(), WaitingAppStateDataSource()]

weak var registry: DeviceUpdateRegistry?
weak var logger: Logger?
for (query, store) in [(DeviceAppQuery.allStoreApps, AppStoreType.mac), (.betaApps, .default)] {
    let strongLogger = Logger()
    let strongRegistry = DeviceUpdateRegistry()
    logger = strongLogger
    registry = strongRegistry
    sources.append(DeviceAppStateDataSource(query: query, fetcher: ASDDeviceAppFetcher(regulatoryLogger: strongLogger),
                                            updateRegistry: strongRegistry, store: store))
}
check("a device source keeps its update registry", registry != nil)
check("a device source keeps its fetcher and the fetcher its logger", logger != nil)
sources.removeAll()
check("releasing the sources releases the registry and the logger", registry == nil && logger == nil)
_ = DeviceAppStateDataSource(query: .allStoreApps, fetcher: ASDDeviceAppFetcher(regulatoryLogger: nil),
                             updateRegistry: nil, store: .default)
_ = App.Kind.store

print(failures == 0 ? "PASS" : "FAIL: \(failures) checks")
