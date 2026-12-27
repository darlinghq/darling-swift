// Copyright (C) 2026 Lubos Dolezel
//
// TeaDB.framework: the typed layer over SQLite that Stocks and Weather bind.
//
// Stub: only the names those applications bind are public. None of them creates a Database, Table, Query, Delete or
// Column, so Darling has no way to open this database.

public protocol ColumnType {}
public protocol QueryValueType {}

extension String: ColumnType {}
extension String: QueryValueType {}
extension Bool: QueryValueType {}

public struct JSON<Value> {
    public let value: Value
}

public enum Expression {
    case equal
}

public func == (column: String, value: any QueryValueType) -> Expression {
    .equal
}

public enum OrderBy {
    case descending(column: String)
}

struct DatabaseUnavailable: Error {}

public class Database {
    public enum Location {}
    public enum CacheSize {}
}

public class Table<Element> {
    public var query: Query<Element> { Query() }
    public var delete: Delete<Element> { Delete() }
}

// These throw, so that a caller never takes a missing database for an empty one.
public class Query<Element> {
    public func all() throws -> [Element] {
        throw DatabaseUnavailable()
    }

    public func first(_ expression: Expression, orderBy: OrderBy?) throws -> Element? {
        throw DatabaseUnavailable()
    }

    public func `where`(_ expression: Expression, orderBy: OrderBy?, limit: Int?) throws -> [Element] {
        throw DatabaseUnavailable()
    }
}

public class Delete<Element> {
    public func all() throws {
        throw DatabaseUnavailable()
    }
}

public class Column<Value> {
    public var value: Value?
}

extension Column: CustomStringConvertible {
    public var description: String { "Column" }
}
