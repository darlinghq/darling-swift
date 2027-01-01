// TipKit with tips on screen (macOS): a dismissed tip that comes back for testing, in a view and in a popover, the display
// time limit and the shape of an image. Needs a window server. Passes with the TipKit of macOS 26.7.3. Takes 75 seconds:
// a tip is displayed for at least a minute before its limit applies. Each case runs in a process of its own, because configure() works once per process.
import AppKit
import Darwin
import Foundation
import SwiftUI
import TipKit

func red(_ size: NSSize) -> NSImage {
    NSImage(size: size, flipped: false) { rect in
        NSColor(srgbRed: 1, green: 0, blue: 0, alpha: 1).setFill()
        rect.fill(using: .sourceOver)
        return true
    }
}

struct Plain: Tip {
    var title: Text { Text("Title") }
}

struct Limited: Tip {
    var title: Text { Text("Title") }
    var options: [any TipOption] { Tips.MaxDisplayDuration(1) }
}

struct Wide: Tip {
    var title: Text { Text("Title") }
    var image: Image? { Image(nsImage: red(NSSize(width: 100, height: 20))) }
}

@MainActor var failures = 0

@MainActor func check(_ ok: Bool, _ name: String, _ got: Any) {
    print(ok ? "ok: \(name)" : "FAILED: \(name): \(got)")
    if !ok { failures += 1 }
}

func sleep(_ seconds: Double) async { try? await Task.sleep(nanoseconds: UInt64(seconds * 1e9)) }

/// Whether the condition becomes true in the given time.
@MainActor func soon(_ seconds: Double, _ condition: () -> Bool) async -> Bool {
    let end = Date() + seconds
    while !condition() {
        if Date() > end { return false }
        await sleep(0.1)
    }
    return true
}

@MainActor func window(_ view: NSView) -> NSWindow {
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 420, height: 260), styleMask: [.titled],
                          backing: .buffered, defer: false)
    window.contentView = view
    window.makeKeyAndOrderFront(nil)
    return window
}

/// The size of the red part of what the view draws. Darling's cacheDisplay calls draw(_:) only and leaves out what is in
/// layers, so the layer is drawn as well.
@MainActor func redSize(_ view: NSView) -> CGSize {
    view.layoutSubtreeIfNeeded()
    guard let cached = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return .zero }
    view.cacheDisplay(in: view.bounds, to: cached)
    let size = redSize(cached)
    guard size == .zero, let layer = view.layer, let drawn = view.bitmapImageRepForCachingDisplay(in: view.bounds),
          let context = NSGraphicsContext(bitmapImageRep: drawn) else { return size }
    layer.render(in: context.cgContext)
    context.flushGraphics()
    return redSize(drawn)
}

@MainActor func redSize(_ bitmap: NSBitmapImageRep) -> CGSize {
    var columns = Set<Int>(), rows = Set<Int>()
    for y in 0..<Int(bitmap.pixelsHigh) {
        for x in 0..<Int(bitmap.pixelsWide) {
            guard let color = bitmap.colorAt(x: x, y: y)?.usingColorSpace(.sRGB), color.alphaComponent > 0.5,
                  color.redComponent > 0.8, color.greenComponent < 0.3, color.blueComponent < 0.3 else { continue }
            columns.insert(x)
            rows.insert(y)
        }
    }
    return CGSize(width: columns.count, height: rows.count)
}

@MainActor func again() async {
    let view = NSHostingView(rootView: TipView(Plain())), window = window(view)
    check(await soon(10) { view.fittingSize.height > 20 }, "a tip on screen", view.fittingSize)
    for round in 1...2 {
        Plain().invalidate(reason: .tipClosed)
        let dismissed = Date()
        check(await soon(1.5) { Plain().status == .pending && view.fittingSize.height < 1 }, "\(round): dismissed",
              "\(Plain().status) \(view.fittingSize)")
        check(await soon(8) { Plain().status == .available && view.fittingSize.height > 20 }, "\(round): on screen again",
              "\(Plain().status) \(view.fittingSize)")
        check(Date().timeIntervalSince(dismissed) > 2, "\(round): not at once", Date().timeIntervalSince(dismissed))
    }
    window.close()
}

