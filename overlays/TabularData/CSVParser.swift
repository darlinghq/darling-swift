// SPDX-License-Identifier: Apache-2.0

import Foundation

// Splits CSV text into records of raw cells following RFC 4180, with the options' delimiter, optional quoting (a quote
// inside a quoted cell is doubled) and optional backslash-style escaping. CR, LF and CRLF all end a record.
struct CSVParser {
	let delimiter: [UInt8]
	let escape: UInt8?
	let usesQuoting: Bool
	let ignoresEmptyLines: Bool

	init(options: CSVReadingOptions) throws {
		delimiter = Array(String(options.delimiter).utf8)
		guard options.delimiter != "\n", options.delimiter != "\r", !(options.usesQuoting && options.delimiter == "\"") else {
			throw CSVReadingError.unsupportedEncoding("the delimiter \(options.delimiter.debugDescription) conflicts with the record syntax")
		}
		if options.usesEscaping {
			let bytes = Array(String(options.escapeCharacter).utf8)
			guard bytes.count == 1 else {
				throw CSVReadingError.unsupportedEncoding("the escape character \(options.escapeCharacter.debugDescription) is not a single byte")
			}
			escape = bytes[0]
		} else {
			escape = nil
		}
		usesQuoting = options.usesQuoting
		ignoresEmptyLines = options.ignoresEmptyLines
	}

	func parse(_ data: Data) throws -> [[Data]] {
		let bytes = [UInt8](data)
		let quote: UInt8 = 0x22
		var index = bytes.starts(with: [0xEF, 0xBB, 0xBF]) ? 3 : 0
		var records = [[Data]]()
		var record = [Data]()
		var field = [UInt8]()
		var inQuote = false
		var closedQuote = false
		var startedField = false
		var recordHasContent = false

		func endField() {
			record.append(Data(field))
			field.removeAll(keepingCapacity: true)
			closedQuote = false
			startedField = false
		}

		func endRecord() {
			if record.count == 1, record[0].isEmpty, !recordHasContent, ignoresEmptyLines {
				record.removeAll()
				return
			}
			records.append(record)
			record.removeAll()
			recordHasContent = false
		}

		func isDelimiter(at position: Int) -> Bool {
			position + delimiter.count <= bytes.count && bytes[position ..< position + delimiter.count].elementsEqual(delimiter)
		}

		while index < bytes.count {
			let byte = bytes[index]
			if inQuote {
				if let escape, byte == escape, index + 1 < bytes.count {
					field.append(bytes[index + 1])
					index += 2
				} else if byte == quote {
					if index + 1 < bytes.count, bytes[index + 1] == quote {
						field.append(quote)
						index += 2
					} else {
						inQuote = false
						closedQuote = true
						index += 1
					}
				} else {
					field.append(byte)
					index += 1
				}
				continue
			}
			if let escape, byte == escape, index + 1 < bytes.count {
				guard !closedQuote else { throw CSVReadingError.misplacedQuote(row: ProbeDefaults.csvErrorRow(record: records.count), column: record.count) }
				field.append(bytes[index + 1])
				index += 2
				startedField = true
				recordHasContent = true
			} else if isDelimiter(at: index) {
				endField()
				index += delimiter.count
				recordHasContent = true
			} else if byte == 0x0A || byte == 0x0D {
				index += byte == 0x0D && index + 1 < bytes.count && bytes[index + 1] == 0x0A ? 2 : 1
				endField()
				endRecord()
			} else if usesQuoting, byte == quote {
				guard !startedField, !closedQuote else { throw CSVReadingError.misplacedQuote(row: ProbeDefaults.csvErrorRow(record: records.count), column: record.count) }
				inQuote = true
				startedField = true
				recordHasContent = true
				index += 1
			} else {
				guard !closedQuote else { throw CSVReadingError.misplacedQuote(row: ProbeDefaults.csvErrorRow(record: records.count), column: record.count) }
				field.append(byte)
				startedField = true
				recordHasContent = true
				index += 1
			}
		}
		if inQuote { throw CSVReadingError.misplacedQuote(row: ProbeDefaults.csvErrorRow(record: records.count), column: record.count) }
		if recordHasContent || !field.isEmpty || startedField || closedQuote || !record.isEmpty {
			endField()
			endRecord()
		}
		return records
	}
}
