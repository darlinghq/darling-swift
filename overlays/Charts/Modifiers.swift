// Copyright (C) 2026 Lubos Dolezel
//
// The chart modifiers of View. They are written into the environment, where the chart reads them.

import Foundation
import SwiftUI

struct AxisConfiguration {
    var hidden = false
    /// nil: the default marks.
    var specs: [AxisSpec]?
    var title: AnyView?
    var domain: DomainSpec?
    var type: ScaleType?
    var startPadding: CGFloat = 0
    var endPadding: CGFloat = 0
    var style: (@MainActor (ChartAxisContent) -> AnyView)?
}

struct StyleScale {
    var domain: [Datum]?
    var range: [AnyShapeStyle]?
    var mapping: ((Datum) -> AnyShapeStyle?)?
}

struct ChartConfiguration {
    var x = AxisConfiguration()
    var y = AxisConfiguration()
    var styles = StyleScale()
    var scrollableAxes: Axis.Set = []
    var visibleX: Double?
    var scrollX: ScrollBinding?
    var legendHidden = false
    var legendContent: AnyView?
    var plotStyle: (@MainActor (ChartPlotContent) -> AnyView)?
    var overlays: [(Alignment, @MainActor (ChartProxy) -> AnyView)] = []
    var backgrounds: [(Alignment, @MainActor (ChartProxy) -> AnyView)] = []
}

/// A type by which an app chooses between chart implementations; there is one here.
public protocol AGChartsDecider {
    static var isEnabled: Bool { get }
}

private struct ChartConfigurationKey: EnvironmentKey {
    static var defaultValue: ChartConfiguration { ChartConfiguration() }
}

extension EnvironmentValues {
    var chartConfiguration: ChartConfiguration {
        get { self[ChartConfigurationKey.self] }
        set { self[ChartConfigurationKey.self] = newValue }
    }
}

extension View {
    func chart(_ change: @escaping (inout ChartConfiguration) -> Void) -> some View {
        transformEnvironment(\.chartConfiguration, transform: change)
    }

    public func attributeGraphBasedChart<Decider>(_ decider: Decider.Type) -> some View where Decider: AGChartsDecider {
        self
    }

    public func chartXAxis(_ visibility: Visibility) -> some View {
        chart { $0.x.hidden = visibility == .hidden }
    }

    public func chartYAxis(_ visibility: Visibility) -> some View {
        chart { $0.y.hidden = visibility == .hidden }
    }

    public func chartXAxis<Content>(@AxisContentBuilder content: () -> Content) -> some View where Content: AxisContent {
        let specs = content().axisSpecs
        return chart { $0.x.specs = specs; $0.x.hidden = false }
    }

    public func chartYAxis<Content>(@AxisContentBuilder content: () -> Content) -> some View where Content: AxisContent {
        let specs = content().axisSpecs
        return chart { $0.y.specs = specs; $0.y.hidden = false }
    }

    public func chartXAxisLabel<C>(position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil, @ViewBuilder content: () -> C) -> some View where C: View {
        let view = AnyView(content())
        return chart { $0.x.title = view }
    }

