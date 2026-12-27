// Copyright (C) 2026 Lubos Dolezel
//
// Draws a chart: scales from the marks, then gridlines, marks, axis labels and the legend as SwiftUI shapes and texts.

import Foundation
import SwiftUI

struct PathShape: Shape {
    let shape: Path
    func path(in rect: CGRect) -> Path { shape }
}

struct ChartRenderer: View {
    let marks: [Mark]
    let configuration: ChartConfiguration
    @State private var position: Datum?
    @State private var dragOrigin: Double?

    var body: some View {
        GeometryReader { geometry in
            ChartDrawing(marks: marks, configuration: configuration, size: geometry.size,
                         scroll: ScrollState(position: $position, dragOrigin: $dragOrigin)).view
        }
        .frame(minWidth: 0, idealWidth: 200, minHeight: 0, idealHeight: 200)
    }
}

private struct Element: Identifiable {
    let id: Int
    let view: AnyView
}

private struct Layers: View {
    let elements: [Element]
    let size: CGSize

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(elements) { $0.view }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }
}

private struct Canvasful {
    var elements: [Element] = []
    let size: CGSize

    mutating func add<V: View>(_ view: V) {
        elements.append(Element(id: elements.count, view: AnyView(view)))
    }

    /// Styles such as gradients span the whole canvas; otherwise they span the path that is filled.
    /// QUIRK: a rectangle mark's styles span the mark, not the plot, unless it asks (black-box observation on macOS
    /// 26.7.3 (tier 2), swiftui_gui_charts_marks). GUESS: the other mark types do the same.
    var stylesSpanCanvas = true

    mutating func fill(_ path: Path, _ style: AnyShapeStyle, opacity: Double = 1) {
        guard !path.isEmpty else { return }
        // Whole points, so that the path keeps its place; a path with no finite box keeps the canvas.
        let box = path.boundingRect.integral
        if stylesSpanCanvas || !(box.minX.isFinite && box.minY.isFinite && box.width.isFinite && box.height.isFinite) {
            add(PathShape(shape: path).fill(style).frame(width: size.width, height: size.height).opacity(opacity))
            return
        }
        add(PathShape(shape: path.offsetBy(dx: -box.minX, dy: -box.minY)).fill(style).frame(width: box.width, height: box.height)
            .position(x: box.midX, y: box.midY).frame(width: size.width, height: size.height).opacity(opacity))
    }

    mutating func stroke(_ path: Path, _ style: AnyShapeStyle, _ stroke: StrokeStyle, opacity: Double = 1) {
        fill(path.strokedPath(stroke), style, opacity: opacity)
    }

    /// What was drawn for one mark, with the effects that apply to the mark as a whole.
    func applying(_ mark: Mark, frame: CGRect, mask: Canvasful?) -> Canvasful {
        if mask == nil && mark.clip == nil && mark.shadow == nil && mark.blendMode == nil { return self }
        var view = AnyView(Layers(elements: elements, size: size))
        if let mask { view = AnyView(view.mask(Layers(elements: mask.elements, size: size))) }
        if let clip = mark.clip { view = AnyView(view.clipShape(PathShape(shape: clip.path(frame)), style: clip.style)) }
        if let shadow = mark.shadow { view = AnyView(view.shadow(color: shadow.color, radius: shadow.radius, x: shadow.x, y: shadow.y)) }
        if let mode = mark.blendMode { view = AnyView(view.blendMode(mode)) }
        var result = Canvasful(size: size)
        result.add(view)
        return result
    }

    /// Puts another canvas on top, as one view when there is something to apply to it.
    mutating func add(_ other: Canvasful, applying modifiers: [(AnyView) -> AnyView]) {
        if modifiers.isEmpty {
            for element in other.elements { add(element.view) }
        } else if !other.elements.isEmpty {
            add(modifiers.reduce(AnyView(Layers(elements: other.elements, size: other.size).compositingGroup())) { $1($0) })
        }
    }

    /// Puts the marks on top in order; neighbours of one group become one view.
    /// A group whose marks `zIndex` separates becomes several layers.
    mutating func add(_ drawn: [(Canvasful, ArraySlice<MarkGroup>)]) {
        var i = 0
        while i < drawn.count {
            guard let group = drawn[i].1.last else {
                for element in drawn[i].0.elements { add(element.view) }
                i += 1
                continue
            }
            var members: [(Canvasful, ArraySlice<MarkGroup>)] = []
            while i < drawn.count && drawn[i].1.last === group {
                members.append((drawn[i].0, drawn[i].1.dropLast()))
                i += 1
            }
            var inner = Canvasful(size: size)
            inner.add(members)
            add(group.apply(AnyView(Layers(elements: inner.elements, size: size).compositingGroup())))
        }
    }
}

/// An estimate of the width of a label in the axis font; there is no text measurement before layout.
private func textWidth(_ s: String) -> CGFloat { CGFloat(s.count) * 6 + 2 }

private let labelFont = Font.system(size: 10)
private let labelHeight: CGFloat = 14
private let gridStyle = AnyShapeStyle(Color.gray.opacity(0.3))
private let labelStyle = Color.gray

