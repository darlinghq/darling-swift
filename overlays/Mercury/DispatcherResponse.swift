// Copyright (C) 2026 Lubos Dolezel

@frozen
public enum DispatcherResponse<Response: Codable, Failure: Codable>: Codable {
    case error(Failure)
    case success(Response)

    private enum CodingKeys: String, CodingKey {
        case error
        case response
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let failure = try container.decodeIfPresent(Failure.self, forKey: .error) {
            self = .error(failure)
        } else {
            self = .success(try container.decode(Response.self, forKey: .response))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .error(let failure):
            try container.encode(failure, forKey: .error)
        case .success(let response):
            try container.encode(response, forKey: .response)
        }
    }
}