    public func chartXAxisLabel(_ labelKey: LocalizedStringKey, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View {
        let view = AnyView(Text(labelKey))
        return chart { $0.x.title = view }
    }

    @_disfavoredOverload public func chartXAxisLabel<S>(_ label: S, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View where S: StringProtocol {
        let view = AnyView(Text(label))
        return chart { $0.x.title = view }
    }

    public func chartYAxisLabel<C>(position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil, @ViewBuilder content: () -> C) -> some View where C: View {
        let view = AnyView(content())
        return chart { $0.y.title = view }
    }

    public func chartYAxisLabel(_ labelKey: LocalizedStringKey, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View {
        let view = AnyView(Text(labelKey))
        return chart { $0.y.title = view }
    }

    @_disfavoredOverload public func chartYAxisLabel<S>(_ label: S, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View where S: StringProtocol {
        let view = AnyView(Text(label))
        return chart { $0.y.title = view }
    }

    public func chartLegend(_ visibility: Visibility) -> some View {
        chart { $0.legendHidden = visibility == .hidden }
    }

    public func chartLegend(position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View {
        chart { $0.legendHidden = false }
    }

    public func chartLegend<Content>(position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) -> some View where Content: View {
        let view = AnyView(content())
        return chart { $0.legendHidden = false; $0.legendContent = view }
    }

    public func chartPlotStyle<Content>(@ViewBuilder content: @escaping (ChartPlotContent) -> Content) -> some View where Content: View {
        chart { $0.plotStyle = { AnyView(content($0)) } }
    }

    public func chartOverlay<V>(alignment: Alignment = .center, @ViewBuilder content: @escaping (ChartProxy) -> V) -> some View where V: View {
        chart { $0.overlays.append((alignment, { AnyView(content($0)) })) }
    }

    public func chartBackground<V>(alignment: Alignment = .center, @ViewBuilder content: @escaping (ChartProxy) -> V) -> some View where V: View {
        chart { $0.backgrounds.append((alignment, { AnyView(content($0)) })) }
    }

    // MARK: Position scales

    public func chartXScale<Domain, Range>(domain: Domain, range: Range, type: ScaleType? = nil) -> some View where Domain: ScaleDomain, Range: PositionScaleRange {
        let d = domain._makeScaleDomain().spec
        let r = range._makeScaleRange()
        return chart { $0.x.domain = d; $0.x.type = type; $0.x.startPadding = r.startPadding; $0.x.endPadding = r.endPadding }
    }

    public func chartXScale<Domain>(domain: Domain, type: ScaleType? = nil) -> some View where Domain: ScaleDomain {
        let d = domain._makeScaleDomain().spec
        return chart { $0.x.domain = d; $0.x.type = type }
    }

    public func chartXScale<Range>(range: Range, type: ScaleType? = nil) -> some View where Range: PositionScaleRange {
        let r = range._makeScaleRange()
        return chart { $0.x.type = type; $0.x.startPadding = r.startPadding; $0.x.endPadding = r.endPadding }
    }

    public func chartXScale(type: ScaleType? = nil) -> some View {
        chart { $0.x.type = type }
    }

    public func chartYScale<Domain, Range>(domain: Domain, range: Range, type: ScaleType? = nil) -> some View where Domain: ScaleDomain, Range: PositionScaleRange {
        let d = domain._makeScaleDomain().spec
        let r = range._makeScaleRange()
        return chart { $0.y.domain = d; $0.y.type = type; $0.y.startPadding = r.startPadding; $0.y.endPadding = r.endPadding }
    }

    public func chartYScale<Domain>(domain: Domain, type: ScaleType? = nil) -> some View where Domain: ScaleDomain {
        let d = domain._makeScaleDomain().spec
        return chart { $0.y.domain = d; $0.y.type = type }
    }

    public func chartYScale<Range>(range: Range, type: ScaleType? = nil) -> some View where Range: PositionScaleRange {
        let r = range._makeScaleRange()
        return chart { $0.y.type = type; $0.y.startPadding = r.startPadding; $0.y.endPadding = r.endPadding }
    }

    public func chartYScale(type: ScaleType? = nil) -> some View {
        chart { $0.y.type = type }
    }

    // MARK: Foreground style scale

    public func chartForegroundStyleScale<Domain, Range>(domain: Domain, range: Range, type: ScaleType? = nil) -> some View where Domain: ScaleDomain, Range: ScaleRange, Range.VisualValue: ShapeStyle {
        let d = explicitValues(domain._makeScaleDomain().spec)
        let r = range._makeScaleRange().values.map { AnyShapeStyle($0) }
        return chart { $0.styles = StyleScale(domain: d, range: r) }
    }

    public func chartForegroundStyleScale<Domain>(domain: Domain, type: ScaleType? = nil) -> some View where Domain: ScaleDomain {
        let d = explicitValues(domain._makeScaleDomain().spec)
        return chart { $0.styles.domain = d }
    }

    public func chartForegroundStyleScale<Range>(range: Range, type: ScaleType? = nil) -> some View where Range: ScaleRange, Range.VisualValue: ShapeStyle {
        let r = range._makeScaleRange().values.map { AnyShapeStyle($0) }
        return chart { $0.styles.range = r }
    }

    public func chartForegroundStyleScale(type: ScaleType? = nil) -> some View {
        chart { _ in }
    }

    public func chartForegroundStyleScale<DataValue, S>(_ mapping: KeyValuePairs<DataValue, S>) -> some View where DataValue: Plottable, S: ShapeStyle {
        let d = mapping.map { datum($0.key) }
        let r = mapping.map { AnyShapeStyle($0.value) }
        return chart { $0.styles = StyleScale(domain: d, range: r) }
    }

    public func chartForegroundStyleScale<Domain, S>(domain: Domain, mapping: @escaping (Domain.Element) -> S) -> some View where Domain: Collection, S: ShapeStyle, Domain.Element: Plottable {
        let d = domain.map { datum($0) }
        return chart {
            $0.styles = StyleScale(domain: d, mapping: { value in
                plottable(value, as: Domain.Element.self).map { AnyShapeStyle(mapping($0)) }
            })
        }
    }

    public func chartForegroundStyleScale<DataValue, S>(mapping: @escaping (DataValue) -> S) -> some View where DataValue: Plottable, S: ShapeStyle {
        chart {
            $0.styles.mapping = { value in plottable(value, as: DataValue.self).map { AnyShapeStyle(mapping($0)) } }
        }
    }
}

private func explicitValues(_ spec: DomainSpec) -> [Datum]? {
    if case .values(let v) = spec { return v }
    return nil
}