private struct Extent {
    var lower: CGFloat
    var upper: CGFloat
    var middle: CGFloat { (lower + upper) / 2 }
    var length: CGFloat { upper - lower }
}

/// Where a stacked bar or area starts and ends, in data units.
private struct Span {
    var base: Double
    var top: Double
}

@MainActor private struct ChartDrawing {
    var marks: [Mark]
    let configuration: ChartConfiguration
    let size: CGSize
    let scroll: ScrollState

    private var spans: [Int: Span] = [:]
    private var horizontal = false
    private var halfSlotX = 0.0
    private var halfSlotY = 0.0

    init(marks: [Mark], configuration: ChartConfiguration, size: CGSize, scroll: ScrollState) {
        self.scroll = scroll
        self.marks = marks
        self.configuration = configuration
        self.size = size
    }

    // MARK: Data

    private mutating func stack() {
        let bars = marks.filter { $0.kind == .bar || $0.kind == .area }
        let yCategorical = bars.contains { if case .category? = $0.y { return true }; return false }
        let xCategorical = bars.contains { if case .category? = $0.x { return true }; return false }
        horizontal = yCategorical && !xCategorical

        var positive: [String: Double] = [:]
        var negative: [String: Double] = [:]
        var totals: [String: Double] = [:]
        var keys: [Int: String] = [:]
        for (i, mark) in marks.enumerated() where mark.kind == .bar || mark.kind == .area {
            let along = horizontal ? mark.x : mark.y
            let end = horizontal ? mark.xEnd : mark.yEnd
            let across = horizontal ? mark.y : mark.x
            guard let value = along?.scalar, end == nil else { continue }
            guard mark.stacking != .unstacked else { continue }
            let key = "\(mark.kind)|\(String(describing: across))|\(mark.positionKey ?? "")"
            keys[i] = key
            totals[key, default: 0] += abs(value)
        }
        for (i, mark) in marks.enumerated() {
            guard let key = keys[i], let value = (horizontal ? mark.x : mark.y)?.scalar else { continue }
            let v = mark.stacking == .normalized ? (totals[key]! == 0 ? 0 : value / totals[key]!) : value
            let base = v < 0 ? negative[key, default: 0] : positive[key, default: 0]
            spans[i] = Span(base: base, top: base + v)
            if v < 0 { negative[key] = base + v } else { positive[key] = base + v }
        }
        for (i, mark) in marks.enumerated() where mark.stacking == .center {
            guard let key = keys[i], let span = spans[i] else { continue }
            let shift = totals[key]! / 2
            spans[i] = Span(base: span.base - shift, top: span.top - shift)
        }
    }

    private func dimension(_ horizontalAxis: Bool) -> DimensionData {
        var data = DimensionData()
        for (i, mark) in marks.enumerated() {
            let isValueAxis = horizontalAxis == horizontal
            if let span = spans[i], isValueAxis {
                data.values += [.number(span.base), .number(span.top)]
                data.fromZero = true
                continue
            }
            if let v = horizontalAxis ? mark.x : mark.y { data.values.append(v) }
            if let v = horizontalAxis ? mark.xEnd : mark.yEnd { data.values.append(v) }
            if (mark.kind == .bar || mark.kind == .area) && isValueAxis && (horizontalAxis ? mark.xEnd : mark.yEnd) == nil {
                data.fromZero = true
            }
        }
        return data
    }

    /// Half the distance between neighbouring bars on a continuous axis, so that the outer bars fit.
    private func halfSlot(_ horizontalAxis: Bool) -> Double {
        guard horizontalAxis != horizontal else { return 0 }
        let values = marks.compactMap { mark -> Double? in
            guard mark.kind == .bar || mark.kind == .rectangle else { return nil }
            guard (horizontalAxis ? mark.xEnd : mark.yEnd) == nil else { return nil }
            return (horizontalAxis ? mark.x : mark.y)?.scalar
        }
        let sorted = Set(values).sorted()
        guard let first = sorted.first else { return 0 }
        let gaps = zip(sorted.dropFirst(), sorted).map { $0 - $1 }
        return (gaps.min() ?? max(1, abs(first) * 0.1)) / 2
    }

    // MARK: Styles

    private func legendEntries() -> [LegendEntry] {
        var keys: [Datum] = configuration.styles.domain ?? []
        for mark in marks {
            if let key = mark.styleKey, !keys.contains(key) { keys.append(key) }
        }
        guard marks.contains(where: { $0.styleKey != nil }) else { return [] }
        return keys.enumerated().map { i, key in
            var style = configuration.styles.mapping?(key)
            if style == nil, let range = configuration.styles.range, !range.isEmpty { style = range[i % range.count] }
            return LegendEntry(id: i, name: key.name, style: style ?? AnyShapeStyle(seriesColors[i % seriesColors.count]))
        }
    }

    private func style(of mark: Mark, _ layout: ChartLayout) -> AnyShapeStyle {
        if let style = mark.style { return style }
        if let key = mark.styleKey, let style = layout.style(for: key.name) { return style }
        return AnyShapeStyle(Color.blue)
    }

