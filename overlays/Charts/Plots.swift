// Copyright (C) 2026 Lubos Dolezel
//
// Plot, and the plot of a whole collection of rules.

import Foundation
import SwiftUI

public struct Plot<Content> where Content: ChartContent {
    let content: Content

    nonisolated public init(@ChartContentBuilder content: () -> Content) {
        self.content = content()
    }
}

extension Plot: ChartContent {
    public var body: Never { fatalError("this chart content has no body") }
    public typealias Body = Never
    public static func _collectChartContent(content: Plot<Content>, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs {
        Content._collectChartContent(content: content.content, inputs: inputs)
    }
}
extension Plot: @unchecked Sendable {}

/// The property of each element of a collection that a mark is drawn from.
public struct PlottableProjection<DataElement, DataValue> where DataValue: Plottable {
    let path: KeyPath<DataElement, DataValue>

    public static func value(_ labelKey: LocalizedStringKey, _ value: KeyPath<DataElement, DataValue>) -> PlottableProjection<DataElement, DataValue> {
        PlottableProjection(path: value)
    }

    func datum(of element: DataElement) -> Datum { Charts.datum(element[keyPath: path]) }
}

public struct VectorizedRulePlotContent<Data> where Data: RandomAccessCollection {
    let data: Data
    let mark: (Data.Element) -> Mark
}

extension VectorizedRulePlotContent: ChartContent {
    public var body: Never { fatalError("this chart content has no body") }
    public typealias Body = Never
    public static func _collectChartContent(content: VectorizedRulePlotContent<Data>, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs {
        _ChartContentCollectOutputs(content.data.map(content.mark))
    }
}
extension VectorizedRulePlotContent: @unchecked Sendable {}

public struct RulePlot<Content> {
    let content: Content
}

extension RulePlot: ChartContent where Content: ChartContent {
    public var body: Never { fatalError("this chart content has no body") }
    public typealias Body = Never
    public static func _collectChartContent(content: RulePlot<Content>, inputs: _ChartContentCollectInputs) -> _ChartContentCollectOutputs {
        Content._collectChartContent(content: content.content, inputs: inputs)
    }
}

extension RulePlot {
    nonisolated public init<Data, Y, X>(_ data: Data, x: PlottableProjection<Data.Element, X>, yStart: PlottableProjection<Data.Element, Y>,
                                        yEnd: PlottableProjection<Data.Element, Y>)
        where Content == VectorizedRulePlotContent<Data>, Data: RandomAccessCollection, Y: Plottable, X: Plottable {
        content = VectorizedRulePlotContent(data: data) { element in
            var mark = Mark(.rule)
            mark.x = x.datum(of: element)
            mark.y = yStart.datum(of: element)
            mark.yEnd = yEnd.datum(of: element)
            return mark
        }
    }
}
