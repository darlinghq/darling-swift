// Copyright (C) 2026 Lubos Dolezel
//
// TeaDB.framework. Build it against the overlay module directory and link the installed TeaDB binary like the other
// overlay tests; it prints one line per check and PASS when all hold. No public name creates a database, a table or a
// column, so this checks only what a client can reach.
import TeaDB

var failures = 0
func check(_ name: String, _ ok: Bool) {
    if ok { print("ok: \(name)") } else { print("FAIL: \(name)"); failures += 1 }
}

// The size that macOS gives each existential: 40 bytes without a class bound, 16 with one.
check("size of any ColumnType", MemoryLayout<any ColumnType>.size == 40)
check("size of any QueryValueType", MemoryLayout<any QueryValueType>.size == 40)

let text: Any.Type = String.self
let flag: Any.Type = Bool.self
check("String is a column type and a query value", text is any ColumnType.Type && text is any QueryValueType.Type)
check("Bool is a query value", flag is any QueryValueType.Type)
let column: Any.Type = Column<String>.self
check("a column has a description", column is any CustomStringConvertible.Type)

let expressions: [Expression] = ["name" == "Oslo", "capital" == true]
if case .descending(let name) = OrderBy.descending(column: "rank") {
    check("an order keeps its column", name == "rank")
}
_ = expressions
_ = (Database.Location.self, Database.CacheSize.self, JSON<Int>.self, Table<Int>.self, Query<Int>.self, Delete<Int>.self)

print(failures == 0 ? "PASS" : "FAIL: \(failures) checks")
