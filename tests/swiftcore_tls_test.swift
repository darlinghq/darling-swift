// Regression test for libswiftCore arm64 TLS on Darling:
// - Dynamically exercises SwiftTLSContext::get() (slot 100, offset 0x320) via
//   dynamic exclusivity checking (swift_beginAccess) on both main and worker threads.
//   Slot 101 (_swift_stdlib_threadLocalStorageGet) has no callers in this build
//   and is verified statically via disassembly and pthread_* imports.
import Darwin

final class Box {
  var value: Int = 0
}

@inline(never)
private func bumpBox(_ box: Box, by delta: Int) {
  box.value += delta
}

@inline(never)
private func exerciseTLS(tag: String, iterations: Int) {
  // Dynamic exclusivity check on a class stored property invokes swift_beginAccess -> SwiftTLSContext::get().
  let box = Box()
  for i in 0..<iterations {
    bumpBox(box, by: i)
  }
  precondition(box.value == (iterations * (iterations - 1)) / 2, "\(tag): exclusivity sum mismatch")

  // Sanity check basic stdlib String/Set/Random operations (arc4random_buf and global hash seed on Darwin).
  var seen = Set<String>()
  for i in 0..<32 {
    seen.insert("\(tag)-\(i)-\(Int.random(in: 0...1_000_000))")
  }
  precondition(seen.count == 32, "\(tag): Set count mismatch")
}

exerciseTLS(tag: "main", iterations: 100)

var workerDone: Int32 = 0
withUnsafeMutablePointer(to: &workerDone) { donePtr in
  var tid: pthread_t?
  let createRC = pthread_create(&tid, nil, { rawPtr in
    exerciseTLS(tag: "worker", iterations: 100)
    rawPtr.assumingMemoryBound(to: Int32.self).pointee = 1
    return nil
  }, donePtr)
  precondition(createRC == 0, "pthread_create failed: \(createRC)")
  precondition(tid != nil, "pthread_create returned nil thread")

  let joinRC = pthread_join(tid!, nil)
  precondition(joinRC == 0, "pthread_join failed: \(joinRC)")
}
precondition(workerDone == 1, "worker thread did not finish")

print("swiftcore_tls_test: ok")
