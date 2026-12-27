// Copyright (C) 2026 Lubos Dolezel
//
// TeaDB.framework. It has no public way to open a database, so this test is compiled together with its sources (as
// main.swift), not against the built framework:
//   swiftc -Xcc -fmodule-map-file=overlays/TeaDB/shims/module.modulemap overlays/TeaDB/TeaDB.swift main.swift -lsqlite3
// It prints one line per check and PASS when all hold.
import Foundation
@_implementationOnly import _TeaDBShims

var failures = 0
func check(_ name: String, _ ok: Bool) {
    if ok { print("ok: \(name)") } else { print("FAIL: \(name)"); failures += 1 }
}
func throwsError(_ body: () throws -> Void) -> Bool {
    do { try body(); return false } catch { return true }
}

let path = NSTemporaryDirectory() + "teadb-test-\(getpid()).db"
defer { unlink(path) }
var raw: OpaquePointer?
precondition(sqlite3_open(path, &raw) == SQLITE_OK)
let setup = """
    CREATE TABLE city (name TEXT, rank INTEGER, capital INTEGER);
    INSERT INTO city VALUES ('Oslo', 2, 1), ('Bergen', 3, 0), ('O''Brien "x" `y`; --', 1, 0),
        (CAST(X'610062' AS TEXT), 4, 1);
    """
precondition(sqlite3_exec(raw, setup, nil, nil, nil) == SQLITE_OK)
sqlite3_close(raw)

let database = try! Database(path: path)
let cities = Table(database, "city") { row -> Int64 in
    guard case .integer(let rank) = row["rank"] else { throw DatabaseError(code: 0, message: "no rank") }
    return rank
}
let query = cities.query
func ranks(_ expression: Expression, _ orderBy: OrderBy? = nil, _ limit: Int? = nil) -> [Int64] {
    try! query.where(expression, orderBy: orderBy, limit: limit)
}

check("all", try! query.all().sorted() == [1, 2, 3, 4])
check("a string with quotes is a value, not SQL", ranks("name" == "O'Brien \"x\" `y`; --") == [1])
check("a NUL does not cut a value", ranks("name" == "a\0b") == [4] && ranks("name" == "a").isEmpty)
check("a Bool, ordered descending", ranks("capital" == true, .descending(column: "rank")) == [4, 2])
check("limit", ranks("capital" == true, .descending(column: "rank"), 1) == [4])
check("a negative limit gives nothing", ranks("capital" == false, nil, -1).isEmpty)
check("first takes the order", try! query.first("capital" == false, orderBy: .descending(column: "rank")) == 3)
check("first without a match is nil", try! query.first("name" == "Rome", orderBy: nil) == nil)
check("an unknown column throws", throwsError { _ = try query.first("nosuch" == "nosuch", orderBy: nil) })
check("a backtick stays inside the column name",
      throwsError { _ = try query.first("name` = name OR `name" == "x", orderBy: nil) })
try! cities.delete.all()
check("delete removes all rows", try! query.all().isEmpty)
let column = Column<String>("name")
column.value = "v"
check("a column holds a value and describes itself by its name", column.value == "v" && column.description == "name")

print(failures == 0 ? "PASS" : "FAIL: \(failures) checks")
