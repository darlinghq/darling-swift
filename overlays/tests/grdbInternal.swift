// Copyright (C) 2027 Lê Đình Quốc Hưng (@bobbyshop-vui)
//
// GRDBInternal.framework is GRDB.swift built under that module name: a database in memory, statements with arguments,
// records, a transaction that is rolled back, a migration and the errors of SQLite.
import Foundation
import GRDBInternal

var failures = 0
func check(_ condition: Bool, _ message: String) {
    if !condition { print("FAIL: \(message)"); failures += 1 }
}

struct Player: Codable, FetchableRecord, PersistableRecord, Equatable {
    var id: Int64
    var name: String
    var score: Int?
}

struct Stop: Error {}

func run() throws {
    let queue = try DatabaseQueue()
    var migrator = DatabaseMigrator()
    migrator.registerMigration("players") { db in
        try db.create(table: "player") { table in
            table.column("id", .integer).primaryKey()
            table.column("name", .text).notNull()
            table.column("score", .integer)
        }
    }
    try migrator.migrate(queue)
    check(try queue.read { try $0.tableExists("player") }, "the migration made the table")

    let arthur = Player(id: 1, name: "Arthur", score: 100), barbara = Player(id: 2, name: "Barbara", score: nil)
    try queue.write { db in
        try arthur.insert(db)
        try db.execute(sql: "INSERT INTO player (id, name, score) VALUES (?, ?, ?)", arguments: [2, "Barbara", nil])
    }
    let players = try queue.read { try Player.order(Column("name").desc).fetchAll($0) }
    check(players == [barbara, arthur], "the records are read back in order, got \(players)")
    let best = try queue.read { try Int.fetchOne($0, sql: "SELECT MAX(score) FROM player") }
    check(best == 100, "a single value is \(String(describing: best))")

    do {
        try queue.write { db in
            try Player.deleteAll(db)
            throw Stop()
        }
        check(false, "the error of the block is thrown")
    } catch is Stop {}
    check(try queue.read { try Player.fetchCount($0) } == 2, "the transaction was rolled back")

    do {
        try queue.write { try arthur.insert($0) }
        check(false, "a second record with the same key is an error")
    } catch let error as DatabaseError {
        check(error.resultCode == .SQLITE_CONSTRAINT, "the error is \(error)")
    }
}

do { try run() } catch { print("FAIL: \(error)"); failures += 1 }
if failures == 0 { print("PASS: grdbInternal") }
exit(failures == 0 ? 0 : 1)
