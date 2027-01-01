// The ML program part of MLModelSpecification.framework (private), written for Darling: a Swift view of Core ML's
// MIL.proto (apple/coremltools, mlmodel/format). Names are those Xcode's MPSToolsUI imports, and cases the SDK's
// .tbd adds to those types. The initialisers are Darling's own, so that values can be made in tests; some differ from
// Apple's. The values only store what they are given.

import Foundation

public struct MLProgram {
    public let version: Int
    public let functions: [String: Function]
    public var mainFunction: Function? { functions["main"] }

    public init(version: Int, functions: [String: Function]) {
        self.version = version
        self.functions = functions
    }

    public struct Function {
        public let opset: String
        public let blockSpecializations: [String: Block]

        public init(opset: String, blockSpecializations: [String: Block]) {
            self.opset = opset
            self.blockSpecializations = blockSpecializations
        }
    }

    public struct Block {
        public let operations: [Operation]

        public init(operations: [Operation]) {
            self.operations = operations
        }
    }

    public struct Operation {
        public let name: String
        public let inputs: [String: Argument]
        public let outputs: [NamedValueType]
        public let attributes: [String: Value]

        public init(name: String, inputs: [String: Argument], outputs: [NamedValueType],
                    attributes: [String: Value] = [:]) {
            self.name = name
            self.inputs = inputs
            self.outputs = outputs
            self.attributes = attributes
        }
    }

    public struct Argument {
        public enum Binding {
            case name(String)
            case value(Value)
        }

        public let bindings: [Binding]

        public init(bindings: [Binding]) {
            self.bindings = bindings
        }
    }

    public struct NamedValueType {
        public let name: String
        public let type: ValueType

        public init(name: String, type: ValueType) {
            self.name = name
            self.type = type
        }
    }

    // A client's code depends on whether an enum is indirect, and no name shows it. That this one is, and the others are
    // not, is a guess: settle it before a model can be read, since only then does a client get such values.
    public indirect enum ValueType {
        public struct TensorParameters {
            public let dataType: DataType
            public let shape: [ShapeDimension]

            public init(dataType: DataType, shape: [ShapeDimension]) {
                self.dataType = dataType
                self.shape = shape
            }
        }

        public struct ListParameters {
            public let type: ValueType
            public let length: ShapeDimension

            public init(type: ValueType, length: ShapeDimension) {
                self.type = type
                self.length = length
            }
        }

        public struct TupleParameters {
            public let types: [ValueType]

            public init(types: [ValueType]) {
                self.types = types
            }
        }

        public struct DictionaryParameters {
            public let keyType: ValueType
            public let valueType: ValueType

            public init(keyType: ValueType, valueType: ValueType) {
                self.keyType = keyType
                self.valueType = valueType
            }
        }

        public struct StateParameters {
            public let wrappedType: ValueType

            public init(wrappedType: ValueType) {
                self.wrappedType = wrappedType
            }
        }

        case tensor(TensorParameters)
        case list(ListParameters)
        case tuple(TupleParameters)
        case dictionary(DictionaryParameters)
        case state(StateParameters)
    }

    public enum ShapeDimension {
        case constant(Int)
        case unknown(variadic: Bool)
    }

    public enum DataType {
        case bool, string
        case int4, int8, int16, int32, int64
        case uint1, uint2, uint3, uint4, uint6, uint8, uint16, uint32, uint64
        case float16, float32, float64, bfloat16, float8E4M3Fn, float8E5M2

        // In bits, a guess; a string has no fixed size.
        public var size: Int? {
            switch self {
            case .string: return nil
            case .uint1: return 1
            case .uint2: return 2
            case .uint3: return 3
            case .int4, .uint4: return 4
            case .uint6: return 6
            case .bool, .int8, .uint8, .float8E4M3Fn, .float8E5M2: return 8
            case .int16, .uint16, .float16, .bfloat16: return 16
            case .int32, .uint32, .float32: return 32
            case .int64, .uint64, .float64: return 64
            }
        }
    }

    public struct Value {
        public enum Tensor {
            case floats([Float])
            case ints([Int32])
            case bools([Bool])
            case strings([String])
            case longInts([Int64])
            case doubles([Double])
            case bytes(Data)
        }

        public struct List {
            public let elements: [Value]

            public init(elements: [Value]) {
                self.elements = elements
            }
        }

        public struct Tuple {
            public let elements: [Value]

            public init(elements: [Value]) {
                self.elements = elements
            }
        }

        public struct Dictionary {
            public let keyValuePairs: [(Value, Value)]

            public init(keyValuePairs: [(Value, Value)]) {
                self.keyValuePairs = keyValuePairs
            }
        }

        public enum ImmediateValue {
            case tensor(Tensor)
            case tuple(Tuple)
            case list(List)
            case dictionary(Dictionary)
        }

        public struct BlobFileValue {
            public let fileName: String
            public let offset: Int

            public init(fileName: String, offset: Int) {
                self.fileName = fileName
                self.offset = offset
            }
        }

        public enum Representation {
            case immediate(ImmediateValue)
            case blobFile(BlobFileValue)
        }

        public let type: ValueType
        public let representation: Representation?

        public init(type: ValueType, representation: Representation) {
            self.type = type
            self.representation = representation
        }
    }
}