    // MARK: Axes

    private func specs(_ axis: AxisConfiguration) -> [AxisSpec] {
        axis.specs ?? [AxisSpec(position: .automatic, values: .automatic, items: { _ in
            [AxisItem(kind: .gridLine), AxisItem(kind: .label(nil, text: nil))]
        })]
    }

    private func marked(_ scale: PositionScale, _ spec: AxisSpec) -> [(Tick, [AxisItem])] {
        let list = ticks(for: scale, values: spec.values)
        return list.enumerated().map { i, tick in (tick, spec.items(AxisValue(datum: tick.value, index: i, count: list.count))) }
    }

    private func labelWidth(_ scale: PositionScale, _ axis: AxisConfiguration) -> CGFloat {
        var width: CGFloat = 0
        for spec in specs(axis) {
            for (tick, items) in marked(scale, spec) {
                for item in items {
                    if case .label(let view, let text) = item.kind {
                        width = max(width, view != nil ? 32 : textWidth(text ?? tick.label))
                    }
                }
            }
        }
        return width
    }

    private func leading(_ axis: AxisConfiguration, _ side: String = "leading") -> Bool {
        specs(axis).contains { $0.position.name == side }
    }

    // MARK: Geometry

    private func extent(_ mark: Mark, horizontalAxis: Bool, scale: PositionScale?, length: CGFloat, groups: [String]) -> Extent {
        let start = horizontalAxis ? mark.fixedXStart : mark.fixedYStart
        let end = horizontalAxis ? mark.fixedXEnd : mark.fixedYEnd
        let value = horizontalAxis ? mark.x : mark.y
        let upper = horizontalAxis ? mark.xEnd : mark.yEnd
        let dimension = horizontalAxis ? mark.width : mark.height
        let automatic: CGFloat = mark.kind == .bar ? 0.8 : 1
        guard let value, let scale else { return Extent(lower: start ?? 0, upper: end ?? length) }
        if let upper, let a = scale.position(value), let b = scale.position(upper) {
            var result = Extent(lower: min(a, b), upper: max(a, b))
            // A date with a unit covers the unit, with the usual gap between neighbours.
            if case .date = value, mark.kind == .bar, horizontalAxis != horizontal {
                let width = dimension.resolve(in: result.length, automatic: automatic)
                result = Extent(lower: result.middle - width / 2, upper: result.middle + width / 2)
            }
            return result
        }
        guard var center = scale.position(value) else { return Extent(lower: 0, upper: 0) }
        var slot = scale.bandWidth ?? 0
        if slot == 0 {
            let half = horizontalAxis ? halfSlotX : halfSlotY
            if half > 0, let v = value.scalar { slot = abs(scale.position(scalar: v + half) - scale.position(scalar: v - half)) }
            if slot == 0 { slot = 10 }
        }
        var width = dimension.resolve(in: slot, automatic: automatic)
        if let key = mark.positionKey, let index = groups.firstIndex(of: key), horizontalAxis != horizontal {
            let each = width / CGFloat(groups.count)
            center += -width / 2 + each * (CGFloat(index) + 0.5)
            width = each
        }
        return Extent(lower: center - width / 2, upper: center + width / 2)
    }

    private func valueExtent(_ index: Int, _ mark: Mark, horizontalAxis: Bool, scale: PositionScale?, length: CGFloat) -> Extent {
        guard let scale else { return Extent(lower: 0, upper: length) }
        if let span = spans[index] {
            let a = scale.position(scalar: span.base), b = scale.position(scalar: span.top)
            return Extent(lower: min(a, b), upper: max(a, b))
        }
        let value = horizontalAxis ? mark.x : mark.y
        let end = horizontalAxis ? mark.xEnd : mark.yEnd
        guard let value, let a = scale.position(value) else { return Extent(lower: 0, upper: length) }
        let b: CGFloat
        if let end, let p = scale.position(end) {
            b = p
        } else if case .continuous(let lower, let upper, _) = scale.kind {
            b = scale.position(scalar: min(max(0, min(lower, upper)), max(lower, upper)))
        } else {
            b = horizontalAxis ? 0 : length
        }
        return Extent(lower: min(a, b), upper: max(a, b))
    }

    private func point(_ mark: Mark, _ layout: ChartLayout) -> CGPoint {
        let x = mark.x.flatMap { layout.x?.position($0) } ?? mark.fixedXStart ?? layout.plot.width / 2
        let y = mark.y.flatMap { layout.y?.position($0) } ?? mark.fixedYStart ?? layout.plot.height / 2
        return CGPoint(x: x + mark.offset.width, y: y + mark.offset.height)
    }

    /// QUIRK: `yStart` moves the upper edge on screen and `yEnd` the lower one, whatever the values are, and only marks
    /// that span a range have them (black-box observation on macOS 26.7.3 (tier 2), swiftui_gui_charts_marks).
    private func offsetEnds(_ ys: Extent, _ mark: Mark) -> Extent {
        guard mark.yEnd != nil || mark.fixedYStart != nil || mark.fixedYEnd != nil else { return ys }
        return Extent(lower: ys.lower + mark.startOffset, upper: ys.upper + mark.endOffset)
    }

