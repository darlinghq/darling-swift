// SwiftUI.framework built from OpenSwiftUI, hosted in a window: gradients fill with all their stops (also a gradient on a
// continuous RoundedRectangle, which used to stop the program), and a long Text wraps, honours lineLimit, multilineTextAlignment and the truncation modes. Needs a window
// server (X11 or Wayland); run by run_swiftui_gui.sh (CTest: openswiftui_gui).
//
// patches OpenSwiftUI/0016 (gradients), OpenSwiftUI/0017 (Text wraps for the truncating line break modes; the alignment and the line limit are AppKit's),
// OpenRenderBox/0002 (ORBPath retain/release).
import AppKit
import CoreGraphics
import QuartzCore
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func spin(_ seconds: Double) {
    RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
}

/// The layers of the tree whose contents are an image.
func imageLayers(_ layer: CALayer) -> [(CALayer, CGImage)] {
    var found: [(CALayer, CGImage)] = []
    if let contents = layer.contents, CFGetTypeID(contents as CFTypeRef) == CGImageGetTypeID() {
        found.append((layer, contents as! CGImage))
    }
    for sub in layer.sublayers ?? [] { found += imageLayers(sub) }
    return found
}

/// The RGBA bytes of a pixel of an image made with 8 bits per component (the format of the gradient image).
func pixel(_ image: CGImage, _ x: Int, _ y: Int) -> (r: Int, g: Int, b: Int, a: Int) {
    guard let provider = CGImageGetDataProvider(image), let data = CGDataProviderCopyData(provider) else { return (-1, -1, -1, -1) }
    let bytes = CFDataGetBytePtr(data)!
    let perRow = CGImageGetBytesPerRow(image), perPixel = CGImageGetBitsPerPixel(image) / 8
    let p = bytes + y * perRow + x * perPixel
    return (Int(p[0]), Int(p[1]), Int(p[2]), perPixel > 3 ? Int(p[3]) : 255)
}

let app = NSApplication.shared
func host<V: View>(_ view: V, size: NSSize) -> NSHostingView<V> {
    let hosting = NSHostingView(rootView: view)
    let window = NSWindow(contentRect: NSRect(origin: NSPoint(x: 100, y: 100), size: size), styleMask: [.titled], backing: .buffered, defer: false)
    window.contentView = hosting
    window.makeKeyAndOrderFront(nil)
    spin(1.0)
    return hosting
}

// A three-stop linear gradient: red at the leading edge, green in the middle, blue at the trailing edge.
let linear = host(
    Rectangle()
        .fill(LinearGradient(gradient: Gradient(colors: [Color(.sRGB, red: 1, green: 0, blue: 0), Color(.sRGB, red: 0, green: 1, blue: 0), Color(.sRGB, red: 0, green: 0, blue: 1)]), startPoint: .leading, endPoint: .trailing))
        .frame(width: 90, height: 30),
    size: NSSize(width: 90, height: 30))
linear.layer?.layoutIfNeeded()
let layers = imageLayers(linear.layer!).filter { $0.1.width >= 90 && CGImageGetAlphaInfo($0.1) == .premultipliedLast }
check(layers.count >= 1, "the gradient is drawn into an image (\(layers.count) image layers)")
if let (_, image) = layers.first {
    let left = pixel(image, 2, image.height / 2), middle = pixel(image, image.width / 2, image.height / 2)
    let right = pixel(image, image.width - 3, image.height / 2)
    check(left.r > 230 && left.g < 25 && left.b < 25, "leading edge is red (\(left))")
    check(middle.g > 230 && middle.r < 25 && middle.b < 25, "middle is green (\(middle))")
    check(right.b > 230 && right.r < 25 && right.g < 25, "trailing edge is blue (\(right))")
}

// A gradient on a continuous RoundedRectangle: no crash, and the corners outside the radius are not painted.
let rounded = host(
    RoundedRectangle(cornerRadius: 40)
        .fill(LinearGradient(gradient: Gradient(colors: [Color(.sRGB, red: 1, green: 0, blue: 0), Color(.sRGB, red: 0, green: 0, blue: 1)]), startPoint: .leading, endPoint: .trailing))
        .frame(width: 200, height: 100),
    size: NSSize(width: 200, height: 100))
check(true, "a gradient fills a RoundedRectangle without stopping the program")
if let (_, image) = imageLayers(rounded.layer!).filter({ $0.1.width >= 200 && CGImageGetAlphaInfo($0.1) == .premultipliedLast }).first {
    let corner = pixel(image, 3, 3), inside = pixel(image, 100, 50)
    check(corner.a == 0, "the corner outside the radius is not painted (\(corner))")
    check(inside.a == 255, "the inside is painted (\(inside))")
} else {
    check(false, "the rounded gradient is an image")
}

