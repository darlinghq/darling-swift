// SPDX-License-Identifier: Apache-2.0
//
// CoreTransferable: the protocols, the result builder and the visibility type. Written for Darling from the module's
// public declarations and its public documentation; no Apple binary or private source was read. The result builder
// bodies are the ones the public interface prints (`@_alwaysEmitIntoClient`): the ABI fixes them, so they mirror it.

import Foundation
import Combine
import UniformTypeIdentifiers

@available(iOS 13.0, macOS 10.15, tvOS 13.0, watchOS 6.0, *)
@_originallyDefinedIn(module: "SwiftUI", iOS 18.0)
@_originallyDefinedIn(module: "SwiftUI", macOS 15.0)
@_originallyDefinedIn(module: "SwiftUI", tvOS 18.0)
@_originallyDefinedIn(module: "SwiftUI", watchOS 11.0)
extension Never {
	public typealias Body = Never
	public var body: Never { switch self {} }
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension Never: TransferRepresentation {
	public typealias Item = Never
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension Never: Transferable {
	public typealias Representation = Never
	public static var transferRepresentation: Never { fatalError("Never has no transfer representation") }
}

/// A type that can be exchanged with other processes through the pasteboard, drag and drop, sharing and file
/// export. The representations are listed from the highest fidelity to the lowest.
@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
@preconcurrency public protocol Transferable: Sendable {
	associatedtype Representation: TransferRepresentation
	@TransferRepresentationBuilder<Self> static var transferRepresentation: Self.Representation { get }
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public protocol TransferRepresentation<Item>: Sendable {
	associatedtype Item: Transferable
	associatedtype Body: TransferRepresentation
	@TransferRepresentationBuilder<Self.Item> var body: Self.Body { get }
	static func _decomposedTransferRepresentation(_ value: _TransferRepresentationValue<Self>, inputs: _TransferRepresentationInputs) -> _TransferRepresentationOutputs
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension TransferRepresentation {
	/// A representation with a body decomposes into the decomposition of its body.
	public static func _decomposedTransferRepresentation(_ value: _TransferRepresentationValue<Self>, inputs: _TransferRepresentationInputs) -> _TransferRepresentationOutputs {
		Body._decomposedTransferRepresentation(_TransferRepresentationValue(value.value.body), inputs: inputs)
	}
}

// The representations of this module have no body: they decompose directly. The public interface declares no `body` for
// them, so the witness is SPI and always emitted into the client, which exports no symbol for it.
@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
extension TransferRepresentation where Body == Never {
	@_spi(CoreTransferable) @_alwaysEmitIntoClient public var body: Never { fatalError("\(Self.self) is a primitive representation and has no body") }
}

@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
@resultBuilder public struct TransferRepresentationBuilder<Item> where Item: Transferable {
	public static func buildExpression<Encoder, Decoder>(_ content: CodableRepresentation<Item, Encoder, Decoder>) -> CodableRepresentation<Item, Encoder, Decoder> where Item: Decodable, Item: Encodable, Encoder: TopLevelEncoder, Decoder: TopLevelDecoder, Encoder.Output == Data, Decoder.Input == Data {
		content
	}

	@_alwaysEmitIntoClient public static func buildExpression<R>(_ content: R) -> R where Item == R.Item, R: TransferRepresentation {
		content
	}

	@_alwaysEmitIntoClient public static func buildBlock<Content>(_ content: Content) -> Content where Item == Content.Item, Content: TransferRepresentation {
		content
	}

	@_alwaysEmitIntoClient public static func buildBlock<C1, C2>(_ content1: C1, _ content2: C2) -> TupleTransferRepresentation<Item, (C1, C2)> where Item == C1.Item, C1: TransferRepresentation, C2: TransferRepresentation, C1.Item == C2.Item {
		TupleTransferRepresentation<Item, (C1, C2)>((content1, content2))
	}

	@_alwaysEmitIntoClient public static func buildBlock<C1, C2, C3>(_ content1: C1, _ content2: C2, _ content3: C3) -> TupleTransferRepresentation<Item, (C1, C2, C3)> where Item == C1.Item, C1: TransferRepresentation, C2: TransferRepresentation, C3: TransferRepresentation, C1.Item == C2.Item, C2.Item == C3.Item {
		TupleTransferRepresentation<Item, (C1, C2, C3)>((content1, content2, content3))
	}

	@_alwaysEmitIntoClient public static func buildBlock<C1, C2, C3, C4>(_ content1: C1, _ content2: C2, _ content3: C3, _ content4: C4) -> TupleTransferRepresentation<Item, (C1, C2, C3, C4)> where Item == C1.Item, C1: TransferRepresentation, C2: TransferRepresentation, C3: TransferRepresentation, C4: TransferRepresentation, C1.Item == C2.Item, C2.Item == C3.Item, C3.Item == C4.Item {
		TupleTransferRepresentation<Item, (C1, C2, C3, C4)>((content1, content2, content3, content4))
	}

	@_alwaysEmitIntoClient public static func buildBlock<C1, C2, C3, C4, C5>(_ content1: C1, _ content2: C2, _ content3: C3, _ content4: C4, _ content5: C5) -> TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5)> where Item == C1.Item, C1: TransferRepresentation, C2: TransferRepresentation, C3: TransferRepresentation, C4: TransferRepresentation, C5: TransferRepresentation, C1.Item == C2.Item, C2.Item == C3.Item, C3.Item == C4.Item, C4.Item == C5.Item {
		TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5)>((content1, content2, content3, content4, content5))
	}

	@_alwaysEmitIntoClient public static func buildBlock<C1, C2, C3, C4, C5, C6>(_ content1: C1, _ content2: C2, _ content3: C3, _ content4: C4, _ content5: C5, _ content6: C6) -> TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6)> where Item == C1.Item, C1: TransferRepresentation, C2: TransferRepresentation, C3: TransferRepresentation, C4: TransferRepresentation, C5: TransferRepresentation, C6: TransferRepresentation, C1.Item == C2.Item, C2.Item == C3.Item, C3.Item == C4.Item, C4.Item == C5.Item, C5.Item == C6.Item {
		TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6)>((content1, content2, content3, content4, content5, content6))
	}

