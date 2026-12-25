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

## Measured and unmeasured behaviour

Behaviour the documentation leaves open was measured on macOS 26 with public API programs (probes X140 to X144 and
X153 to X159, and the tests run against Apple's framework); the values are in `Defaults.swift` and the tests. A slice
keeps the row numbers of its table. Still unmeasured, where the previous or the simplest choice is made:

- Slices: writing into a gap through a column slice traps, as do reads past the end of a slice and row reads before its
  start; `isNil(at:)` in a gap answers for the table's row (measured where that row holds a value); overlapping or
  unordered ranges given to `DiscontiguousColumnSlice` are merged and ordered.
- CSV: which `nan`/`inf` spellings other than `nan`, `NaN`, `inf`, `-inf` and `Infinity` are numbers (every one Swift's
  `Double` accepts is); date texts without a zone, with a fraction or an offset; a `newline` set after the initializer
  (used); cells that are not UTF-8 in a column given another type than data (an error); other error texts and their row
  numbers; a taken name in `insert`, `renameColumn` or among unnamed columns.
- JSON: dates in forms other than the measured ones (ours without types: a time and a zone, else text; with the date
  type, also a fraction, no zone or a space); invalid code units in UTF-16 or UTF-32; written dates and CSV dates before 1582-10-15
  (proleptic Gregorian, unlike JSON reading); NaN and infinity; whether `/` is escaped; the order of names for mixed case or digits; booleans
  mixed with numbers (an error) or nested in arrays and objects (written as `true`/`false`); 0 read as boolean (an
  error); a `Float` that is whole; a fraction of a second in a written date. Syntax errors are whatever Foundation's
  `JSONSerialization` throws; a byte order mark, UTF-16, UTF-32 and a trailing comma are read, as on macOS.
- Tables: the text of a column's overflow footer past "5 mo"; empty frames and lines wider than `maximumLineWidth`;
  right alignment of numbers other than `Int` and `Double`; the largest number of fraction digits.
- Summaries: the deviation of one value; grouped summaries; the names of the minimum and maximum aggregates.
- Joins: the position of a key column that is not first; keys that are not hashable (they match nothing).
- The range setter of a `DataFrame` or `DataFrame.Slice`, `table[0 ..< 2] = ...`.

## Known differences

- macOS writes the keys of a JSON object in no stable order (two rows of one frame differ, X142), so
  `jsonRepresentation` writes column order; use `sortKeys` for the same bytes.
- `randomSplit` uses its own generator, so a seed picks other rows than on macOS.
- A range subscript of a `DataFrame.Slice` with rows 1, 3 and 4 traps on macOS for `1..<4`, `1..<3` and `0..<2`;
  ours accepts the first two, which lie between its start and end index, and traps for the third.
- The wording of trap messages differs.
- macOS finds two frames with array or object columns equal whatever the cells hold; ours compares the cells.
- The range setter of `DataFrame.Rows` changes nothing on macOS; ours writes the rows.
- macOS reads as a JSON date also: text after the zone (ignored), a zone of `+25:00`, `20210304T050607` without a
  zone, a space before `Z`, and years below 0 or above 9999. Ours keeps these as text.
- As on macOS, CSV writing does not quote a field whose delimiter or quote is followed by a combining accent.

## Tests

`tests/tabulardata_core.swift` covers the column, `AnyColumn`, slice and frame behaviour, `tabulardata_csv.swift` and
`tabulardata_json.swift` reading and writing, and `tabulardata_ops.swift` sorting, summaries, grouping, joins and splits.
Build the overlay module, compile a test against it and run it (the CSV test takes a scratch directory); it exits
non-zero on a failed check.