@MainActor func popover() async {
    let anchor = Text("Anchor").frame(width: 200, height: 100).popoverTip(Plain())
    let window = window(NSHostingView(rootView: anchor))
    func others() -> Int { NSApplication.shared.windows.filter { $0.isVisible && $0 !== window }.count }
    // Swift prefers the initializer for `any Tip`, so the one for `some Tip` is only looked up.
    check(dlsym(UnsafeMutableRawPointer(bitPattern: -2),
                "$s6TipKit0A9NSPopoverC_8delegate13actionHandlerACx_So0C8Delegate_pSgyAA4TipsO6ActionVctcAA0A0RzlufC") != nil,
          "an initializer for programs built for macOS 14", "missing")
    check(await soon(10) { others() == 1 }, "a popover on screen", others())
    Plain().invalidate(reason: .tipClosed)
    check(await soon(2.5) { others() == 0 }, "popover: dismissed", others())
    check(await soon(8) { others() == 1 }, "popover: on screen again", others())
    window.close()
}

@MainActor func time() async {
    let view = NSHostingView(rootView: TipView(Limited())), window = window(view)
    check(await soon(10) { view.fittingSize.height > 20 }, "a tip with a limit on screen", view.fittingSize)
    let start = Date()
    let ended = await soon(75) { view.fittingSize.height < 1 }
    let time = Date().timeIntervalSince(start)
    check(ended && time > 50, "displayed for a minute, not for its limit of a second", time)
    check(Limited().status == .invalidated(.displayDurationExceeded), "invalidated by the time on screen", Limited().status)
    window.close()
}

@MainActor func image() async {
    let view = NSHostingView(rootView: TipView(Wide()).tipImageSize(CGSize(width: 60, height: 60))), window = window(view)
    check(await soon(10) { redSize(view).width > 0 }, "an image on screen", view.fittingSize)
    let size = redSize(view)
    check(size.height > 0 && abs(size.width / size.height - 5) < 1, "a wide image keeps its shape", size)
    window.close()
}

@MainActor func run(_ name: String, _ directory: URL) async {
    if name == "again" || name == "popover" { Tips.showTipsForTesting([Plain.self]) }
    do {
        try Tips.configure([.datastoreLocation(.url(directory)), .displayFrequency(.immediate)])
    } catch {
        check(false, "configure", type(of: error))
    }
    switch name {
    case "again": await again()
    case "popover": await popover()
    case "time": await time()
    default: await image()
    }
    fflush(stdout)
    try? FileManager.default.removeItem(at: directory)
    exit(failures == 0 ? 0 : 1)
}

/// Runs this program once for each case, at the same time.
func runCases() -> Never {
    let names = ["again", "popover", "time", "image"]
    let variables: [String] = ProcessInfo.processInfo.environment.map { "\($0.key)=\($0.value)" }
    var environment: [UnsafeMutablePointer<CChar>?] = variables.map { strdup($0) } + [nil]
    var running: [pid_t: String] = [:], failed: [String] = []
    for name in names {
        let strings: [String] = [CommandLine.arguments[0], name]
        var arguments: [UnsafeMutablePointer<CChar>?] = strings.map { strdup($0) } + [nil]
        var pid: pid_t = 0
        if posix_spawn(&pid, arguments[0]!, nil, nil, &arguments, &environment) == 0 { running[pid] = name } else { failed.append(name) }
    }
    while !running.isEmpty {
        var status: Int32 = 0
        let pid = waitpid(-1, &status, 0)
        guard pid > 0 else { break }
        if let name = running.removeValue(forKey: pid), status != 0 { failed.append(name) }
    }
    print(failed.isEmpty ? "PASS: \(names.count) cases" : "FAIL: \(failed.joined(separator: " "))")
    exit(failed.isEmpty ? 0 : 1)
}

@main struct Main {
    @MainActor static func main() {
        guard CommandLine.arguments.count == 2 else { runCases() }
        let name = CommandLine.arguments[1]
        alarm(110)
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("tipkit-display-\(UUID().uuidString)", isDirectory: true)
        let application = NSApplication.shared
        application.setActivationPolicy(.regular)
        Task { @MainActor in await run(name, directory) }
        application.run()
    }
}
