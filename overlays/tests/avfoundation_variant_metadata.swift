// Copyright (C) 2026 Darling Developers
//
// Tests AVAssetVariant.{peakBitRate,averageBitRate}, AVPartialAsyncProperty<AVURLAsset>.variants,
// and AVPartialAsyncProperty<AVMetadataItem>.dateValue in AVFoundation + libswiftAVFoundation.
// Runs on Darling.

import AVFoundation
import Darwin
import Foundation
import ObjectiveC

private func makeStubVariantClass(name: String, peak: Double, avg: Double) -> AnyClass? {
    guard let cls = objc_allocateClassPair(AVAssetVariant.self, name, 0) else { return nil }
    let peakBlock: @convention(block) (AnyObject) -> Double = { _ in peak }
    let avgBlock: @convention(block) (AnyObject) -> Double = { _ in avg }
    class_addMethod(cls, Selector(("peakBitRate")), imp_implementationWithBlock(peakBlock), "d@:")
    class_addMethod(cls, Selector(("averageBitRate")), imp_implementationWithBlock(avgBlock), "d@:")
    objc_registerClassPair(cls)
    return cls
}

@main
struct AVFoundationVariantMetadataTest {
    static func main() async {
        setbuf(stdout, nil)
        var failures = 0
        func check(_ condition: Bool, _ what: String) {
            print(condition ? "PASS" : "FAIL", what)
            if !condition { failures += 1 }
        }

        let symbols = [
            "$s12AVFoundation22AVPartialAsyncPropertyCAASo14AVMetadataItemCRbzlE9dateValueAA07AVAsyncD0Cyx10Foundation4DateVSgGvgZ",
            "$s12AVFoundation22AVPartialAsyncPropertyCAASo10AVURLAssetCRbzlE8variantsAA07AVAsyncD0CyxSaySo14AVAssetVariantCGGvgZ",
            "$sSo14AVAssetVariantC12AVFoundationE11peakBitRateSdSgvg",
            "$sSo14AVAssetVariantC12AVFoundationE14averageBitRateSdSgvg",
        ]
        for sym in symbols {
            check(dlsym(UnsafeMutableRawPointer(bitPattern: -2), sym) != nil, "export \(sym)")
        }

        // 1. AVAssetVariant peakBitRate & averageBitRate optional refinements
        if let unknownCls = makeStubVariantClass(name: "DarlingTestUnknownVariant", peak: -1, avg: -1),
           let unknownVariant = class_createInstance(unknownCls, 0) as? AVAssetVariant {
            check(unknownVariant.peakBitRate == nil, "negative peakBitRate (-1) bridges to nil")
            check(unknownVariant.averageBitRate == nil, "negative averageBitRate (-1) bridges to nil")
        } else {
            check(false, "failed to create unknown stub variant")
        }

        if let knownCls = makeStubVariantClass(name: "DarlingTestKnownVariant", peak: 4_500_000, avg: 2_800_000),
           let knownVariant = class_createInstance(knownCls, 0) as? AVAssetVariant {
            check(knownVariant.peakBitRate == 4_500_000, "positive peakBitRate bridges to Double")
            check(knownVariant.averageBitRate == 2_800_000, "positive averageBitRate bridges to Double")
        } else {
            check(false, "failed to create known stub variant")
        }

        if let edgeCls = makeStubVariantClass(name: "DarlingTestEdgeVariant", peak: 0, avg: -0.5),
           let edgeVariant = class_createInstance(edgeCls, 0) as? AVAssetVariant {
            check(edgeVariant.peakBitRate == 0, "zero peakBitRate bridges to 0.0")
            check(edgeVariant.averageBitRate == nil, "negative fractional averageBitRate bridges to nil")
        } else {
            check(false, "failed to create edge stub variant")
        }

        // 2. AVURLAsset.load(.variants)
        let asset: AVURLAsset = AVURLAsset(url: URL(fileURLWithPath: "/nonexistent.mp4"), options: nil)
        do {
            let variants = try await asset.load(.variants)
            check(variants.isEmpty, "AVURLAsset.load(.variants) returns empty array for non-HLS URL")
        } catch {
            check(false, "AVURLAsset.load(.variants) threw unexpected error: \(error)")
        }

        // 3. AVMetadataItem.load(.dateValue) & load(.stringValue)
        let expectedDate = Date(timeIntervalSince1970: 1_767_000_000)
        let dateItem = AVMutableMetadataItem()
        dateItem.value = expectedDate as NSDate
        let immutableDateItem = dateItem.copy() as! AVMetadataItem
        dateItem.value = "mutated" as NSString
        do {
            let loaded = try await immutableDateItem.load(.dateValue)
            check(loaded != nil && abs(loaded!.timeIntervalSince1970 - expectedDate.timeIntervalSince1970) < 0.001,
                  "AVMetadataItem.load(.dateValue) returns NSDate value and copy is immutable")
            let mutatedStr = try await dateItem.load(.stringValue)
            check(mutatedStr == "mutated", "AVMutableMetadataItem.load(.stringValue) returns mutated string")
            let mutatedDate = try await dateItem.load(.dateValue)
            check(mutatedDate == nil, "non-date string coerces to nil dateValue")
        } catch {
            check(false, "AVMetadataItem dateValue load threw: \(error)")
        }

        let isoItem = AVMutableMetadataItem()
        isoItem.value = "2026-12-29T12:00:00Z" as NSString
        do {
            let loaded = try await isoItem.load(.dateValue)
            check(loaded != nil && Int(loaded!.timeIntervalSince1970) == 1_798_545_600,
                  "ISO-8601 internet datetime string coerces to Date")
        } catch {
            check(false, "ISO-8601 dateValue load threw: \(error)")
        }

        let fracItem = AVMutableMetadataItem()
        fracItem.value = "2026-12-29T12:00:00.500Z" as NSString
        do {
            let loaded = try await fracItem.load(.dateValue)
            check(loaded != nil && abs(loaded!.timeIntervalSince1970 - 1_798_545_600.5) < 0.001,
                  "ISO-8601 fractional seconds string coerces to Date")
        } catch {
            check(false, "ISO-8601 fractional dateValue load threw: \(error)")
        }

        let fullDateItem = AVMutableMetadataItem()
        fullDateItem.value = "2026-12-29" as NSString
        do {
            let loaded = try await fullDateItem.load(.dateValue)
            check(loaded != nil && Int(loaded!.timeIntervalSince1970) == 1_798_502_400,
                  "ISO-8601 full date string coerces to Date at midnight UTC")
        } catch {
            check(false, "ISO-8601 full date load threw: \(error)")
        }

        for bad in ["2026-12-29 garbage", "2026-12-29T12:00:00Z garbage", "2026-12-29T12:34:56"] {
            let badItem = AVMutableMetadataItem()
            badItem.value = bad as NSString
            do {
                let loaded = try await badItem.load(.dateValue)
                check(loaded == nil, "malformed/trailing ISO-8601 string '\(bad)' returns nil dateValue")
            } catch {
                check(false, "bad dateValue load threw for '\(bad)': \(error)")
            }
        }

        let numItem = AVMutableMetadataItem()
        numItem.value = "42.5" as NSString
        check(numItem.numberValue?.doubleValue == 42.5, "numeric string coerces to numberValue")
        let badNumItem = AVMutableMetadataItem()
        badNumItem.value = "42abc" as NSString
        check(badNumItem.numberValue == nil, "non-numeric string returns nil numberValue")

        let emptyItem = AVMutableMetadataItem()
        do {
            let loaded = try await emptyItem.load(.dateValue)
            check(loaded == nil, "nil metadata item loads nil dateValue")
        } catch {
            check(false, "nil dateValue load threw: \(error)")
        }

        print(failures == 0 ? "PASS all" : "FAIL \(failures)")
        exit(failures == 0 ? 0 : 1)
    }
}
