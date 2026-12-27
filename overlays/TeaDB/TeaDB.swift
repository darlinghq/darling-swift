// Copyright (C) 2026 Lubos Dolezel
//
// TeaDB.framework: the typed layer over SQLite that Stocks and Weather bind.
//
// Only what those applications bind is public. They bind no initializer of Database, Table or Column and nothing that
// creates or inserts, so the initializers are internal (the test compiles this file into its own module).
// Database.Location and Database.CacheSize have no known cases.

@_implementationOnly import _TeaDBShims

public protocol ColumnType {}
public protocol QueryValueType {}

extension String: ColumnType {}
extension String: QueryValueType {}
extension Bool: QueryValueType {}

public struct JSON<Value> {
    public let value: Value
    init(_ value: Value) { self.value = value }
}

public enum Expression {
    case equal(String, any QueryValueType)
}

public func == (column: String, value: any QueryValueType) -> Expression {
    .equal(column, value)
}

public enum OrderBy {
    case descending(column: String)
}

struct DatabaseError: Error {
    let code: Int32
    let message: String
}

enum SQLValue {
    case null
    case integer(Int64)
    case text(String)

    init(_ value: any QueryValueType) throws {
        switch value {
        case let string as String: self = .text(string)
        case let flag as Bool: self = .integer(flag ? 1 : 0)
        default: throw DatabaseError(code: SQLITE_MISMATCH, message: "cannot bind \(type(of: value))")
        }
    }
}

typealias Row = [String: SQLValue]

// Backticks, not double quotes: SQLite reads an unknown "name" as a string literal instead of failing.
func quoted(_ identifier: String) -> String {
    "`" + identifier.split(separator: "`", omittingEmptySubsequences: false).joined(separator: "``") + "`"
}

public class Database {
    public enum Location {}
    public enum CacheSize {}

    private var handle: OpaquePointer?

    init(path: String) throws {
        let code = sqlite3_open_v2(path, &handle, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil)
        // A failed open still returns a handle to close; deinit does it.
        guard code == SQLITE_OK else { throw error(code) }
    }

    deinit {
        sqlite3_close_v2(handle)
    }

    private func error(_ code: Int32) -> DatabaseError {
        DatabaseError(code: code, message: String(cString: sqlite3_errmsg(handle)))
    }

    @discardableResult
    func execute(_ sql: String, _ bindings: [SQLValue] = []) throws -> [Row] {
        var statement: OpaquePointer?
        var code = sqlite3_prepare_v2(handle, sql, -1, &statement, nil)
        guard code == SQLITE_OK else { throw error(code) }
        defer { sqlite3_finalize(statement) }
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        for (index, value) in zip(Int32(1)..., bindings) {
            switch value {
            case .null: code = sqlite3_bind_null(statement, index)
            case .integer(let integer): code = sqlite3_bind_int64(statement, index, integer)
            case .text(let text):
                // With an explicit length, a NUL does not cut the string.
                let bytes = Array(text.utf8CString)
                code = sqlite3_bind_text(statement, index, bytes, Int32(bytes.count - 1), transient)
            }
            guard code == SQLITE_OK else { throw error(code) }
        }
        var rows: [Row] = []
        while true {
            code = sqlite3_step(statement)
            if code == SQLITE_DONE { return rows }
            guard code == SQLITE_ROW else { throw error(code) }
            var row = Row()
            for column in 0..<sqlite3_column_count(statement) {
                row[String(cString: sqlite3_column_name(statement, column))] = try read(statement, column)
            }
            rows.append(row)
        }
    }

    private func read(_ statement: OpaquePointer?, _ column: Int32) throws -> SQLValue {
        switch sqlite3_column_type(statement, column) {
        case SQLITE_NULL: return .null
        case SQLITE_INTEGER: return .integer(sqlite3_column_int64(statement, column))
        case SQLITE_TEXT:
            let start = sqlite3_column_text(statement, column)
            let count = Int(sqlite3_column_bytes(statement, column))
            return .text(String(decoding: UnsafeBufferPointer(start: start, count: count), as: UTF8.self))
        // No listed name can ask for a real or a blob.
        default: throw DatabaseError(code: SQLITE_MISMATCH, message: "unsupported column type")
        }
    }
}

public class Table<Element> {
    let database: Database
    let name: String
    let decode: (Row) throws -> Element

    init(_ database: Database, _ name: String, decode: @escaping (Row) throws -> Element) {
        self.database = database
        self.name = name
        self.decode = decode
    }

    public var query: Query<Element> { Query(self) }
    public var delete: Delete<Element> { Delete(self) }
}

public class Query<Element> {
    private let table: Table<Element>

    init(_ table: Table<Element>) { self.table = table }

    public func all() throws -> [Element] {
        try select(nil, orderBy: nil, limit: nil)
    }

    public func first(_ expression: Expression, orderBy: OrderBy?) throws -> Element? {
        try select(expression, orderBy: orderBy, limit: 1).first
    }

    public func `where`(_ expression: Expression, orderBy: OrderBy?, limit: Int?) throws -> [Element] {
        try select(expression, orderBy: orderBy, limit: limit)
    }

    private func select(_ expression: Expression?, orderBy: OrderBy?, limit: Int?) throws -> [Element] {
        var sql = "SELECT * FROM " + quoted(table.name)
        var bindings: [SQLValue] = []
        if case .equal(let column, let value) = expression {
            sql += " WHERE \(quoted(column)) = ?"
            bindings.append(try SQLValue(value))
        }
        if case .descending(let column) = orderBy {
            sql += " ORDER BY \(quoted(column)) DESC"
        }
        if let limit {
            sql += " LIMIT ?"
            // SQLite takes a negative limit as no limit.
            bindings.append(.integer(Int64(max(limit, 0))))
        }
        return try table.database.execute(sql, bindings).map(table.decode)
    }
}

public class Delete<Element> {
    private let table: Table<Element>

    init(_ table: Table<Element>) { self.table = table }

    public func all() throws {
        try table.database.execute("DELETE FROM " + quoted(table.name))
    }
}

public class Column<Value> {
    let name: String
    public var value: Value?

    init(_ name: String) { self.name = name }
}

extension Column: CustomStringConvertible {
    public var description: String { name }
}
