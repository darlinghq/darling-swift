// Copyright (C) 2026 Lubos Dolezel
//
// Charts.framework: every mark type draws at the place the scales give it, the plot area and positions of ChartProxy agree
// with what is drawn, and the default axes and legend appear. Needs a window server (X11 or Wayland); run by
// run_swiftui_gui.sh (CTest: openswiftui_gui).
import AppKit
import Charts
import SwiftUI

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}
setvbuf(stdout, nil, _IONBF, 0)
let app = NSApplication.shared
app.setActivationPolicy(.regular)

func spin(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

let width = 300, height = 200

/// A rendering of a view, in coordinates whose origin is the top left corner.
struct Picture {
    var bytes: [UInt8]
    var flipped = false

    func color(_ x: Int, _ y: Int) -> (r: Int, g: Int, b: Int) {
        let row = flipped ? height - 1 - y : y
        let o = row * width * 4 + x * 4
        return (Int(bytes[o]), Int(bytes[o + 1]), Int(bytes[o + 2]))
    }
}

func render<V: View>(_ view: V) -> Picture {
    let hosting = NSHostingView(rootView: view.frame(width: CGFloat(width), height: CGFloat(height)).background(Color.white))
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: width, height: height), styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = hosting
    window.makeKeyAndOrderFront(nil)
    spin(0.6)
    hosting.layoutSubtreeIfNeeded()
#if DARLING
    let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: numericCast(width), pixelsHigh: numericCast(height), bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: "NSDeviceRGBColorSpace", bytesPerRow: numericCast(width * 4), bitsPerPixel: 32)!
    hosting.layer!.render(in: NSGraphicsContext(bitmapImageRep: image)!.cgContext)
    let data = image.bitmapData()!
    let picture = Picture(bytes: Array(UnsafeBufferPointer(start: data, count: width * height * 4)))
#else
    var bytes = [UInt8](repeating: 0, count: width * height * 4)
    bytes.withUnsafeMutableBytes { buffer in
        let context = CGContext(data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        hosting.layer!.render(in: context)
    }
    let picture = Picture(bytes: bytes)
#endif
    window.close()
    return picture
}

let red = Color(.sRGB, red: 1, green: 0, blue: 0)
let green = Color(.sRGB, red: 0, green: 1, blue: 0)
let blue = Color(.sRGB, red: 0, green: 0, blue: 1)

// Which way up the rendering is: a red square in the top left corner.
let marker = render(VStack(spacing: 0) { HStack(spacing: 0) { red.frame(width: 40, height: 40); Spacer() }; Spacer() })
var flip = false
if marker.color(10, 10).g > 100 { flip = true }

func picture<V: View>(_ view: V) -> Picture {
    var p = render(view)
    p.flipped = flip
    return p
}

func isRed(_ c: (r: Int, g: Int, b: Int)) -> Bool { c.r > 180 && c.g < 90 && c.b < 90 }
func isGreen(_ c: (r: Int, g: Int, b: Int)) -> Bool { c.g > 180 && c.r < 90 && c.b < 90 }
func isBlue(_ c: (r: Int, g: Int, b: Int)) -> Bool { c.b > 180 && c.r < 90 && c.g < 90 }
func isWhite(_ c: (r: Int, g: Int, b: Int)) -> Bool { c.r > 240 && c.g > 240 && c.b > 240 }

/// The chart fills the view: no axes, no legend.
func bare<V: View>(_ chart: V) -> some View {
    chart.chartXAxis(.hidden).chartYAxis(.hidden).chartLegend(.hidden)
}

func expect(_ p: Picture, _ x: Int, _ y: Int, _ test: ((r: Int, g: Int, b: Int)) -> Bool, _ what: String) {
    let c = p.color(x, y)
    check(test(c), "\(what) at (\(x), \(y)) \(c)")
}

