// SPDX-License-Identifier: Apache-2.0

import Foundation

extension DataFrameProtocol {
	public func writeCSV(to url: URL, options: CSVWritingOptions = .init()) throws {
		try csvRepresentation(options: options).write(to: url)
	}

	public func csvRepresentation(options: CSVWritingOptions = .init()) throws -> Data {
		let delimiter = String(options.delimiter)
		var output = [UInt8]()

		func quoted(_ text: String) -> String {
			// Standard library only: Foundation's string search and replace work by scalar on Darling. As measured, the delimiter
			// and the quote match whole characters and a line break matches by scalar.
			let needsQuotes = text.contains { $0 == options.delimiter || $0 == "\"" }
				|| text.unicodeScalars.contains("\n") || text.unicodeScalars.contains("\r")
			guard needsQuotes else { return text }
			var escaped = "\""
			for character in text {
				if character == "\"" { escaped.append(character) }
				escaped.append(character)
			}
			return escaped + "\""
		}

		func emit(_ fields: [String]) {
			output.append(contentsOf: fields.map(quoted).joined(separator: delimiter).utf8)
			output.append(contentsOf: options.newline.utf8)
		}

		let columns = self.columns
		if options.includesHeader { emit(columns.map { $0.name }) }
		for (row, index) in rows.indices.enumerated() {
			var fields = [String]()
			for column in columns {
				fields.append(try text(for: column[index], column: column.name, row: row, options: options))
			}
			emit(fields)
		}
		return Data(output)
	}

	private func text(for value: Any?, column: String, row: Int, options: CSVWritingOptions) throws -> String {
		switch value {
		case nil: return options.nilEncoding
		case let flag as Bool: return flag ? options.trueEncoding : options.falseEncoding
		case let date as Date: return options.dateFormatter(date)
		case let data as Data:
			guard let text = String(data: data, encoding: .utf8) else {
				throw CSVWritingError.badEncoding(row: row, column: column, data)
			}
			return text
		case let text as String: return text
		case let value?: return String(describing: value)
		}
	}
}