    // MARK: Lines

    private func extend(_ path: inout Path, _ points: [CGPoint], _ method: InterpolationMethod) {
        guard points.count > 1 else { return }
        switch method.storage {
        case .linear:
            for p in points.dropFirst() { path.addLine(to: p) }
        case .step(let t):
            for (a, b) in zip(points, points.dropFirst()) {
                let x = a.x + (b.x - a.x) * t
                path.addLine(to: CGPoint(x: x, y: a.y))
                path.addLine(to: CGPoint(x: x, y: b.y))
                path.addLine(to: b)
            }
        case .cardinal, .catmullRom:
            var factor: CGFloat = 1.0 / 6
            if case .cardinal(let tension) = method.storage { factor = (1 - tension) / 6 }
            for i in 0..<(points.count - 1) {
                let p0 = points[max(0, i - 1)], p1 = points[i], p2 = points[i + 1], p3 = points[min(points.count - 1, i + 2)]
                path.addCurve(to: p2, control1: CGPoint(x: p1.x + (p2.x - p0.x) * factor, y: p1.y + (p2.y - p0.y) * factor),
                              control2: CGPoint(x: p2.x - (p3.x - p1.x) * factor, y: p2.y - (p3.y - p1.y) * factor))
            }
        case .monotone:
            // Fritsch-Carlson tangents: the curve never overshoots the data.
            let slopes = zip(points, points.dropFirst()).map { a, b in b.x == a.x ? 0 : (b.y - a.y) / (b.x - a.x) }
            var tangents = [CGFloat](repeating: 0, count: points.count)
            tangents[0] = slopes[0]
            tangents[points.count - 1] = slopes[slopes.count - 1]
            for i in 1..<(points.count - 1) {
                tangents[i] = slopes[i - 1] * slopes[i] <= 0 ? 0 : 2 / (1 / slopes[i - 1] + 1 / slopes[i])
            }
            for i in 0..<(points.count - 1) {
                let a = points[i], b = points[i + 1]
                let third = (b.x - a.x) / 3
                path.addCurve(to: b, control1: CGPoint(x: a.x + third, y: a.y + tangents[i] * third),
                              control2: CGPoint(x: b.x - third, y: b.y - tangents[i + 1] * third))
            }
        }
    }

    // MARK: Marks

    private func drawSymbol(_ mark: Mark, at center: CGPoint, _ layout: ChartLayout, symbols: [String], into canvas: inout Canvasful) -> CGRect {
        let side = (mark.symbolArea ?? 50).squareRoot()
        let rect = CGRect(x: center.x - side / 2, y: center.y - side / 2, width: side, height: side)
        if let view = mark.symbolView {
            canvas.add(view.position(x: center.x, y: center.y).frame(width: canvas.size.width, height: canvas.size.height))
            return rect
        }
        var shape = mark.symbol
        if shape == nil, let key = mark.symbolKey, let index = symbols.firstIndex(of: key) {
            let all: [BasicChartSymbolShape] = [.circle, .square, .triangle, .diamond, .pentagon, .plus, .cross, .asterisk]
            shape = AnyChartSymbolShape(all[index % all.count])
        }
        canvas.fill((shape ?? AnyChartSymbolShape(BasicChartSymbolShape.circle)).path(in: rect), style(of: mark, layout), opacity: mark.opacity)
        return rect
    }

    private func draw(_ layout: ChartLayout, into canvas: inout Canvasful) -> [(Annotation, CGRect)] {
        var annotations: [(Annotation, CGRect)] = []
        let width = layout.plot.width, height = layout.plot.height
        var groups: [String] = []
        var symbols: [String] = []
        for mark in marks {
            if let key = mark.positionKey, !groups.contains(key) { groups.append(key) }
            if let key = mark.symbolKey, !symbols.contains(key) { symbols.append(key) }
        }
        let order = marks.indices.sorted { marks[$0].zIndex != marks[$1].zIndex ? marks[$0].zIndex < marks[$1].zIndex : $0 < $1 }
        // Marks of one line or area are joined, whatever lies between them in the content.
        func seriesKey(_ m: Mark) -> String {
            "\(m.kind)|\(m.styleKey?.name ?? "")|\(m.series ?? "")|\(m.symbolKey ?? "")|\(m.positionKey ?? "")"
        }
        var series: [String: [Int]] = [:]
        for i in order where marks[i].kind == .line || marks[i].kind == .area {
            series[seriesKey(marks[i]), default: []].append(i)
        }
        let sectors = order.filter { marks[$0].kind == .sector }
        let total = sectors.reduce(0.0) { $0 + abs(marks[$1].angle ?? 0) }
        var turned = 0.0
        let lineKeys = order.compactMap { marks[$0].lineStyleKey }.reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }

        var drawn: [(Canvasful, ArraySlice<MarkGroup>)] = []
        for i in order {
            let mark = marks[i]
            let move = CGAffineTransform(translationX: mark.offset.width, y: mark.offset.height)
            var bounds: CGRect?
            var layer = Canvasful(size: canvas.size)
            layer.stylesSpanCanvas = mark.alignsStyleWithPlot
            switch mark.kind {
            case .bar, .rectangle:
                let xs: Extent, ys: Extent
                if mark.kind == .bar && !horizontal {
                    xs = extent(mark, horizontalAxis: true, scale: layout.x, length: width, groups: groups)
                    ys = mark.y == nil ? Extent(lower: mark.fixedYStart ?? 0, upper: mark.fixedYEnd ?? height)
                        : valueExtent(i, mark, horizontalAxis: false, scale: layout.y, length: height)
                } else if mark.kind == .bar {
                    ys = extent(mark, horizontalAxis: false, scale: layout.y, length: height, groups: groups)
                    xs = mark.x == nil ? Extent(lower: mark.fixedXStart ?? 0, upper: mark.fixedXEnd ?? width)
                        : valueExtent(i, mark, horizontalAxis: true, scale: layout.x, length: width)
                } else {
                    xs = extent(mark, horizontalAxis: true, scale: layout.x, length: width, groups: groups)
                    ys = extent(mark, horizontalAxis: false, scale: layout.y, length: height, groups: groups)
                }
                let moved = offsetEnds(ys, mark)
                let rect = CGRect(x: xs.lower, y: moved.lower, width: max(0, xs.length), height: max(0, moved.length))
                let radius = min(mark.cornerRadius, rect.width / 2, rect.height / 2)
                let path = radius > 0 ? Path(roundedRect: rect, cornerRadius: radius) : Path(rect)
                layer.fill(path.applying(move), style(of: mark, layout), opacity: mark.opacity)
                bounds = rect.applying(move)
            case .rule:
                var path = Path()
                if mark.x != nil && mark.xEnd == nil {
                    let x = mark.x.flatMap { layout.x?.position($0) } ?? 0
                    let ys: Extent
                    if let y = mark.y, let end = mark.yEnd, let a = layout.y?.position(y), let b = layout.y?.position(end) {
                        ys = Extent(lower: min(a, b), upper: max(a, b))
                    } else {
                        ys = Extent(lower: mark.fixedYStart ?? 0, upper: mark.fixedYEnd ?? height)
                    }
                    let moved = offsetEnds(ys, mark)
                    path.move(to: CGPoint(x: x, y: moved.lower))
                    path.addLine(to: CGPoint(x: x, y: moved.upper))
                } else {
                    let y = mark.y.flatMap { layout.y?.position($0) } ?? mark.fixedYStart ?? height / 2
                    var xs = Extent(lower: mark.fixedXStart ?? 0, upper: mark.fixedXEnd ?? width)
                    if let x = mark.x, let end = mark.xEnd, let a = layout.x?.position(x), let b = layout.x?.position(end) {
                        xs = Extent(lower: min(a, b), upper: max(a, b))
                    }
                    path.move(to: CGPoint(x: xs.lower, y: y))
                    path.addLine(to: CGPoint(x: xs.upper, y: y))
                }
                path = path.applying(move)
                layer.stroke(path, style(of: mark, layout), mark.lineStyle ?? StrokeStyle(lineWidth: 1), opacity: mark.opacity)
                bounds = path.boundingRect
            case .point:
                bounds = drawSymbol(mark, at: point(mark, layout), layout, symbols: symbols, into: &layer)
            case .line:
                let key = seriesKey(mark)
                if series[key]?.first == i {
                    let points = series[key]!.map { point(marks[$0], layout) }
                    var path = Path()
                    path.move(to: points[0])
                    extend(&path, points, mark.interpolation)
                    var stroke = mark.lineStyle ?? StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)
                    if mark.lineStyle == nil, let k = mark.lineStyleKey, let n = lineKeys.firstIndex(of: k), n > 0 {
                        stroke.dash = [[6, 3], [2, 2], [8, 3, 2, 3]][(n - 1) % 3]
                    }
                    layer.stroke(path, style(of: mark, layout), stroke, opacity: mark.opacity)
                }
                if mark.showsSymbol { _ = drawSymbol(mark, at: point(mark, layout), layout, symbols: symbols, into: &layer) }
                let p = point(mark, layout)
                bounds = CGRect(x: p.x, y: p.y, width: 0, height: 0)
            case .area:
                let key = seriesKey(mark)
                if series[key]?.first == i {
                    var upper: [CGPoint] = [], lower: [CGPoint] = []
                    for j in series[key]! {
                        let m = marks[j]
                        if let end = m.xEnd, let y = m.y, let a = m.x.flatMap({ layout.x?.position($0) }),
                           let b = layout.x?.position(end), let p = layout.y?.position(y) {
                            upper.append(CGPoint(x: b, y: p))
                            lower.append(CGPoint(x: a, y: p))
                            continue
                        }
                        let x = m.x.flatMap { layout.x?.position($0) } ?? 0
                        let ys = valueExtent(j, m, horizontalAxis: false, scale: layout.y, length: height)
                        var top = ys.lower, base = ys.upper
                        if let span = spans[j], let scale = layout.y {
                            top = scale.position(scalar: span.top)
                            base = scale.position(scalar: span.base)
                        } else if m.yEnd == nil, (m.y?.scalar ?? 0) < 0 {
                            (top, base) = (base, top)
                        }
                        upper.append(CGPoint(x: x, y: top))
                        lower.append(CGPoint(x: x, y: base))
                    }
                    var path = Path()
                    path.move(to: upper[0])
                    extend(&path, upper, mark.interpolation)
                    let back = Array(lower.reversed())
                    path.addLine(to: back[0])
                    extend(&path, back, mark.interpolation)
                    path.closeSubpath()
                    layer.fill(path.applying(move), style(of: mark, layout), opacity: mark.opacity)
                }
                let p = point(mark, layout)
                bounds = CGRect(x: p.x, y: p.y, width: 0, height: 0)
            case .sector:
                guard total > 0 else { break }
                let center = CGPoint(x: width / 2 + mark.offset.width, y: height / 2 + mark.offset.height)
                let radius = min(width, height) / 2
                let outer: CGFloat
                switch mark.outerRadius.storage {
                case .automatic: outer = radius
                case .fixed(let v): outer = v
                case .ratio(let v): outer = radius * v
                case .inset(let v): outer = max(0, radius - v)
                }
                let inner: CGFloat
                switch mark.innerRadius.storage {
                case .automatic: inner = 0
                case .fixed(let v): inner = v
                case .ratio(let v): inner = outer * v
                case .inset(let v): inner = max(0, outer - v)
                }
                let sweep = abs(mark.angle ?? 0) / total * 2 * .pi
                let gap = outer > 0 ? Double(mark.angularInset / outer) : 0
                let start = turned - .pi / 2 + gap / 2
                let end = max(start, turned - .pi / 2 + sweep - gap / 2)
                turned += sweep
                var path = Path()
                path.addArc(center: center, radius: outer, startAngle: .radians(start), endAngle: .radians(end), clockwise: false)
                if inner > 0 {
                    path.addArc(center: center, radius: inner, startAngle: .radians(end), endAngle: .radians(start), clockwise: true)
                } else if sweep < 2 * .pi - 1e-9 {
                    path.addLine(to: center)
                }
                path.closeSubpath()
                layer.fill(path, style(of: mark, layout), opacity: mark.opacity)
                let mid = (start + end) / 2
                let r = Double(inner + outer) / 2
                bounds = CGRect(x: center.x + CGFloat(r * cos(mid)), y: center.y + CGFloat(r * sin(mid)), width: 0, height: 0)
            }
            var mask: Canvasful?
            if let content = mark.mask {
                var masking = self
                masking.marks = content
                masking.spans = [:]
                masking.stack()
                var stencil = Canvasful(size: canvas.size)
                _ = masking.draw(layout, into: &stencil)
                mask = stencil
            }
            // A mark without an area of its own, a line for one, is clipped to the plot.
            let frame = bounds.flatMap { $0.isEmpty ? nil : $0 } ?? CGRect(origin: .zero, size: canvas.size)
            drawn.append((layer.applying(mark, frame: frame, mask: mask), mark.groups[...]))
            if let bounds {
                for a in mark.annotations { annotations.append((a, bounds)) }
            }
        }
        canvas.add(drawn)
        return annotations
    }

    // MARK: The whole chart

    var view: AnyView {
        var drawing = self
        return drawing.build()
    }

    private mutating func build() -> AnyView {
        stack()
        halfSlotX = halfSlot(true)
        halfSlotY = halfSlot(false)

        var layout = ChartLayout()
        layout.legend = legendEntries()
        var x = makeScale(dimension(true), configuration.x, flipped: false, halfSlot: halfSlotX)
        var y = makeScale(dimension(false), configuration.y, flipped: true, halfSlot: halfSlotY)

        let showX = x != nil && !configuration.x.hidden
        let showY = y != nil && !configuration.y.hidden

        let showLegend = !configuration.legendHidden && (configuration.legendContent != nil || !layout.legend.isEmpty)
        var legendPlaces: [CGPoint] = []
        var legendHeight: CGFloat = 0
        if showLegend {
            var cursor = CGPoint.zero
            for entry in layout.legend {
                let width = 12 + textWidth(entry.name) + 12
                if cursor.x > 0 && cursor.x + width > size.width { cursor = CGPoint(x: 0, y: cursor.y + labelHeight) }
                legendPlaces.append(cursor)
                cursor.x += width
            }
            legendHeight = cursor.y + labelHeight + 6
        }

        let top: CGFloat = configuration.y.title != nil ? 18 : (showY ? labelHeight / 2 : 0)
        let xTitle: CGFloat = configuration.x.title != nil ? 16 : 0
        let bottom = (showX ? labelHeight + 6 : 0) + xTitle + legendHeight
        let plotHeight = max(0, size.height - top - bottom)

        y?.length = plotHeight
        var left: CGFloat = 0, right: CGFloat = 0
        if showY, let scale = y {
            let width = labelWidth(scale, configuration.y)
            if width > 0 {
                if leading(configuration.y) { left = width + 6 } else { right = width + 6 }
            }
        }
        layout.plot = CGRect(x: left, y: top, width: max(0, size.width - left - right), height: plotHeight)
        x?.length = layout.plot.width
        if configuration.scrollableAxes.contains(.horizontal), let visible = configuration.visibleX {
            x?.show(visible, from: configuration.scrollX?.read() ?? scroll.position.wrappedValue)
        }
        layout.x = x
        layout.y = y

        let plot = layout.plot
        var plotCanvas = Canvasful(size: plot.size)
        var chart = Canvasful(size: size)
        var labels = Canvasful(size: size)

        let sectorsOnly = marks.allSatisfy { $0.kind == .sector }
        if !sectorsOnly {
            if showX, let scale = layout.x {
                var axisLabels = Canvasful(size: size)
                axis(scale, configuration.x, horizontalAxis: true, plot: plot, grid: &plotCanvas, labels: &axisLabels)
                let band = CGRect(x: 0, y: leading(configuration.x, "top") ? 0 : plot.maxY, width: size.width,
                                  height: leading(configuration.x, "top") ? plot.minY : labelHeight + 6)
                add(axisLabels, of: configuration.x, in: band, to: &labels)
            }
            if showY, let scale = layout.y {
                var axisLabels = Canvasful(size: size)
                axis(scale, configuration.y, horizontalAxis: false, plot: plot, grid: &plotCanvas, labels: &axisLabels)
                let band = CGRect(x: left > 0 ? 0 : plot.maxX, y: 0, width: left > 0 ? left : right, height: size.height)
                add(axisLabels, of: configuration.y, in: band, to: &labels)
            }
        }

        let proxy = ChartProxy(layout: layout)
        for (alignment, content) in configuration.backgrounds {
            chart.add(content(proxy).frame(width: size.width, height: size.height, alignment: alignment))
        }

        let annotations = draw(layout, into: &plotCanvas)
        var plotView = AnyView(Layers(elements: plotCanvas.elements, size: plot.size))
        if let scale = layout.x, scale.window != nil { plotView = AnyView(scrolling(plotView, scale)) }
        if let style = configuration.plotStyle { plotView = style(ChartPlotContent(view: plotView)) }
        chart.add(plotView.frame(width: plot.width, height: plot.height).position(x: plot.midX, y: plot.midY)
            .frame(width: size.width, height: size.height))

        for element in labels.elements { chart.add(element.view) }

        for (annotation, bounds) in annotations {
            if layout.x?.window != nil && (bounds.midX < 0 || bounds.midX > plot.width) { continue }
            let rect = bounds.offsetBy(dx: plot.minX, dy: plot.minY)
            let gap = annotation.spacing ?? 3
            var center = CGPoint(x: rect.midX, y: rect.midY)
            switch annotation.position {
            case .overlay: break
            case .bottom: center.y = rect.maxY + gap + labelHeight / 2
            case .leading: center.x = rect.minX - gap - 12
            case .trailing: center.x = rect.maxX + gap + 12
            case .topLeading: center = CGPoint(x: rect.minX, y: rect.minY - gap - labelHeight / 2)
            case .topTrailing: center = CGPoint(x: rect.maxX, y: rect.minY - gap - labelHeight / 2)
            case .bottomLeading: center = CGPoint(x: rect.minX, y: rect.maxY + gap + labelHeight / 2)
            case .bottomTrailing: center = CGPoint(x: rect.maxX, y: rect.maxY + gap + labelHeight / 2)
            default: center.y = rect.minY - gap - labelHeight / 2
            }
            chart.add(PlacedAnnotation(annotation: annotation, center: center, plot: plot, size: size).font(labelFont))
        }

        if let title = configuration.y.title {
            chart.add(title.font(labelFont).frame(width: size.width, height: 16, alignment: .leading)
                .position(x: size.width / 2, y: 8).frame(width: size.width, height: size.height))
        }
        if let title = configuration.x.title {
            chart.add(title.font(labelFont).fixedSize().position(x: plot.midX, y: size.height - legendHeight - 8)
                .frame(width: size.width, height: size.height))
        }

        if showLegend {
            let origin = CGPoint(x: plot.minX, y: size.height - legendHeight + 6)
            if let content = configuration.legendContent {
                chart.add(content.fixedSize().position(x: size.width / 2, y: origin.y + labelHeight / 2)
                    .frame(width: size.width, height: size.height))
            } else {
                for (entry, place) in zip(layout.legend, legendPlaces) {
                    let dot = CGRect(x: origin.x + place.x, y: origin.y + place.y + 3, width: 8, height: 8)
                    chart.fill(Path(ellipseIn: dot), entry.style)
                    let width = textWidth(entry.name)
                    chart.add(Text(entry.name).font(labelFont).foregroundColor(labelStyle).fixedSize()
                        .frame(width: width, alignment: .leading)
                        .position(x: dot.maxX + 4 + width / 2, y: dot.midY).frame(width: size.width, height: size.height))
                }
            }
        }

        for (alignment, content) in configuration.overlays {
            chart.add(content(proxy).frame(width: size.width, height: size.height, alignment: alignment))
        }
        return AnyView(Layers(elements: chart.elements, size: size))
    }

    /// Marks outside the window are cut off, and a drag moves the window.
    private func scrolling(_ plot: AnyView, _ scale: PositionScale) -> some View {
        let scroll = scroll
        let binding = configuration.scrollX
        return plot.clipped().contentShape(Rectangle()).gesture(DragGesture()
            .onChanged { drag in
                let origin = scroll.dragOrigin.wrappedValue ?? scale.window!.leading
                scroll.dragOrigin.wrappedValue = origin
                guard let start = scale.dragged(from: origin, by: drag.translation.width) else { return }
                scroll.position.wrappedValue = start
                binding?.write(start)
            }
            .onEnded { _ in scroll.dragOrigin.wrappedValue = nil })
    }

    /// The ticks and labels of an axis fill `band`; a style of the axis sees just that part of the chart.
    private func add(_ axisLabels: Canvasful, of axis: AxisConfiguration, in band: CGRect, to labels: inout Canvasful) {
        guard let style = axis.style else {
            for element in axisLabels.elements { labels.add(element.view) }
            return
        }
        let part = Layers(elements: axisLabels.elements, size: size).offset(x: -band.minX, y: -band.minY)
            .frame(width: band.width, height: band.height, alignment: .topLeading)
        labels.add(style(ChartAxisContent(view: AnyView(part))).position(x: band.midX, y: band.midY)
            .frame(width: size.width, height: size.height))
    }

    /// Gridlines go into the plot canvas, ticks and labels around it.
    private func axis(_ scale: PositionScale, _ axis: AxisConfiguration, horizontalAxis: Bool, plot: CGRect,
                      grid allGrid: inout Canvasful, labels allLabels: inout Canvasful) {
        for spec in specs(axis) {
            var grid = Canvasful(size: allGrid.size)
            var labels = Canvasful(size: allLabels.size)
            // The gridlines and the labels of a layered axis are styled as two views.
            defer {
                allGrid.add(grid, applying: spec.layers)
                allLabels.add(labels, applying: spec.layers)
            }
            let atStart = horizontalAxis ? spec.position.name == "top" : spec.position.name == "leading"
            var nextFree: CGFloat = -.infinity
            for (tick, items) in marked(scale, spec) {
                let p = tick.position
                for item in items {
                    let style = item.style
                    let centered = item.centered ?? false
                    // On a category axis the lines separate the categories unless they are asked to be centered.
                    let line = centered ? p : p - (scale.bandWidth ?? 0) / 2
                    switch item.kind {
                    case .gridLine:
                        var path = Path()
                        path.move(to: horizontalAxis ? CGPoint(x: line, y: 0) : CGPoint(x: 0, y: line))
                        path.addLine(to: horizontalAxis ? CGPoint(x: line, y: plot.height) : CGPoint(x: plot.width, y: line))
                        grid.stroke(path, style ?? gridStyle, item.stroke ?? StrokeStyle(lineWidth: 0.5))
                    case .tick(let length):
                        let size = length ?? 4
                        var path = Path()
                        if horizontalAxis {
                            let y = atStart ? plot.minY - size : plot.maxY
                            path.move(to: CGPoint(x: plot.minX + line, y: y))
                            path.addLine(to: CGPoint(x: plot.minX + line, y: y + size))
                        } else {
                            let x = atStart ? plot.minX - size : plot.maxX
                            path.move(to: CGPoint(x: x, y: plot.minY + line))
                            path.addLine(to: CGPoint(x: x + size, y: plot.minY + line))
                        }
                        labels.stroke(path, style ?? gridStyle, item.stroke ?? StrokeStyle(lineWidth: 1))
                    case .label(let view, let text):
                        let string = text ?? tick.label
                        let width = view != nil ? 32 : textWidth(string)
                        var center: CGPoint
                        if horizontalAxis {
                            var x = plot.minX + p
                            if view == nil { x = min(max(x, width / 2), labels.size.width - width / 2) }
                            // Labels that would run into each other are left out.
                            if x - width / 2 < nextFree { continue }
                            nextFree = x + width / 2 + 2
                            center = CGPoint(x: x, y: atStart ? plot.minY - 4 - labelHeight / 2 : plot.maxY + 4 + labelHeight / 2)
                        } else {
                            center = CGPoint(x: atStart ? plot.minX - 4 - width / 2 : plot.maxX + 4 + width / 2, y: plot.minY + p)
                        }
                        center.x += item.offset.width
                        center.y += item.offset.height
                        let font = item.font ?? labelFont
                        let foreground = style ?? AnyShapeStyle(labelStyle)
                        if let view {
                            labels.add(view.font(font).foregroundStyle(foreground).fixedSize().position(x: center.x, y: center.y)
                                .frame(width: labels.size.width, height: labels.size.height))
                        } else {
                            labels.add(Text(string).font(font).foregroundStyle(foreground).fixedSize()
                                .frame(width: width, alignment: horizontalAxis ? .center : (atStart ? .trailing : .leading))
                                .position(x: center.x, y: center.y)
                                .frame(width: labels.size.width, height: labels.size.height))
                        }
                    }
                }
            }
        }
    }
}