do {
    struct Item: Identifiable { let id: String; let value: Double }
    let items = [Item(id: "A", value: 10), Item(id: "B", value: 5)]
    let p = picture(bare(Chart(items) { BarMark(x: .value("Name", $0.id), y: .value("Value", $0.value)).foregroundStyle(red) }
        .chartYScale(domain: 0...10)))
    expect(p, 75, 100, isRed, "BarMark: the first bar")
    expect(p, 75, 5, isRed, "BarMark: the first bar reaches the top")
    expect(p, 225, 150, isRed, "BarMark: the second bar is half as high")
    expect(p, 225, 50, isWhite, "BarMark: above the second bar")
    expect(p, 150, 150, isWhite, "BarMark: the gap between bars")
}
do {
    let p = picture(bare(Chart {
        BarMark(x: .value("Name", "A"), y: .value("Value", 5)).foregroundStyle(by: .value("Kind", "low"))
        BarMark(x: .value("Name", "A"), y: .value("Value", 5)).foregroundStyle(by: .value("Kind", "high"))
    }.chartForegroundStyleScale(["low": red, "high": green]).chartYScale(domain: 0...10)))
    expect(p, 150, 150, isRed, "BarMark stacking: the first series at the bottom")
    expect(p, 150, 50, isGreen, "BarMark stacking: the second series on top")
}
do {
    let p = picture(bare(Chart {
        BarMark(x: .value("Name", "A"), y: .value("Value", 10)).foregroundStyle(red).position(by: .value("Kind", "one"))
        BarMark(x: .value("Name", "A"), y: .value("Value", 5)).foregroundStyle(green).position(by: .value("Kind", "two"))
    }.chartYScale(domain: 0...10)))
    expect(p, 90, 50, isRed, "position(by:): the first bar is on the left")
    expect(p, 210, 150, isGreen, "position(by:): the second on the right")
    expect(p, 210, 50, isWhite, "position(by:): above the shorter bar")
}
do {
    let p = picture(bare(Chart {
        BarMark(x: .value("Value", 10), y: .value("Name", "A")).foregroundStyle(red)
        BarMark(x: .value("Value", 5), y: .value("Name", "B")).foregroundStyle(red)
    }.chartXScale(domain: 0...10)))
    expect(p, 250, 50, isRed, "horizontal bars: the first category on top")
    expect(p, 250, 150, isWhite, "horizontal bars: the shorter one")
    expect(p, 100, 150, isRed, "horizontal bars: the second")
}
do {
    let p = picture(bare(Chart {
        LineMark(x: .value("x", 0), y: .value("y", 0)).foregroundStyle(red)
        LineMark(x: .value("x", 10), y: .value("y", 10)).foregroundStyle(red)
    }).chartXScale(domain: 0...10).chartYScale(domain: 0...10))
    expect(p, 150, 100, isRed, "LineMark: the middle of the line")
    expect(p, 150, 40, isWhite, "LineMark: away from the line")
}
do {
    let p = picture(bare(Chart { PointMark(x: .value("x", 5), y: .value("y", 5)).symbolSize(900).foregroundStyle(red) })
        .chartXScale(domain: 0...10).chartYScale(domain: 0...10))
    expect(p, 150, 100, isRed, "PointMark: the point")
    expect(p, 150, 60, isWhite, "PointMark: nothing around it")
}
do {
    let p = picture(bare(Chart {
        AreaMark(x: .value("x", 0), y: .value("y", 5)).foregroundStyle(red)
        AreaMark(x: .value("x", 10), y: .value("y", 5)).foregroundStyle(red)
    }).chartXScale(domain: 0...10).chartYScale(domain: 0...10))
    expect(p, 150, 150, isRed, "AreaMark: below the line")
    expect(p, 150, 50, isWhite, "AreaMark: above the line")
}
do {
    let p = picture(bare(Chart { RuleMark(y: .value("y", 5)).lineStyle(StrokeStyle(lineWidth: 6)).foregroundStyle(red) })
        .chartYScale(domain: 0...10))
    expect(p, 20, 100, isRed, "RuleMark: a horizontal rule, left")
    expect(p, 280, 100, isRed, "RuleMark: right")
    expect(p, 150, 60, isWhite, "RuleMark: above the rule")
}
do {
    let p = picture(bare(Chart {
        RectangleMark(xStart: .value("x", 2), xEnd: .value("x", 8), yStart: .value("y", 2), yEnd: .value("y", 8)).foregroundStyle(red)
    }).chartXScale(domain: 0...10).chartYScale(domain: 0...10))
    expect(p, 150, 100, isRed, "RectangleMark: inside")
    expect(p, 30, 20, isWhite, "RectangleMark: outside")
}
do {
    let p = picture(bare(Chart {
        SectorMark(angle: .value("v", 1), innerRadius: .ratio(0.5)).foregroundStyle(red)
        SectorMark(angle: .value("v", 1), innerRadius: .ratio(0.5)).foregroundStyle(green)
    }))
    expect(p, 225, 100, isRed, "SectorMark: the first sector is the right half")
    expect(p, 75, 100, isGreen, "SectorMark: the second the left half")
    expect(p, 150, 100, isWhite, "SectorMark: the hole")
}
do {
    // Conditional and repeated content.
    let showSecond = false
    let p = picture(bare(Chart {
        ForEach(["A", "B"], id: \.self) { name in
            BarMark(x: .value("Name", name), y: .value("Value", 10)).foregroundStyle(name == "A" ? red : green)
        }
        if showSecond { RuleMark(y: .value("y", 5)).foregroundStyle(blue) }
    }.chartYScale(domain: 0...10)))
    expect(p, 75, 100, isRed, "ForEach content: the first")
    expect(p, 225, 100, isGreen, "ForEach content: the second")
}

