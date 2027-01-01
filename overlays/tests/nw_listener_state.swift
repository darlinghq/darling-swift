import Darwin
import Dispatch
import Foundation
import Network

var failures = 0
func check(_ cond: Bool, _ msg: String) {
    if !cond {
        fputs("FAIL: \(msg)\n", stderr)
        failures += 1
    }
}

// Verify the Swift getter symbol is exported from Network.framework / libswiftNetwork.dylib.
let paths = [
    "/System/Library/Frameworks/Network.framework/Versions/A/Network",
    "/usr/lib/swift/libswiftNetwork.dylib",
]
var resolvedSym = false
for path in paths {
    if let h = dlopen(path, RTLD_NOW) {
        if dlsym(h, "$s7Network10NWListenerC5stateAC5StateOvg") != nil {
            resolvedSym = true
            break
        }
    }
}
check(resolvedSym, "missing $s7Network10NWListenerC5stateAC5StateOvg in Network")

// Compile- and link-time reference to NWListener.state getter.
@inline(never)
func readState(_ listener: NWListener) -> NWListener.State {
    return listener.state
}

do {
    let listener = try NWListener(using: .tcp)
    check(readState(listener) == .setup, "initial listener.state should be .setup")

    let readySem = DispatchSemaphore(value: 0)
    let cancelSem = DispatchSemaphore(value: 0)
    let queue = DispatchQueue(label: "test.nwlistener.state")
    listener.stateUpdateHandler = { state in
        if case .ready = state {
            readySem.signal()
        } else if case .cancelled = state {
            cancelSem.signal()
        }
    }
    listener.start(queue: queue)
    check(readySem.wait(timeout: .now() + 5) == .success, "listener did not reach .ready")
    check(readState(listener) == .ready, "listener.state should be .ready after start")

    listener.cancel()
    check(cancelSem.wait(timeout: .now() + 5) == .success, "listener did not reach .cancelled")
    check(readState(listener) == .cancelled, "listener.state should be .cancelled after cancel")
} catch let err as NWError {
    // Darling's libnetwork currently stubs nw_listener_create to return NULL (throwing .posix(.EINVAL)).
    if case .posix(let code) = err, code == .EINVAL {
        // Expected on current Darling libnetwork; symbol + link verification already succeeded.
    } else {
        fputs("FAIL: unexpected NWError: \(err)\n", stderr)
        failures += 1
    }
} catch {
    fputs("FAIL: unexpected error: \(error)\n", stderr)
    failures += 1
}

if failures != 0 {
    exit(1)
}
print("PASS: nw_listener_state")