// Text wraps in the width it is offered, and lineLimit limits the lines.
let long = "A fairly long line of text that does not fit in three hundred points and so has to be wrapped onto more lines than one, and then goes on for a good while longer so that even a generous limit of three lines still cuts it off before the end"
func fitting<V: View>(_ view: V) -> NSSize { host(view, size: NSSize(width: 300, height: 200)).fittingSize }
let oneLine = fitting(Text("Short").frame(width: 300))
let wrapped = fitting(Text(long).frame(width: 300))
let two = fitting(Text(long).lineLimit(2).frame(width: 300))
let three = fitting(Text(long).lineLimit(3).frame(width: 300))
print("heights: one line \(oneLine.height), wrapped \(wrapped.height), lineLimit(2) \(two.height), lineLimit(3) \(three.height)")
check(wrapped.height >= oneLine.height * 3.5 && wrapped.height > three.height, "a long Text wraps onto several lines (\(wrapped.height) against \(oneLine.height))")
check(abs(two.height - oneLine.height * 2) < oneLine.height * 0.6, "lineLimit(2) is two lines high (\(two.height))")
check(three.height > two.height && three.height < wrapped.height, "lineLimit(3) is between (\(three.height))")

// multilineTextAlignment places the lines of a Text inside the Text's width: the image the Text is drawn into has its width,
// and the ink of each of its lines is read back. The second line is shorter than the first.
/// The alpha of every pixel of an image of any kind, row by row from the top, found by drawing it into a bitmap.
func alphaChannel(_ image: CGImage) -> [UInt8] {
    var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
    bytes.withUnsafeMutableBytes { buffer in
        let context = CGBitmapContextCreate(buffer.baseAddress, image.width, image.height, 8, image.width * 4,
                                            CGColorSpaceCreateDeviceRGB()!,
                                            CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue))!.takeRetainedValue()
        CGContextDrawImage(context, CGRect(x: 0, y: 0, width: image.width, height: image.height), image)
    }
    return stride(from: 3, to: bytes.count, by: 4).map { bytes[$0] }
}
/// The first and last column with ink of each line of text (a run of rows with ink) in the image the Text drew.
func lineExtents<V: View>(_ view: V) -> (width: Int, lines: [(first: Int, last: Int)]) {
    let hosting = host(view, size: NSSize(width: 300, height: 200))
    hosting.layer?.layoutIfNeeded()
    // The first image layer that has ink: the window's own backing image has none of the Text's.
    for (_, image) in imageLayers(hosting.layer!).filter({ $0.1.width < 300 }) {
        let alpha = alphaChannel(image)
        var lines: [(Int, Int)] = []
        var first = Int.max, last = -1, inLine = false
        for y in 0...image.height {
            var rowFirst = Int.max, rowLast = -1
            if y < image.height {
                for x in 0..<image.width where alpha[y * image.width + x] > 64 { rowFirst = min(rowFirst, x); rowLast = max(rowLast, x) }
            }
            if rowLast >= 0 {
                inLine = true; first = min(first, rowFirst); last = max(last, rowLast)
            } else if inLine {
                lines.append((first, last)); first = Int.max; last = -1; inLine = false
            }
        }
        if !lines.isEmpty { return (image.width, lines) }
    }
    return (0, [])
}
let aligned = ["leading": TextAlignment.leading, "center": TextAlignment.center, "trailing": TextAlignment.trailing]
for (name, alignment) in aligned {
    let drawn = lineExtents(Text("Hello there world\nHi").multilineTextAlignment(alignment).fixedSize())
    check(drawn.lines.count == 2, "multilineTextAlignment(.\(name)): two lines are drawn (\(drawn.lines.count))")
    if drawn.lines.count == 2 {
        let short = drawn.lines[1], long = drawn.lines[0]
        let slack = max(3, drawn.width / 20)
        switch alignment {
        case .leading: check(short.first <= slack && long.first <= slack, "leading lines start at the leading edge (\(short.first), \(long.first))")
        case .center: check(abs((short.first + short.last) - (long.first + long.last)) <= 2 * slack, "centred lines have one centre (\(short), \(long))")
        case .trailing: check(drawn.width - 1 - short.last <= slack && drawn.width - 1 - long.last <= slack, "trailing lines end at the trailing edge (\(short.last), \(long.last) of \(drawn.width))")
        }
    }
}

// A truncation mode ends the last line of a limited Text with an ellipsis, wherever it is: the lines are the same as without one,
// and the last one fills the width.
let reference = lineExtents(Text(long).lineLimit(2).frame(width: 150))
check(reference.lines.count == 2, "lineLimit(2) draws two lines (\(reference.lines.count))")
for (name, mode) in [("head", Text.TruncationMode.head), ("middle", .middle), ("tail", .tail)] {
    let drawn = lineExtents(Text(long).lineLimit(2).truncationMode(mode).frame(width: 150))
    check(drawn.lines.count == 2, "truncationMode(.\(name)) with lineLimit(2) draws two lines (\(drawn.lines.count))")
    if drawn.lines.count == 2 {
        check(Double(drawn.lines[1].last) >= Double(drawn.width) * 0.8, "the last line of truncationMode(.\(name)) fills the width (\(drawn.lines[1]) of \(drawn.width))")
        check(drawn.lines[0].first == reference.lines[0].first && drawn.lines[0].last == reference.lines[0].last, "the first line of truncationMode(.\(name)) is the same (\(drawn.lines[0]) against \(reference.lines[0]))")
    }
}

print(failures == 0 ? "PASS: swiftui_gui_gradient_text" : "FAIL: \(failures) check(s)")
exit(failures == 0 ? 0 : 1)