// Interpolation, log and date scales and annotations; the expected places are those of macOS 26.7.3.
func steps(_ method: InterpolationMethod) -> Picture {
    picture(bare(Chart {
        ForEach([(0, 2), (5, 8), (10, 4)], id: \.0) { p in
            LineMark(x: .value("x", p.0), y: .value("y", p.1)).foregroundStyle(red).interpolationMethod(method)
        }
    }.chartXScale(domain: 0...10).chartYScale(domain: 0...10)))
}
do {
    let start = steps(.stepStart)
    expect(start, 75, 40, isRed, "stepStart: the next value holds from the previous point")
    expect(start, 225, 120, isRed, "stepStart: the second step")
    let center = steps(.stepCenter)
    expect(center, 30, 160, isRed, "stepCenter: the first value up to half way")
    expect(center, 150, 40, isRed, "stepCenter: the second around its point")
    expect(center, 270, 120, isRed, "stepCenter: the third from half way")
    let end = steps(.stepEnd)
    expect(end, 75, 160, isRed, "stepEnd: a value holds up to the next point")
    expect(end, 225, 40, isRed, "stepEnd: the second step")
    for (name, method) in [("catmullRom", InterpolationMethod.catmullRom), ("monotone", .monotone), ("cardinal", .cardinal)] {
        let p = steps(method)
        expect(p, 150, 40, isRed, "\(name): through the middle point")
        expect(p, 75, 100, isWhite, "\(name): a curve, not the straight segment")
    }
}
do {
    let p = picture(bare(Chart {
        ForEach([(1, 1), (2, 10), (3, 100), (4, 1000)], id: \.0) { p in
            PointMark(x: .value("x", p.0), y: .value("y", p.1)).symbolSize(100).foregroundStyle(red)
        }
    }.chartXScale(domain: 0...5).chartYScale(domain: 1...1000, type: .log)))
    expect(p, 120, 133, isRed, "log scale: 10 is a third up")
    expect(p, 180, 67, isRed, "log scale: 100 is two thirds up")
    expect(p, 180, 100, isWhite, "log scale: not on the linear place")
}
do {
    let day0 = Date(timeIntervalSinceReferenceDate: 0)
    func day(_ n: Int) -> Date { day0.addingTimeInterval(Double(n) * 86400) }
    let p = picture(bare(Chart {
        ForEach([2, 5, 8], id: \.self) { n in
            PointMark(x: .value("Day", day(n)), y: .value("y", 5)).symbolSize(100).foregroundStyle(red)
        }
    }.chartXScale(domain: day(0)...day(10)).chartYScale(domain: 0...10)))
    expect(p, 60, 100, isRed, "date scale: the second day")
    expect(p, 150, 100, isRed, "date scale: the fifth")
    expect(p, 240, 100, isRed, "date scale: the eighth")
}
do {
    let p = picture(bare(Chart {
        BarMark(x: .value("n", "A"), y: .value("y", 5)).foregroundStyle(red)
            .annotation(position: .top) { blue.frame(width: 20, height: 20) }
        BarMark(x: .value("n", "B"), y: .value("y", 8)).foregroundStyle(red)
            .annotation(position: .overlay) { blue.frame(width: 20, height: 20) }
    }.chartYScale(domain: 0...10)))
    expect(p, 75, 86, isBlue, "annotation above its bar")
    expect(p, 225, 120, isBlue, "annotation over its bar")
}

