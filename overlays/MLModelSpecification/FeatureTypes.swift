// MLModelSpecification.framework: the feature types, after Core ML's FeatureTypes.proto (apple/coremltools).

public enum FeatureType {
    // The format gives these no content that Xcode reads.
    public struct IntParameters {
        public init() {}
    }

    public struct DoubleParameters {
        public init() {}
    }

    public struct StringParameters {
        public init() {}
    }

    public struct DictionaryParameters {
        public init() {}
    }

    public struct SequenceParameters {
        public init() {}
    }

    public struct ImageParameters {
        public let width: Int
        public let height: Int

        public init(width: Int, height: Int) {
            self.width = width
            self.height = height
        }
    }

    public struct ShapedArrayParameters {
        public enum DataType {
            case int8, int32, double, float16, float32
        }

        public let dataType: DataType
        public let shape: [Int]

        public init(dataType: DataType, shape: [Int]) {
            self.dataType = dataType
            self.shape = shape
        }
    }

    public struct StateParameters {
        public enum ElementType {
            case array(ShapedArrayParameters)
        }

        public let elementType: ElementType

        public init(elementType: ElementType) {
            self.elementType = elementType
        }
    }

    case int(IntParameters)
    case double(DoubleParameters)
    case string(StringParameters)
    case image(ImageParameters)
    case shapedArray(ShapedArrayParameters)
    case dictionary(DictionaryParameters)
    case sequence(SequenceParameters)
    case state(StateParameters)
}

public struct FeatureDescription {
    public let name: String
    public let type: FeatureType

    public init(name: String, type: FeatureType) {
        self.name = name
        self.type = type
    }
}