	@_alwaysEmitIntoClient public static func buildBlock<C1, C2, C3, C4, C5, C6, C7>(_ content1: C1, _ content2: C2, _ content3: C3, _ content4: C4, _ content5: C5, _ content6: C6, _ content7: C7) -> TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6, C7)> where Item == C1.Item, C1: TransferRepresentation, C2: TransferRepresentation, C3: TransferRepresentation, C4: TransferRepresentation, C5: TransferRepresentation, C6: TransferRepresentation, C7: TransferRepresentation, C1.Item == C2.Item, C2.Item == C3.Item, C3.Item == C4.Item, C4.Item == C5.Item, C5.Item == C6.Item, C6.Item == C7.Item {
		TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6, C7)>((content1, content2, content3, content4, content5, content6, content7))
	}

	@_alwaysEmitIntoClient public static func buildBlock<C1, C2, C3, C4, C5, C6, C7, C8>(_ content1: C1, _ content2: C2, _ content3: C3, _ content4: C4, _ content5: C5, _ content6: C6, _ content7: C7, _ content8: C8) -> TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6, C7, C8)> where Item == C1.Item, C1: TransferRepresentation, C2: TransferRepresentation, C3: TransferRepresentation, C4: TransferRepresentation, C5: TransferRepresentation, C6: TransferRepresentation, C7: TransferRepresentation, C8: TransferRepresentation, C1.Item == C2.Item, C2.Item == C3.Item, C3.Item == C4.Item, C4.Item == C5.Item, C5.Item == C6.Item, C6.Item == C7.Item, C7.Item == C8.Item {
		TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6, C7, C8)>((content1, content2, content3, content4, content5, content6, content7, content8))
	}

	@_alwaysEmitIntoClient public static func buildBlock<C1, C2, C3, C4, C5, C6, C7, C8, C9>(_ content1: C1, _ content2: C2, _ content3: C3, _ content4: C4, _ content5: C5, _ content6: C6, _ content7: C7, _ content8: C8, _ content9: C9) -> TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6, C7, C8, C9)> where Item == C1.Item, C1: TransferRepresentation, C2: TransferRepresentation, C3: TransferRepresentation, C4: TransferRepresentation, C5: TransferRepresentation, C6: TransferRepresentation, C7: TransferRepresentation, C8: TransferRepresentation, C9: TransferRepresentation, C1.Item == C2.Item, C2.Item == C3.Item, C3.Item == C4.Item, C4.Item == C5.Item, C5.Item == C6.Item, C6.Item == C7.Item, C7.Item == C8.Item, C8.Item == C9.Item {
		TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6, C7, C8, C9)>((content1, content2, content3, content4, content5, content6, content7, content8, content9))
	}

	@_alwaysEmitIntoClient public static func buildBlock<C1, C2, C3, C4, C5, C6, C7, C8, C9, C10>(_ content1: C1, _ content2: C2, _ content3: C3, _ content4: C4, _ content5: C5, _ content6: C6, _ content7: C7, _ content8: C8, _ content9: C9, _ content10: C10) -> TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6, C7, C8, C9, C10)> where Item == C1.Item, C1: TransferRepresentation, C2: TransferRepresentation, C3: TransferRepresentation, C4: TransferRepresentation, C5: TransferRepresentation, C6: TransferRepresentation, C7: TransferRepresentation, C8: TransferRepresentation, C9: TransferRepresentation, C10: TransferRepresentation, C1.Item == C2.Item, C2.Item == C3.Item, C3.Item == C4.Item, C4.Item == C5.Item, C5.Item == C6.Item, C6.Item == C7.Item, C7.Item == C8.Item, C8.Item == C9.Item, C9.Item == C10.Item {
		TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6, C7, C8, C9, C10)>((content1, content2, content3, content4, content5, content6, content7, content8, content9, content10))
	}
}

/// Who may see a representation. `all` is the widest and `ownProcess` the narrowest.
@available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
public struct TransferRepresentationVisibility: Sendable, Equatable {
	// Widest scope first; team and group sit at the same level (each exists on different platforms).
	let _id: Int
	let _scope: Int

	public static let all = TransferRepresentationVisibility(_id: 0, _scope: 3)
	@available(macOS, unavailable)
	public static let team = TransferRepresentationVisibility(_id: 1, _scope: 2)
	@available(iOS, unavailable)
	@available(tvOS, unavailable)
	@available(watchOS, unavailable)
	public static let group = TransferRepresentationVisibility(_id: 2, _scope: 2)
	public static let ownProcess = TransferRepresentationVisibility(_id: 3, _scope: 1)

	public static func == (a: TransferRepresentationVisibility, b: TransferRepresentationVisibility) -> Bool {
		a._id == b._id
	}
}