// The proxy: the plot area leaves room for the default axes, and positions and values invert each other.
var plotFrame = CGRect.zero
var positions: [CGFloat] = []
var values: [Double] = []
do {
    let p = picture(Chart {
        BarMark(x: .value("x", 1), y: .value("y", 4)).foregroundStyle(red)
        BarMark(x: .value("x", 2), y: .value("y", 8)).foregroundStyle(red)
    }.chartYScale(domain: 0...10).chartOverlay { proxy in
        GeometryReader { geometry -> Color in
            if let anchor = proxy.plotFrame {
                plotFrame = geometry[anchor]
                positions = [proxy.position(forX: 1) ?? -1, proxy.position(forY: 10) ?? -1, proxy.position(forY: 0) ?? -1]
                values = [proxy.value(atY: 0, as: Double.self) ?? -1]
            }
            return Color.clear
        }
    })
    check(plotFrame.width > 200 && plotFrame.width < 300 && plotFrame.height > 130 && plotFrame.height < 200,
          "the plot area leaves room for the axes \(plotFrame)")
    check(positions.count == 3 && abs(positions[1]) < 0.5 && abs(positions[2] - plotFrame.height) < 0.5,
          "positions span the plot \(positions)")
    check(values.first.map { abs($0 - 10) < 0.01 } ?? false, "value(atY: 0) is the top of the domain \(values)")
    if let x = positions.first {
        expect(p, Int(plotFrame.minX + x), Int(plotFrame.maxY) - 5, isRed, "a bar is where position(forX:) says")
    }
    var labelPixels = 0
    for y in Int(plotFrame.maxY) + 1..<height { for x in 0..<width where !isWhite(p.color(x, y)) { labelPixels += 1 } }
    check(labelPixels > 10, "x axis labels are drawn below the plot (\(labelPixels) pixels)")
    labelPixels = 0
    for y in 0..<Int(plotFrame.maxY) { for x in Int(plotFrame.maxX) + 2..<width where !isWhite(p.color(x, y)) { labelPixels += 1 } }
    check(labelPixels > 10, "y axis labels are drawn beside the plot (\(labelPixels) pixels)")
}

// Custom axis marks and a legend.
do {
    let p = picture(Chart {
        BarMark(x: .value("n", "A"), y: .value("y", 8)).foregroundStyle(by: .value("Kind", "one"))
    }.chartForegroundStyleScale(["one": red]).chartXAxis(.hidden)
        .chartYAxis { AxisMarks(position: .leading, values: [0, 5, 10]) { _ in
            AxisGridLine()
            AxisValueLabel()
        } })
    var legend = 0, left = 0
    for y in height - 20..<height { for x in 0..<width where isRed(p.color(x, y)) { legend += 1 } }
    for y in 0..<height - 30 { for x in 0..<14 where !isWhite(p.color(x, y)) { left += 1 } }
    check(legend > 20, "the legend shows the series colour (\(legend) pixels)")
    check(left > 5, "leading y axis labels are drawn (\(left) pixels)")
}

