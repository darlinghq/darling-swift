// SPDX-License-Identifier: Apache-2.0 WITH Swift-exception
// SPDX-FileCopyrightText: 2026 Lubos Dolezel

import Foundation

struct Item: DecodableWithConfiguration {
    let count: Int

    init(from decoder: any Decoder, configuration: Int) throws {
        let container = try decoder.singleValueContainer()
        count = container.decodeNil() ? configuration : try container.decode(Int.self) + configuration
    }
}

struct Envelope: DecodableWithConfiguration {
    let item: Item

    private enum CodingKeys: String, CodingKey {
        case itemCount
    }

    init(from decoder: any Decoder, configuration: Int) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        item = try container.decode(Item.self, forKey: .itemCount, configuration: configuration)
    }
}

enum Defaults: DecodingConfigurationProviding {
    static var decodingConfiguration: Int { 7 }
}

let decoder = JSONDecoder()
decoder.keyDecodingStrategy = .convertFromSnakeCase
let input = Data(#"{"item_count":5}"#.utf8)
let withValue = try decoder.decode(Envelope.self, from: input, configuration: 2)
precondition(withValue.item.count == 7)
let withProvider = try decoder.decode(Envelope.self, from: input, configuration: Defaults.self)
precondition(withProvider.item.count == 12)

let null = Data("null".utf8)
let decodedNull = try decoder.decode(Item.self, from: null, configuration: 4)
precondition(decodedNull.count == 4)

do {
    _ = try decoder.decode(Envelope.self, from: Data(#"{"item_count":"invalid"}"#.utf8), configuration: 2)
    fatalError("invalid configured field decoded successfully")
} catch DecodingError.typeMismatch(_, let context) {
    precondition(context.codingPath.map(\.stringValue) == ["itemCount"])
}

do {
    _ = try decoder.decode(Item.self, from: Data("[".utf8), configuration: 2)
    fatalError("invalid JSON decoded successfully")
} catch DecodingError.dataCorrupted(let context) {
    precondition(context.codingPath.isEmpty)
}

let plain = try decoder.decode(Int.self, from: Data("5".utf8))
precondition(plain == 5)
print("JSON decoding configuration passed")
