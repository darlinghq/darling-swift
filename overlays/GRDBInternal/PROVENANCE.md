# Provenance of GRDBInternal.framework

| | |
|---|---|
| Upstream | <https://github.com/groue/GRDB.swift> |
| Submodule | `src/external/GRDB.swift` of the main repository, the upstream repository itself |
| Tag | `v5.26.1` (commit `dd7e7f39e8e4d7a22d258d9809a882f914690b01`), see "Choosing the tag" |
| Licence | MIT (`LICENSE` of the checkout) |
| Use | `GRDB` is compiled into the Swift module `GRDBInternal` and linked as `/System/Library/PrivateFrameworks/GRDBInternal.framework`. No upstream file is copied into this repository |

Sources read for this overlay: the GRDB.swift repository, the public SDK of the build, and the names (names only, no
code) of the symbols that Xcode's App Intents tools bind. No Apple binary was disassembled and no private source was read.

## Changes to the upstream sources

None: every file is compiled as it is in the checkout.

Compiler settings: `SWIFT_PACKAGE`, which selects the package's own SQLite module (`Sources/CSQLite`), and the implicit
import of `Darwin`, as one file calls `strcmp` without an import.

## Choosing the tag

Xcode 26's App Intents tools bind names, such as `TableOptions` and `publicStatementArguments`, that 5.20.0 has and
5.15.0 does not. 5.20.0, 5.23.0 and 5.26.1 have all four names that were looked up; 5.26.1 is the last release of
version 5. Version 6 was not compared. The exported names were not compared with those of the original library.

## Checks

- `tests/grdbInternal.swift`: behaviour of the library (guest test).