// The modifiers that change how marks look once placed.
do {
    var bar: BarMark { BarMark(x: .value("n", "A"), y: .value("y", 5)) }
    let p = picture(bare(Chart {
        BarMark(x: .value("n", "A"), yStart: .value("y", 0), yEnd: .value("y", 5)).foregroundStyle(red).offset(x: 0, yStart: -20, yEnd: -30)
    }.chartYScale(domain: 0...10)))
    expect(p, 150, 90, isRed, "offset(x:yStart:yEnd:): the upper edge moved up")
    expect(p, 150, 185, isWhite, "offset(x:yStart:yEnd:): the lower edge moved up")
    expect(p, 150, 70, isWhite, "offset(x:yStart:yEnd:): above the moved edge")
    let reversed = picture(bare(Chart {
        BarMark(x: .value("n", "A"), yStart: .value("y", 5), yEnd: .value("y", 0)).foregroundStyle(red).offset(x: 0, yStart: -20, yEnd: -30)
    }.chartYScale(domain: 0...10)))
    expect(reversed, 150, 90, isRed, "offset of a reversed range: yStart still moves the upper edge")
    expect(reversed, 150, 185, isWhite, "offset of a reversed range: yEnd the lower one")
    let value = picture(bare(Chart {
        BarMark(x: .value("n", "A"), y: .value("y", 5)).foregroundStyle(red).offset(x: 0, yStart: -20, yEnd: -30)
    }.chartYScale(domain: 0...10)))
    expect(value, 150, 103, isRed, "BarMark(x:y:) has no yStart: its top stays")
    expect(value, 150, 97, isWhite, "BarMark(x:y:): nothing above its top")
    expect(value, 150, 197, isRed, "BarMark(x:y:) has no yEnd: its foot stays")
    let masked = picture(bare(Chart {
        Plot { bar.foregroundStyle(red) }.mask { RectangleMark(yStart: .value("y", 0), yEnd: .value("y", 2)) }
    }.chartYScale(domain: 0...10)))
    expect(masked, 150, 180, isRed, "mask: kept where the mask is")
    expect(masked, 150, 130, isWhite, "mask: cut off elsewhere")
    let clipped = picture(bare(Chart {
        RectangleMark(xStart: .value("x", 0), xEnd: .value("x", 10), yStart: .value("y", 0), yEnd: .value("y", 5))
            .foregroundStyle(red).clipShape(Circle())
    }.chartXScale(domain: 0...10).chartYScale(domain: 0...10)))
    expect(clipped, 150, 150, isRed, "clipShape: inside the shape, which fills the mark")
    expect(clipped, 30, 110, isWhite, "clipShape: outside it")
    expect(clipped, 70, 150, isWhite, "clipShape: beside the circle")
    let layered = picture(bare(Chart {
        ForEach([0, 3], id: \.self) { x in
            RectangleMark(xStart: .value("x", x), xEnd: .value("x", x + 7), yStart: .value("y", 0), yEnd: .value("y", 5)).foregroundStyle(red)
        }.compositingLayer { $0.opacity(0.5) }
    }.chartXScale(domain: 0...10).chartYScale(domain: 0...10)))
    let one = layered.color(30, 150).g, both = layered.color(150, 150).g
    check(one > 90 && one < 170 && abs(one - both) < 10, "compositingLayer: the marks are faded as one (\(one), \(both))")
}

// Plot, RulePlot and a symbol's border.
do {
    struct Spread: Identifiable { let id: Int; let low: Int; let high: Int }
    let p = picture(bare(Chart {
        RulePlot([Spread(id: 5, low: 2, high: 8)], x: .value("x", \.id), yStart: .value("low", \.low), yEnd: .value("high", \.high))
            .foregroundStyle(red).lineStyle(StrokeStyle(lineWidth: 6))
    }.chartXScale(domain: 0...10).chartYScale(domain: 0...10)))
    expect(p, 150, 100, isRed, "RulePlot: the rule")
    expect(p, 150, 20, isWhite, "RulePlot: above its end")
    let ring = picture(bare(Chart {
        PointMark(x: .value("x", 5), y: .value("y", 5)).symbolSize(3600).symbol(BasicChartSymbolShape.square.strokeBorder(lineWidth: 8))
            .foregroundStyle(red)
    }).chartXScale(domain: 0...10).chartYScale(domain: 0...10))
    expect(ring, 150, 100, isWhite, "strokeBorder: the middle is empty")
    var border = 0
    for x in 150..<200 where isRed(ring.color(x, 100)) { border += 1 }
    check(border >= 4, "strokeBorder: the border is drawn (\(border) pixels)")
}

