// Copyright (C) 2026 Lubos Dolezel
// SPDX-License-Identifier: Apache-2.0
//
// AsyncAlgorithmsInternal.framework is swift-async-algorithms built under that module name: algorithms over async
// sequences (chunking, pairing, de-duplication, interspersing, merging, zipping) and the channel that hands elements
// between tasks.
import AsyncAlgorithmsInternal
import Darwin
import Dispatch

var failures = 0
func check(_ condition: Bool, _ message: String) {
    if !condition { print("FAIL: \(message)"); failures += 1 }
}

func collect<S: AsyncSequence>(_ sequence: S) async throws -> [S.Element] {
    var result: [S.Element] = []
    for try await element in sequence { result.append(element) }
    return result
}

struct TestError: Error {}

func run() async throws {
    let numbers = [1, 2, 3, 4, 5].async
    check(try await collect(numbers.chunks(ofCount: 2)) == [[1, 2], [3, 4], [5]], "chunks of a count")
    check(try await collect([1, 2, 3].async.adjacentPairs()).map { [$0.0, $0.1] } == [[1, 2], [2, 3]], "adjacent pairs")
    check(try await collect([1, 1, 2, 2, 2, 3, 1].async.removeDuplicates()) == [1, 2, 3, 1], "remove duplicates")
    check(try await collect([1, 2, 3].async.interspersed(with: 0)) == [1, 0, 2, 0, 3], "interspersed")
    check(try await collect(zip([1, 2, 3].async, ["a", "b"].async)).map { "\($0.0)\($0.1)" } == ["1a", "2b"], "zip stops at the shortest")
    check(try await collect(merge([1, 2].async, [3].async)).sorted() == [1, 2, 3], "merge yields every element")
    check(try await collect([[1, 2].async, [3].async].async.joined()) == [1, 2, 3], "joined")
    check(try await collect(combineLatest([1].async, ["a"].async)).map { "\($0.0)\($0.1)" } == ["1a"], "combine latest")

    let channel = AsyncChannel<Int>()
    let producer = Task {
        for value in 1...3 { await channel.send(value) }
        channel.finish()
    }
    check(try await collect(channel) == [1, 2, 3], "a channel hands each sent element to the receiver and ends when finished")
    await producer.value

    let failing = AsyncThrowingChannel<Int, Error>()
    Task { failing.fail(TestError()) }
    do { for try await _ in failing {}; check(false, "a failed channel throws") } catch { check(error is TestError, "a failed channel throws its error") }
}

let done = dispatch_semaphore_create(0)
Task {
    do { try await run() } catch { check(false, "unexpected error: \(error)") }
    dispatch_semaphore_signal(done)
}
dispatch_semaphore_wait(done, DISPATCH_TIME_FOREVER)
if failures == 0 { print("PASS: asyncAlgorithmsInternal") }
exit(failures == 0 ? 0 : 1)
