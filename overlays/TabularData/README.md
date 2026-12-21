# TabularData (clean-room overlay)

The Swift overlay of the TabularData framework: `DataFrame`, `Column`, `AnyColumn`, `ColumnID`, `DataFrame.Slice`,
`DataFrame.Rows`, the column slices, arithmetic and aggregate operators, CSV and JSON reading and writing, sorting,
grouping, joins and summaries.

Sources: the SDK's public `TabularData.swiftinterface` and `TabularData.tbd` (declarations, availability and the
`@inlinable` bodies the interface publishes), Apple's public TabularData documentation and RFC 4180 for CSV. No Apple
binary, disassembly, private header or strings table was read. The exported names are compared with the SDK `.tbd`
(names only).

## Layout

- `Core.swift`: protocols, option enums, `ColumnID`, `ShapedData` and the range map that backs the slices.
- `Column.swift`, `ColumnSlice.swift`, `AnyColumn.swift`: the column types. A `Column` keeps one optional per element
  (the SDK packs a nil bitmap beside the values; the layout is not part of the interface). `AnyColumn` and
  `AnyColumnSlice` erase the element type behind an internal storage protocol.
- `Aggregates.swift`, `ColumnArithmetic.swift`, `ColumnAssignment.swift`: `min`/`max`/`sum`/`mean`/`standardDeviation`,
  `FilledColumn`, and the column operators (nil in either operand gives nil). `ColumnArithmetic.swift` and
  `ColumnAssignment.swift` repeat one pattern per operator and protocol constraint.
- `DataFrame.swift`, `Rows.swift`, `RowOperations.swift`: the frame, its rows and slices.

## Tests

`tests/tabulardata_core.swift` covers the column, `AnyColumn` and frame behaviour. Build the overlay module, compile the
test against it and run it; the test exits non-zero on a failed check.