// A scrollable chart shows the window of the domain that starts at the bound position.
do {
    var position = 5
    let p = picture(bare(Chart {
        ForEach([1, 7], id: \.self) { x in PointMark(x: .value("x", x), y: .value("y", 5)).symbolSize(100).foregroundStyle(x < 5 ? red : blue) }
    }.chartXScale(domain: 0...10).chartYScale(domain: 0...10))
        .chartScrollableAxes(.horizontal).chartXVisibleDomain(length: 5)
        .chartScrollPosition(x: Binding(get: { position }, set: { position = $0 })))
    expect(p, 120, 100, isBlue, "chartScrollPosition: 7 is two fifths into the window from 5")
    var left = 0
    for x in 0..<width where isRed(p.color(x, 100)) { left += 1 }
    check(left == 0, "a value left of the window is not drawn (\(left) pixels)")
    let points = bare(Chart {
        ForEach([1, 7], id: \.self) { x in PointMark(x: .value("x", x), y: .value("y", 5)).symbolSize(100).foregroundStyle(x < 5 ? red : blue) }
    }.chartXScale(domain: 0...10).chartYScale(domain: 0...10))
    expect(picture(points.chartXVisibleDomain(length: 5)), 210, 100, isBlue, "a chart that does not scroll shows the whole domain")
    expect(picture(points.chartScrollableAxes(.horizontal).chartXVisibleDomain(length: 5).chartScrollPosition(x: .constant(9))),
           120, 100, isBlue, "a position past the end shows the last window")
}

// The domain of the y scale, and an annotation kept inside the plot.
do {
    var domain: [Double] = []
    _ = picture(Chart { BarMark(x: .value("x", "a"), y: .value("y", 7)) }.chartYScale(domain: 2...20).chartOverlay { proxy in
        Color.clear.onAppear { domain = proxy.yDomain(dataType: Double.self) }
    })
    check(domain == [2, 20], "ChartProxy.yDomain \(domain)")
    let p = picture(bare(Chart {
        BarMark(x: .value("n", "A"), y: .value("y", 10)).foregroundStyle(red)
            .annotation(position: .top, overflowResolution: .init(x: .fit(to: .plot), y: .fit(to: .plot))) { blue.frame(width: 20, height: 20) }
    }.chartYScale(domain: 0...10)))
    expect(p, 150, 10, isBlue, "overflowResolution fit: the annotation stays inside")
    let free = picture(bare(Chart {
        BarMark(x: .value("n", "A"), y: .value("y", 10)).foregroundStyle(red)
            .annotation(position: .top, overflowResolution: .automatic) { blue.frame(width: 20, height: 20) }
    }.chartYScale(domain: 0...10)).frame(width: 200, height: 100))
    expect(free, 150, 40, isBlue, "automatic overflow resolution leaves the annotation above the chart")
}

// An axis style wraps the whole axis.
do {
    let p = picture(Chart { BarMark(x: .value("n", "A"), y: .value("y", 5)).foregroundStyle(red) }
        .chartYAxis(.hidden).chartXAxisStyle { $0.opacity(0) })
    var ink = 0
    for y in height - 12..<height { for x in 0..<width where !isWhite(p.color(x, y)) && !isRed(p.color(x, y)) { ink += 1 } }
    check(ink == 0, "chartXAxisStyle: the labels are faded out (\(ink) pixels)")
    // macOS draws nothing behind the axis content, so the visible case is a style that leaves it as it is.
    let chart = Chart { BarMark(x: .value("n", "A"), y: .value("y", 5)).foregroundStyle(red) }
    let x = picture(chart.chartYAxis(.hidden).chartXAxisStyle { $0.opacity(1) })
    var labels = 0
    for y in height - 12..<height { for column in 0..<width where !isWhite(x.color(column, y)) && !isRed(x.color(column, y)) { labels += 1 } }
    check(labels > 10, "chartXAxisStyle: the styled axis is drawn (\(labels) pixels)")
    func beside(_ p: Picture) -> Int {
        var count = 0
        for row in 0..<height { for column in width - 10..<width where !isWhite(p.color(column, row)) && !isRed(p.color(column, row)) { count += 1 } }
        return count
    }
    let y = beside(picture(chart.chartXAxis(.hidden).chartYAxisStyle { $0.opacity(1) }))
    check(y > 10, "chartYAxisStyle: the styled axis is drawn (\(y) pixels)")
    let faded = beside(picture(chart.chartXAxis(.hidden).chartYAxisStyle { $0.opacity(0) }))
    check(faded == 0, "chartYAxisStyle: the labels are faded out (\(faded) pixels)")
}

