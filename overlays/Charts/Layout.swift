// Copyright (C) 2026 Lubos Dolezel
//
// Scales and the geometry of a chart: what goes where for a given size.

import Foundation
import SwiftUI

/// Maps data values to points along one side of the plot area. Positions are plot coordinates: x grows to the right, y down.
struct PositionScale {
    enum Kind {
        case band([Datum])
        case continuous(lower: Double, upper: Double, transform: ScaleType.Kind)
    }

    var kind: Kind
    var length: CGFloat
    /// y scales of numbers grow upwards.
    var flipped: Bool
    var isDate = false
    var startPadding: CGFloat = 0
    var endPadding: CGFloat = 0
    /// Set on a scrolled scale; categories before `firstShown` lie left of the plot.
    var window: ScrollWindow?
    var domain: ClosedRange<Double>?
    var firstShown: CGFloat = 0
    var shownCount: Int?

    private var usable: CGFloat { max(0, length - startPadding - endPadding) }

    var bandWidth: CGFloat? {
        if case .band(let values) = kind { return usable / CGFloat(max(1, shownCount ?? values.count)) }
        return nil
    }

    private func transformed(_ v: Double, _ transform: ScaleType.Kind) -> Double {
        switch transform {
        case .log: return v > 0 ? Foundation.log10(v) : 0
        case .power(let e): return v < 0 ? -pow(-v, e) : pow(v, e)
        case .symmetricLog(let slope):
            return (v < 0 ? -1.0 : 1.0) * Foundation.log1p(abs(v) * slope)
        default: return v
        }
    }

    private func inverted(_ v: Double, _ transform: ScaleType.Kind) -> Double {
        switch transform {
        case .log: return pow(10, v)
        case .power(let e): return v < 0 ? -pow(-v, 1 / e) : pow(v, 1 / e)
        case .symmetricLog(let slope):
            return (v < 0 ? -1.0 : 1.0) * Foundation.expm1(abs(v)) / slope
        default: return v
        }
    }

    /// The position of a number or date on a continuous scale.
    func position(scalar: Double) -> CGFloat {
        guard case .continuous(let lower, let upper, let transform) = kind else { return 0 }
        let a = transformed(lower, transform), b = transformed(upper, transform)
        let f = b == a ? 0.5 : (transformed(scalar, transform) - a) / (b - a)
        let p = startPadding + CGFloat(f) * usable
        return flipped ? length - p : p
    }

    /// The middle of a value's place.
    func position(_ value: Datum) -> CGFloat? {
        switch kind {
        case .band(let values):
            guard let i = values.firstIndex(of: value), let width = bandWidth else { return nil }
            return startPadding + (CGFloat(i) - firstShown + 0.5) * width
        case .continuous:
            guard let v = value.scalar else { return nil }
            return position(scalar: v)
        }
    }

    func range(_ value: Datum) -> ClosedRange<CGFloat>? {
        guard let p = position(value) else { return nil }
        let half = (bandWidth ?? 0) / 2
        return (p - half)...(p + half)
    }

    func value(at position: CGFloat) -> Datum? {
        switch kind {
        case .band(let values):
            guard let width = bandWidth, width > 0 else { return nil }
            let i = Int(((position - startPadding) / width + firstShown).rounded(.down))
            return values.indices.contains(i) ? values[i] : nil
        case .continuous(let lower, let upper, let transform):
            guard usable > 0 else { return nil }
            let p = flipped ? length - position : position
            let f = Double((p - startPadding) / usable)
            let a = transformed(lower, transform), b = transformed(upper, transform)
            let v = inverted(a + f * (b - a), transform)
            return isDate ? .date(Date(timeIntervalSinceReferenceDate: v)) : .number(v)
        }
    }
}

struct Tick {
    var value: Datum
    var label: String
    var position: CGFloat
}

private func niceStep(_ raw: Double) -> Double {
    guard raw > 0, raw.isFinite else { return 1 }
    let magnitude = pow(10, floor(Foundation.log10(raw)))
    let normalized = raw / magnitude
    let nice: Double = normalized < 1.5 ? 1 : normalized < 3 ? 2 : normalized < 7 ? 5 : 10
    return nice * magnitude
}

/// Calendar steps for date axes, smallest first, with their length in seconds.
private let dateSteps: [(Calendar.Component, Int, Double)] = [
    (.second, 1, 1), (.second, 15, 15), (.minute, 1, 60), (.minute, 5, 300), (.minute, 15, 900), (.minute, 30, 1800),
    (.hour, 1, 3600), (.hour, 3, 10800), (.hour, 6, 21600), (.hour, 12, 43200), (.day, 1, 86400), (.day, 2, 172800),
    (.weekOfYear, 1, 604800), (.weekOfYear, 2, 1209600), (.month, 1, 2629800), (.month, 3, 7889400), (.month, 6, 15778800),
    (.year, 1, 31557600), (.year, 2, 63115200), (.year, 5, 157788000), (.year, 10, 315576000),
]

private func calendarDates(from lower: Double, to upper: Double, component: Calendar.Component, count: Int, calendar: Calendar) -> [Date] {
    let start = Date(timeIntervalSinceReferenceDate: lower)
    guard var date = calendar.dateInterval(of: component, for: start)?.start else { return [] }
    var result: [Date] = []
    while date.timeIntervalSinceReferenceDate <= upper && result.count < 500 {
        if date.timeIntervalSinceReferenceDate >= lower { result.append(date) }
        guard let next = calendar.date(byAdding: component, value: count, to: date), next > date else { break }
        date = next
    }
    return result
}

