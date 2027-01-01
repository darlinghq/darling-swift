// Copyright (C) 2026 Darling Developers
//
// Tests NSCursor.frameResize(position:directions:) and NSTableViewDiffableDataSource.sectionIdentifier(forRow:).
// Runs on macOS 15+ and Darling.

import AppKit
import Darwin
import Foundation

setbuf(stdout, nil)

MainActor.assumeIsolated {
    var failures = 0
    func check(_ condition: Bool, _ what: String) {
        print(condition ? "PASS" : "FAIL", what)
        if !condition { failures += 1 }
    }
    let baseSymbols = [
        "$s6AppKit29NSTableViewDiffableDataSourceC17sectionIdentifier6forRowxSgSi_tFTj",
    ]
    for sym in baseSymbols {
        check(dlsym(UnsafeMutableRawPointer(bitPattern: -2), sym) != nil, "export \(sym)")
    }

    if #available(macOS 15.0, *) {
        let cursorSymbols = [
            "$sSo8NSCursorC6AppKitE11frameResize8position10directionsABSo0a5FrameE8PositionV_AbCE0hE9DirectionO3SetVtFZ",
            "$sSo8NSCursorC6AppKitE20FrameResizeDirectionO3SetV3allAGvgZ",
            "$sSo8NSCursorC6AppKitE20FrameResizeDirectionO3SetVMa",
        ]
        for sym in cursorSymbols {
            check(dlsym(UnsafeMutableRawPointer(bitPattern: -2), sym) != nil, "export \(sym)")
        }

        let allDirs = NSCursor.FrameResizeDirection.Set.all
        check(allDirs.contains(.inward) && allDirs.contains(.outward), "FrameResizeDirection.Set.all contains inward and outward")
        let inwardOnly = NSCursor.FrameResizeDirection.Set(.inward)
        check(inwardOnly == .inward && inwardOnly.union(.outward) == .all, "SetAlgebra init and union match .all")
        var mutableDirs: NSCursor.FrameResizeDirection.Set = []
        check(mutableDirs.isEmpty, "empty Set is empty")
        check(mutableDirs.insert(.outward).inserted && mutableDirs == .outward, "insert adds direction")
        check(mutableDirs.remove(.outward) == .outward && mutableDirs.isEmpty, "remove clears direction")

        for pos: NSCursor.FrameResizePosition in [.top, .bottom, .left, .right, .topLeft, .topRight, .bottomLeft, .bottomRight] {
            let c = NSCursor.frameResize(position: pos, directions: .all)
            check(c !== NSCursor.arrow, "frameResize cursor created for position \(pos.rawValue)")
        }
        let topInward = NSCursor.frameResize(position: .top, directions: .inward)
        let topOutward = NSCursor.frameResize(position: .top, directions: .outward)
        check(topInward !== topOutward && topInward !== NSCursor.arrow && topOutward !== NSCursor.arrow, "top inward and outward cursors are distinct")
    }

    let table = NSTableView()
    let ds = NSTableViewDiffableDataSource<String, Int>(tableView: table) { _, _, _, _ in NSView() }
    var snap = NSDiffableDataSourceSnapshot<String, Int>()
    snap.appendSections(["sec1", "sec2"])
    snap.appendItems([10, 20], toSection: "sec1")
    snap.appendItems([30], toSection: "sec2")
    ds.apply(snap, animatingDifferences: false)

    // Without sectionHeaderViewProvider, no row is a section header row.
    check(ds.itemIdentifier(forRow: 0) == 10, "row 0 item is 10")
    check(ds.sectionIdentifier(forRow: 0) == nil, "item row 0 has nil sectionIdentifier")
    check(ds.sectionIdentifier(forRow: 2) == nil, "item row 2 has nil sectionIdentifier")
    check(ds.sectionIdentifier(forRow: -1) == nil, "negative row has nil sectionIdentifier")
    check(ds.sectionIdentifier(forRow: 99) == nil, "out-of-bounds row has nil sectionIdentifier")

    print(failures == 0 ? "PASS all" : "FAIL \(failures)")
    exit(failures == 0 ? 0 : 1)
}
