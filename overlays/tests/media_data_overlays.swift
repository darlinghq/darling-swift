// Copyright (C) 2026 Lubos Dolezel
//
// The parts of the CoreMedia, CoreData, CoreGraphics, Foundation, Network and AVFoundation Swift overlays that
// wrap timebases and format descriptions, context queues, rectangles, progress and keyed archives, browsing and
// asynchronous asset loading, and of a store with no account. Written against the public API. Run with `darling shell`; it prints a line per
// check and ends with PASS or FAIL.
import AVFoundation
import CoreData
import CoreMedia
import Foundation
import Network
import StoreKit

var failures = 0
func check(_ condition: Bool, _ message: String) {
    print("\(condition ? "ok" : "FAIL"): \(message)")
    if !condition { failures += 1 }
}

// CMTimebase: a timebase starts stopped, and its rate and time can be set
var timebaseOut: Unmanaged<CMTimebase>?
CMTimebaseCreateWithSourceClock(nil, CMClockGetHostTimeClock(), &timebaseOut)
let timebase = timebaseOut!.takeRetainedValue()
check(timebase.rate == 0, "a new timebase has rate 0")
try! timebase.setTime(CMTime(value: 5, timescale: 1))
check(timebase.time.seconds == 5, "setTime on a stopped timebase")
try! timebase.setRate(2)
check(timebase.rate == 2, "setRate")

// CMFormatDescription
var descriptionOut: CMFormatDescription?
CMVideoFormatDescriptionCreate(nil, CMVideoCodecType(kCMVideoCodecType_H264), 320, 240, nil, &descriptionOut)
let description = descriptionOut!
check(description.mediaSubType == .h264, "mediaSubType")
check(description.mediaSubType.rawValue == kCMVideoCodecType_H264, "mediaSubType.rawValue")
check(description.dimensions.width == 320 && description.dimensions.height == 240, "dimensions")
check(description.extensions[.containsAlphaChannel] == nil, "an absent extension is nil")
check(description == description, "Equatable")

let time = CMTime(value: 1, timescale: 2)
check(Set([time, CMTime(value: 2, timescale: 4)]).count == 1, "equal times hash equally")

// NSManagedObjectContext
// The initializer is optional here only because the header has no nullability.
let context = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)!
let sum = context.performAndWait { 2 + 3 }
check(sum == 5, "performAndWait returns the value")
struct Failure: Error {}
do {
    _ = try context.performAndWait { () throws -> Int in throw Failure() }
    check(false, "performAndWait rethrows")
} catch {
    check(error is Failure, "performAndWait rethrows")
}
check(NSManagedObjectContext.NotificationKey.insertedObjects.rawValue == "inserted", "NotificationKey")

// Progress
let progress = Progress(totalUnitCount: 10)
check(progress.fileTotalCount == nil, "fileTotalCount is nil at first")
progress.fileTotalCount = 4
progress.fileCompletedCount = 1
progress.estimatedTimeRemaining = 2.5
check(progress.fileTotalCount == 4 && progress.fileCompletedCount == 1 && progress.estimatedTimeRemaining == 2.5,
      "file counts and estimated time")

// NSKeyedUnarchiver.decodeTopLevelDecodable
let archiver = NSKeyedArchiver(requiringSecureCoding: true)
try! archiver.encodeEncodable([1, 2, 3], forKey: "numbers")
archiver.finishEncoding()
let unarchiver = try! NSKeyedUnarchiver(forReadingFrom: archiver.encodedData)
check((try? unarchiver.decodeTopLevelDecodable([Int].self, forKey: "numbers")) == [1, 2, 3], "decodeTopLevelDecodable")
do {
    _ = try unarchiver.decodeTopLevelDecodable(String.self, forKey: "numbers")
    check(false, "decodeTopLevelDecodable reports a type mismatch")
} catch {
    check(true, "decodeTopLevelDecodable reports a type mismatch")
}

// Date.IntervalFormatStyle
let interval = Date(timeIntervalSince1970: 0)..<Date(timeIntervalSince1970: 3600)
let style = Date.IntervalFormatStyle(date: .omitted, time: .shortened, locale: Locale(identifier: "en_US"),
                                     calendar: Calendar(identifier: .gregorian),
                                     timeZone: TimeZone(secondsFromGMT: 0)!)
check(interval.formatted(style).contains("12:00"), "interval of times: \(interval.formatted(style))")

// NWBrowser: Darling has no Bonjour browsing, so a browser fails once started
let browser = NWBrowser(for: .bonjour(type: "_darling-test._tcp", domain: nil), using: NWParameters())
let failed = DispatchSemaphore(value: 0)
browser.stateUpdateHandler = { state in
    if case .failed = state { failed.signal() }
}
check(browser.state == .setup, "a new browser is in setup")
browser.start(queue: DispatchQueue(label: "browser"))
check(failed.wait(timeout: .now() + 5) == .success, "a started browser reports failure")
browser.cancel()

// Asynchronous loading
let done = DispatchSemaphore(value: 0)
Task.detached {
    let asset = AVURLAsset(url: URL(fileURLWithPath: "/nonexistent.mov"))!
    // The loaded value is the one the asset has; a failed load would throw.
    let loaded = try? await asset.load(.duration)
    check(loaded == asset.duration, "load(.duration) gives the asset's duration")
    if case .loaded = asset.status(of: .duration) {
        check(true, "status(of:) after loading")
    } else {
        check(false, "status(of:) after loading")
    }
    done.signal()
}
check(done.wait(timeout: .now() + 20) == .success, "loading completes")

// StoreKit without an account: no products and no transactions
check(!AppStore.canMakePayments, "no payments without a store")
let asked = DispatchSemaphore(value: 0)
Task.detached {
    let products = try? await Product.products(for: ["org.darlinghq.test"])
    check(products?.isEmpty == true, "no products")
    var transactions = 0
    for await _ in Transaction.currentEntitlements { transactions += 1 }
    check(transactions == 0, "no entitlements")
    asked.signal()
}
check(asked.wait(timeout: .now() + 20) == .success, "the store answers")

print(failures == 0 ? "PASS: media_data_overlays" : "FAIL: media_data_overlays")
exit(failures == 0 ? 0 : 1)