/// The values marked on an axis, and their labels.
func ticks(for scale: PositionScale, values: AxisMarkValues) -> [Tick] {
    func tick(_ value: Datum, _ label: String) -> Tick? {
        guard let position = scale.position(value) else { return nil }
        if scale.window != nil && (position < -0.5 || position > scale.length + 0.5) { return nil }
        return Tick(value: value, label: label, position: position)
    }
    if case .values(let list) = values.kind {
        return list.compactMap { tick($0, $0.name) }
    }
    switch scale.kind {
    case .band(let list):
        return list.compactMap { tick($0, $0.name) }
    case .continuous(let lower, let upper, let transform):
        var desired = max(2, Int(scale.length / 60))
        desired = min(desired, 6)
        if case .automatic(let count?) = values.kind { desired = max(1, count) }
        if scale.isDate {
            var component = Calendar.Component.day
            var count = 1
            var seconds = 86400.0
            var calendar = Calendar.autoupdatingCurrent
            if case .calendar(let c, let n, let cal) = values.kind {
                component = c; count = n; calendar = cal
                seconds = (dateSteps.first { $0.0 == c }?.2 ?? 86400) * Double(n)
            } else {
                let step = dateSteps.first { (upper - lower) / $0.2 <= Double(desired) } ?? dateSteps[dateSteps.count - 1]
                component = step.0; count = step.1; seconds = step.2
            }
            return calendarDates(from: lower, to: upper, component: component, count: count, calendar: calendar).compactMap {
                tick(.date($0), formatDate($0, step: seconds))
            }
        }
        if case .log = transform, lower > 0 {
            return stride(from: ceil(Foundation.log10(lower)), through: floor(Foundation.log10(upper)), by: 1).compactMap {
                let v = pow(10, $0)
                return tick(.number(v), formatNumber(v))
            }
        }
        var step = niceStep((upper - lower) / Double(desired))
        if case .step(let s) = values.kind, s > 0 { step = s }
        guard (upper - lower) / step < 500 else { return [] }
        var result: [Tick] = []
        var i = (lower / step).rounded(.up)
        while i * step <= upper + step * 1e-9 {
            let v = i * step == 0 ? 0 : i * step
            if let t = tick(.number(v), formatNumber(v)) { result.append(t) }
            i += 1
        }
        return result
    }
}

/// The values of one dimension of the marks, and what the scale has to hold.
struct DimensionData {
    var values: [Datum] = []
    /// Bars and areas grow from zero.
    var fromZero = false

    var isCategorical: Bool { values.contains { if case .category = $0 { return true }; return false } }
    var isDate: Bool { values.contains { if case .date = $0 { return true }; return false } }
}

func makeScale(_ data: DimensionData, _ configuration: AxisConfiguration, flipped: Bool, halfSlot: Double) -> PositionScale? {
    var reversed = false
    var includesZero = true
    var explicit: [Datum]?
    var modify: (([Datum]) -> [Datum])?
    switch configuration.domain {
    case .values(let v): explicit = v
    case .automatic(let zero, let r, let m):
        includesZero = zero ?? true
        reversed = r
        modify = m
    case nil: break
    }
    var values = explicit ?? data.values
    var kind = configuration.type?.kind
    let categorical = values.contains { if case .category = $0 { return true }; return false }
    let isDate = values.contains { if case .date = $0 { return true }; return false }
    if values.isEmpty { return nil }
    if categorical || kind.map({ if case .category = $0 { return true }; return false }) == true {
        var seen = Set<Datum>()
        var unique = values.filter { seen.insert($0).inserted }
        if let modify { unique = modify(unique) }
        if reversed { unique.reverse() }
        return PositionScale(kind: .band(unique), length: 0, flipped: false, startPadding: configuration.startPadding, endPadding: configuration.endPadding)
    }
    if let modify { values = modify(values) }
    let scalars = values.compactMap { $0.scalar }.filter { $0.isFinite }
    guard var lower = scalars.min(), var upper = scalars.max() else { return nil }
    if case .log = kind {
        lower = max(lower, .leastNormalMagnitude)
        upper = max(upper, lower * 10)
    }
    if explicit == nil {
        lower -= halfSlot
        upper += halfSlot
        if isDate {
            if halfSlot == 0 {
                let pad = upper > lower ? (upper - lower) * 0.03 : 43200
                lower -= pad
                upper += pad
            }
        } else if case .log = kind {
        } else {
            if (includesZero || data.fromZero) && lower > 0 { lower = 0 }
            if (includesZero || data.fromZero) && upper < 0 { upper = 0 }
            if upper == lower { upper = lower + 1 }
            let step = niceStep((upper - lower) / 5)
            lower = floor(lower / step + 1e-9) * step
            upper = ceil(upper / step - 1e-9) * step
        }
    }
    if upper == lower { upper = lower + 1 }
    if reversed { swap(&lower, &upper) }
    if kind == nil { kind = isDate ? .date : .linear }
    return PositionScale(kind: .continuous(lower: lower, upper: upper, transform: kind!), length: 0, flipped: flipped, isDate: isDate,
                         startPadding: configuration.startPadding, endPadding: configuration.endPadding)
}

/// The default series colours, in the order series are first seen.
let seriesColors: [Color] = [.blue, .green, .orange, .purple, .red, .cyan, .yellow]

struct LegendEntry: Identifiable {
    let id: Int
    let name: String
    let style: AnyShapeStyle
}

struct ChartLayout {
    var plot = CGRect.zero
    var x: PositionScale?
    var y: PositionScale?
    var legend: [LegendEntry] = []

    func style(for key: String) -> AnyShapeStyle? { legend.first { $0.name == key }?.style }
}
