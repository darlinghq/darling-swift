# TabularData (clean-room overlay)

The Swift overlay of the TabularData framework: `DataFrame`, `Column`, `AnyColumn`, `ColumnID`, `DataFrame.Slice`,
`DataFrame.Rows`, the column slices, arithmetic and aggregate operators, CSV and JSON reading and writing, sorting,
grouping, joins and summaries.

Sources: the SDK's public `TabularData.swiftinterface` and `TabularData.tbd` (declarations and availability; where
the interface marks a member `@inlinable`, ours is marked the same only when our own body is valid inlined), Apple's public TabularData documentation and RFC 4180 for CSV. No Apple
binary, disassembly, private header or strings table was read. Export-name parity is measured against the library
cache (exported names only, demangled and compared), not against the `.tbd`, which lists only the public install name
and symbols and misses the generic and inlinable-support names.

## Layout

- `Core.swift`: protocols, option enums, `ColumnID`, `ShapedData` and the range map that backs the slices.
- `Column.swift`, `ColumnSlice.swift`, `AnyColumn.swift`: the column types. A `Column` keeps one optional per element
  (the SDK packs a nil bitmap beside the values; the layout is not part of the interface). `AnyColumn` and
  `AnyColumnSlice` erase the element type behind an internal storage protocol.
- `Aggregates.swift`, `ColumnArithmetic.swift`, `ColumnAssignment.swift`: `min`/`max`/`sum`/`mean`/`standardDeviation`,
  `FilledColumn`, and the column operators (nil in either operand gives nil). `ColumnArithmetic.swift` and
  `ColumnAssignment.swift` repeat one pattern per operator and protocol constraint.
- `DataFrame.swift`, `Rows.swift`, `RowOperations.swift`: the frame, its rows and slices.

## Open behaviours

Each value below is a placeholder isolated in `ProbeDefaults.swift` and waits for a Mac probe (ids in
`cl-xcode-mac-requests.md`): CSV header-less column names, error row numbers and zoneless dates (X140); date zone and
JSON nil and non-finite text (X141, X142); quantile method and the deviation of one value (X143); generated aggregate and
count column names (X144); the empty quantile and empty summary (X153); summary column names (X154); `FormattingOptions`
defaults, the missing-value text and the cut-off marker (X155); CSV type inference order and `nan`/`inf` literals
(X156); the stored value of a cell read as `.data` (X157); where missing values sort (X158); join key merge and renaming of
colliding columns, including whether the two sides get `left.` and `right.` prefixes (X159).

## Tests

`tests/tabulardata_core.swift` covers the column, `AnyColumn` and frame behaviour. Build the overlay module, compile the
test against it and run it; the test exits non-zero on a failed check.