// What a mark's styles span, and fills at fractional or non-finite places.
do {
    let gradient = LinearGradient(gradient: Gradient(colors: [red, blue]), startPoint: .top, endPoint: .bottom)
    var half: RectangleMark {
        RectangleMark(xStart: .value("x", 0), xEnd: .value("x", 10), yStart: .value("y", 0), yEnd: .value("y", 5))
    }
    func drawn<C: ChartContent>(_ content: C) -> Picture {
        picture(bare(Chart { content }.chartXScale(domain: 0...10).chartYScale(domain: 0...10)))
    }
    let own = drawn(half.foregroundStyle(gradient)).color(150, 110)
    check(own.r > 190 && own.b < 100, "a gradient spans the mark \(own)")
    let plot = drawn(half.foregroundStyle(gradient).alignsMarkStylesWithPlotArea()).color(150, 110)
    check(plot.r > 90 && plot.r < 170 && plot.b > 130 && plot.b < 210, "alignsMarkStylesWithPlotArea: it spans the plot \(plot)")
    let shadow = drawn(RectangleMark(xStart: .value("x", 2), xEnd: .value("x", 5), yStart: .value("y", 0), yEnd: .value("y", 5))
        .foregroundStyle(red).shadow(color: blue, radius: 0, x: 60))
    expect(shadow, 180, 150, isBlue, "shadow: beside the mark")

    // 3 of 0...7 is at 128.57 points.
    let joined = picture(bare(Chart {
        RectangleMark(xStart: .value("x", 0), xEnd: .value("x", 3), yStart: .value("y", 0), yEnd: .value("y", 10)).foregroundStyle(red)
        RectangleMark(xStart: .value("x", 3), xEnd: .value("x", 7), yStart: .value("y", 0), yEnd: .value("y", 10)).foregroundStyle(red)
    }.chartXScale(domain: 0...7).chartYScale(domain: 0...10)))
    for x in 127...130 { expect(joined, x, 100, isRed, "adjacent rectangles: no seam") }
    let missing = picture(bare(Chart {
        BarMark(x: .value("n", "A"), y: .value("y", 5)).foregroundStyle(red)
        BarMark(x: .value("n", "B"), y: .value("y", Double.nan)).foregroundStyle(red)
    }.chartYScale(domain: 0...10)))
    expect(missing, 75, 150, isRed, "a NaN value elsewhere leaves a bar as it is")
}

// Not covered: compositingLayer of axis content.

// Apple's SDK does not offer ChartContent.blendMode to programs, so only our Charts is checked.
#if DARLING || OWN_CHARTS
do {
    let view = bare(Chart {
        RectangleMark(xStart: .value("x", 0), xEnd: .value("x", 7), yStart: .value("y", 0), yEnd: .value("y", 10)).foregroundStyle(blue)
        RectangleMark(xStart: .value("x", 3), xEnd: .value("x", 10), yStart: .value("y", 0), yEnd: .value("y", 10)).foregroundStyle(red)
            .blendMode(.multiply)
    }.chartXScale(domain: 0...10).chartYScale(domain: 0...10))
#if DARLING
    let p = picture(view)
#else
    // CALayer.render leaves blend modes out on macOS.
    let bytes = MainActor.assumeIsolated {
        let renderer = ImageRenderer(content: view.frame(width: CGFloat(width), height: CGFloat(height)).background(Color.white))
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        bytes.withUnsafeMutableBytes { buffer in
            CGContext(data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                .draw(renderer.cgImage!, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return bytes
    }
    let p = Picture(bytes: bytes)
#endif
    let both = p.color(150, 100)
    check(both.r < 90 && both.b < 90, "blendMode(.multiply): red over blue is dark \(both)")
    expect(p, 250, 100, isRed, "blendMode: the mark alone keeps its colour")
}
#endif

print(failures == 0 ? "PASS: swiftui_gui_charts_marks" : "FAIL: swiftui_gui_charts_marks (\(failures))")
exit(failures == 0 ? 0 : 1)
