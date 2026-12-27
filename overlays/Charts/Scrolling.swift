// Copyright (C) 2026 Lubos Dolezel
//
// Scrolling: a scrollable chart shows a window of the x domain. Only a click-drag scrolls it, not a wheel or trackpad.

import Foundation
import SwiftUI

/// The `chartScrollPosition` binding: the value at the leading edge of the window.
/// GUESS: a binding that does not take the new value, such as `.constant`, holds the window where it says.
struct ScrollBinding {
    let read: @MainActor () -> Datum
    let write: @MainActor (Datum) -> Void
}

/// What the chart view keeps of a scroll, and hands to the drawing.
struct ScrollState {
    /// Where the window was left, when no binding says where it is.
    var position: Binding<Datum?>
    /// The leading edge when the current drag began.
    var dragOrigin: Binding<Double?>
}

/// The part of the domain that is shown: numbers and seconds, or a count of categories.
struct ScrollWindow {
    var leading: Double
    var span: Double
}

extension PositionScale {
    private func datum(at leading: Double) -> Datum? {
        switch kind {
        case .band(let values):
            return values.indices.contains(Int(leading.rounded())) ? values[Int(leading.rounded())] : nil
        case .continuous:
            return isDate ? .date(Date(timeIntervalSinceReferenceDate: leading)) : .number(leading)
        }
    }

    /// Narrows the scale to `length` of the domain from `start`, without leaving the domain.
    /// QUIRK: the visible domain applies only to a scrollable chart, and a position past the end shows the last window
    /// (black-box observation on macOS 26.7.3 (tier 2), swiftui_gui_charts_marks).
    /// GUESS: a scrollable chart with no visible domain shows all of it; macOS shows a part, of a length it chooses.
    mutating func show(_ length: Double, from start: Datum?) {
        guard length > 0 else { return }
        switch kind {
        case .band(let values):
            // Not Int(length) first: that traps for infinite and huge lengths.
            let count = length < Double(values.count) ? max(1, Int(length)) : values.count
            let index = start.flatMap { values.firstIndex(of: $0) } ?? 0
            let first = min(index, values.count - count)
            firstShown = CGFloat(first)
            shownCount = count
            window = ScrollWindow(leading: Double(first), span: Double(count))
        case .continuous(let lower, let upper, let transform):
            guard upper > lower else { return }
            let span = min(length, upper - lower)
            let leading = max(lower, min(start?.scalar ?? lower, upper - span))
            kind = .continuous(lower: leading, upper: leading + span, transform: transform)
            window = ScrollWindow(leading: leading, span: span)
            domain = lower...upper
        }
    }

    /// The value the window starts at after a drag of `translation` points from where it started at `origin`.
    func dragged(from origin: Double, by translation: CGFloat) -> Datum? {
        guard let window, length > 0 else { return nil }
        var leading = origin - Double(translation / length) * window.span
        switch kind {
        case .band(let values): leading = max(0, min(leading, Double(values.count) - window.span))
        case .continuous: if let domain { leading = max(domain.lowerBound, min(leading, domain.upperBound - window.span)) }
        }
        return datum(at: leading)
    }
}

extension View {
    public func chartScrollableAxes(_ axes: Axis.Set) -> some View {
        chart { $0.scrollableAxes = axes }
    }

    public func chartXVisibleDomain<P>(length: P) -> some View where P: Plottable, P: Numeric {
        let length = datum(length).scalar
        return chart { $0.visibleX = length }
    }

    public func chartScrollPosition<P>(x: Binding<P>) -> some View where P: Plottable {
        chart {
            $0.scrollX = ScrollBinding(read: { datum(x.wrappedValue) },
                                       write: { if let value = plottable($0, as: P.self) { x.wrappedValue = value } })
        }
    }
}
