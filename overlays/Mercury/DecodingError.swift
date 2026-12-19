// Copyright (C) 2026 Lubos Dolezel

extension DecodingError {
    public static func typeMismatchError(
        expecting type: Any.Type,
        butFound value: Any,
        atCodingPath codingPath: [any CodingKey],
        debugDescription: String? = nil
    ) -> DecodingError {
        let description = debugDescription ?? "Expected to decode \(type) but found a \(Swift.type(of: value)) instead."
        return .typeMismatch(type, .init(codingPath: codingPath, debugDescription: description))
    }

    public static func typeMismatchError<Container: KeyedDecodingContainerProtocol>(
        expecting type: Any.Type,
        butFound value: Any,
        forKey key: Container.Key,
        in container: Container,
        debugDescription: String? = nil
    ) -> DecodingError {
        typeMismatchError(
            expecting: type,
            butFound: value,
            atCodingPath: container.codingPath + [key],
            debugDescription: debugDescription
        )
    }
}
