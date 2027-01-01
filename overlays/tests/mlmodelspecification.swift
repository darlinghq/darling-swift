// MLModelSpecification's values keep what they are given; loading a model fails, a missing file as Foundation does.
import Foundation
import MLModelSpecification

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let image = FeatureType.ImageParameters(width: 3, height: 4)
check(image.width == 3 && image.height == 4, "image size")
let array = FeatureType.ShapedArrayParameters(dataType: .float16, shape: [1, 2])
func isArray(_ p: FeatureType.ShapedArrayParameters) -> Bool { p.dataType == .float16 && p.shape == [1, 2] }
check(isArray(array), "shaped array")
check([FeatureType.ShapedArrayParameters.DataType.int8, .int32, .double, .float16, .float32].enumerated()
    .allSatisfy { i, t in "\(t)" == ["int8", "int32", "double", "float16", "float32"][i] }, "array data types")

let featureTypes: [FeatureType] = [
    .int(.init()), .double(.init()), .string(.init()), .image(image), .shapedArray(array), .dictionary(.init()),
    .sequence(.init()), .state(.init(elementType: .array(array))),
]
let featureNames = featureTypes.map { type -> String in
    switch type {
    case .int: return "int"
    case .double: return "double"
    case .string: return "string"
    case .image(let p): return p.width == 3 && p.height == 4 ? "image" : "bad"
    case .shapedArray(let p): return isArray(p) ? "shapedArray" : "bad"
    case .dictionary: return "dictionary"
    case .sequence: return "sequence"
    case .state(let p):
        if case .array(let element) = p.elementType, isArray(element) { return "state" }
        return "bad"
    @unknown default: return "unknown"
    }
}
check(featureNames == ["int", "double", "string", "image", "shapedArray", "dictionary", "sequence", "state"],
      "feature types")
let feature = FeatureDescription(name: "x", type: .image(image))
if case .image(let p) = feature.type { check(feature.name == "x" && p.width == 3, "feature") }
else { check(false, "feature") }

typealias Program = MLProgram
let int32 = Program.ValueType.tensor(.init(dataType: .int32, shape: [.constant(2), .unknown(variadic: true)]))
func isInt32(_ type: Program.ValueType) -> Bool {
    guard case .tensor(let p) = type, p.dataType == .int32, p.shape.count == 2,
          case .constant(2) = p.shape[0], case .unknown(true) = p.shape[1] else { return false }
    return true
}
check(isInt32(int32), "tensor type")
if case .list(let p) = Program.ValueType.list(.init(type: int32, length: .constant(5))),
   case .constant(5) = p.length { check(isInt32(p.type), "list type") } else { check(false, "list type") }
if case .tuple(let p) = Program.ValueType.tuple(.init(types: [int32])) {
    check(p.types.count == 1 && isInt32(p.types[0]), "tuple type")
} else { check(false, "tuple type") }
let other = Program.ValueType.tuple(.init(types: []))
if case .dictionary(let p) = Program.ValueType.dictionary(.init(keyType: int32, valueType: other)),
   case .tuple = p.valueType { check(isInt32(p.keyType), "dictionary type") } else { check(false, "dictionary type") }
if case .state(let p) = Program.ValueType.state(.init(wrappedType: int32)) {
    check(isInt32(p.wrappedType), "state type")
} else { check(false, "state type") }

func describe(_ tensor: Program.Value.Tensor) -> String {
    switch tensor {
    case .floats(let v): return "floats \(v)"
    case .ints(let v): return "ints \(v)"
    case .bools(let v): return "bools \(v)"
    case .strings(let v): return "strings \(v)"
    case .longInts(let v): return "longInts \(v)"
    case .doubles(let v): return "doubles \(v)"
    case .bytes(let v): return "bytes \(Array(v))"
    @unknown default: return "unknown"
    }
}
let tensors: [Program.Value.Tensor] = [
    .floats([1.5]), .ints([2]), .bools([true]), .strings(["s"]), .longInts([3]), .doubles([2.5]), .bytes(Data([7])),
]
check(tensors.map(describe) == ["floats [1.5]", "ints [2]", "bools [true]", "strings [\"s\"]", "longInts [3]",
                                "doubles [2.5]", "bytes [7]"], "tensors")

let value = Program.Value(type: int32, representation: .immediate(.tensor(.ints([9]))))
func isNine(_ value: Program.Value) -> Bool {
    guard isInt32(value.type), case .immediate(.tensor(let t)) = value.representation else { return false }
    return describe(t) == "ints [9]"
}
check(isNine(value), "immediate value")
let blob = Program.Value(type: int32, representation: .blobFile(.init(fileName: "w.bin", offset: 64)))
if case .blobFile(let b) = blob.representation {
    check(b.fileName == "w.bin" && b.offset == 64, "blob value")
} else { check(false, "blob value") }
if case .list(let l) = Program.Value.ImmediateValue.list(.init(elements: [value])),
   case .tuple(let t) = Program.Value.ImmediateValue.tuple(.init(elements: [value, value])),
   case .dictionary(let d) = Program.Value.ImmediateValue.dictionary(.init(keyValuePairs: [(value, blob)])) {
    check(l.elements.count == 1 && isNine(l.elements[0]) && t.elements.count == 2 && isNine(t.elements[1])
        && d.keyValuePairs.count == 1 && isNine(d.keyValuePairs[0].0), "collection values")
} else { check(false, "collection values") }

let operation = Program.Operation(
    name: "add", inputs: ["x": .init(bindings: [.name("a"), .value(value)])],
    outputs: [.init(name: "y", type: int32)], attributes: ["val": value])
let function = Program.Function(opset: "CoreML8", blockSpecializations: ["CoreML8": .init(operations: [operation])])
let program = Program(version: 1, functions: ["main": function, "other": .init(opset: "", blockSpecializations: [:])])
check(program.mainFunction?.opset == "CoreML8", "main function")
check(Program(version: 1, functions: [:]).mainFunction == nil, "no main function")
if let op = program.mainFunction?.blockSpecializations["CoreML8"]?.operations.first,
   let bindings = op.inputs["x"]?.bindings, bindings.count == 2,
   case .name("a") = bindings[0], case .value(let bound) = bindings[1], let attribute = op.attributes["val"] {
    check(op.name == "add" && op.outputs.map(\.name) == ["y"] && isInt32(op.outputs[0].type)
        && isNine(bound) && isNine(attribute), "operation")
} else { check(false, "operation") }

let types: [Program.DataType] = [
    .bool, .string, .int4, .int8, .int16, .int32, .int64, .uint1, .uint2, .uint3, .uint4, .uint6, .uint8, .uint16,
    .uint32, .uint64, .float16, .float32, .float64, .bfloat16, .float8E4M3Fn, .float8E5M2,
]
check(types.map { $0.size ?? 0 } == [8, 0, 4, 8, 16, 32, 64, 1, 2, 3, 4, 6, 8, 16, 32, 64, 16, 32, 64, 16, 8, 8],
      "data type sizes")

let pipeline = PipelineConfiguration(models: [], names: ["p"])
let classifierPipeline = PipelineClassifierConfiguration(models: [], names: ["c"])
let regressorPipeline = PipelineRegressorConfiguration(models: [], names: ["r"])
let regressor = LinearRegressorConfiguration(weights: [[1, 2]], offset: [3], postEvaluationFunction: .probit)
let classifier = LinearClassifierConfiguration(
    weights: [[4]], offset: [5], classLabels: .int([6]), postEvaluationFunction: .logit)
let scaler = ScalerConfiguration(offset: [1], scale: [2])
let extractor = ArrayFeatureExtractorConfiguration(indices: [8])
let suppressor = NonMaximumSuppressorConfiguration(
    iouThreshold: 0.25, confidenceThreshold: 0.5, confidenceInputFeatureName: "a", coordinatesInputFeatureName: "b",
    iouThresholdInputFeatureName: "c", confidenceThresholdInputFeatureName: "d", confidenceOutputFeatureName: "e",
    coordinatesOutputFeatureName: "f")
let tagger = WordTaggerConfiguration(
    language: "en", revision: 2, tokensOutputFeatureName: "a", tokenTagsOutputFeatureName: "b",
    tokenLocationsOutputFeatureName: "c", tokenLengthsOutputFeatureName: "d", stringTags: ["t"])
let text = TextClassifierConfiguration(language: "de", stringClassLabels: ["u"])
let gazetteer = GazetteerConfiguration(language: "fr", stringClassLabels: ["v"])
let embedding = WordEmbeddingConfiguration(language: "it", revision: 3)
let custom = CustomModelConfiguration(className: "K")
let linked = LinkedModelConfiguration(fileName: "l", searchPath: "/s")
let odie = ODIELibrary(fileName: "o")

func describe(_ kind: ModelKind) -> String {
    switch kind {
    case .pipeline(let c): return "pipeline \(c.names) \(c.models.count)"
    case .pipelineClassifier(let c): return "pipelineClassifier \(c.names)"
    case .pipelineRegressor(let c): return "pipelineRegressor \(c.names)"
    case .linearRegressor(let c): return "linearRegressor \(c.weights) \(c.offset) \(c.postEvaluationFunction)"
    case .linearClassifier(let c):
        let labels: String
        switch c.classLabels {
        case .int(let v): labels = "int \(v)"
        case .string(let v): labels = "string \(v)"
        @unknown default: labels = "unknown"
        }
        return "linearClassifier \(c.weights) \(c.offset) \(labels) \(c.postEvaluationFunction)"
    case .scaler(let c): return "scaler \(c.offset) \(c.scale)"
    case .arrayFeatureExtractor(let c): return "arrayFeatureExtractor \(c.indices)"
    case .nonMaximumSuppressor(let c):
        return "nonMaximumSuppressor \(c.iouThreshold) \(c.confidenceThreshold) " + c.confidenceInputFeatureName
            + c.coordinatesInputFeatureName + c.iouThresholdInputFeatureName + c.confidenceThresholdInputFeatureName
            + c.confidenceOutputFeatureName + c.coordinatesOutputFeatureName
    case .wordTagger(let c):
        return "wordTagger \(c.language) \(c.revision) \(c.stringTags) " + c.tokensOutputFeatureName
            + c.tokenTagsOutputFeatureName + c.tokenLocationsOutputFeatureName + c.tokenLengthsOutputFeatureName
    case .textClassifier(let c): return "textClassifier \(c.language) \(c.stringClassLabels)"
    case .gazetteer(let c): return "gazetteer \(c.language) \(c.stringClassLabels)"
    case .wordEmbedding(let c): return "wordEmbedding \(c.language) \(c.revision)"
    case .custom(let c): return "custom \(c.className)"
    case .linked(let c): return "linked \(c.fileName) \(c.searchPath ?? "-")"
    case .odieLibrary(let c): return "odieLibrary \(c.fileName)"
    case .visionFeaturePrint(.scene(let p)): return "scene \(p.version)"
    case .visionFeaturePrint(.object(let p)): return "object \(p.version) \(p.outputs)"
    case .audioFeaturePrint(.sound(let p)): return "sound \(p.version)"
    case .soundPreprocessor(.vggish): return "vggish"
    case .mlProgram(let p): return "mlProgram \(p.mainFunction?.opset ?? "-")"
    case .supportVectorRegressor: return "supportVectorRegressor"
    case .treeEnsembleRegressor: return "treeEnsembleRegressor"
    case .neuralNetworkRegressor: return "neuralNetworkRegressor"
    case .bayesianProbitRegressor: return "bayesianProbitRegressor"
    case .supportVectorClassifier: return "supportVectorClassifier"
    case .treeEnsembleClassifier: return "treeEnsembleClassifier"
    case .neuralNetworkClassifier: return "neuralNetworkClassifier"
    case .kNearestNeighborsClassifier: return "kNearestNeighborsClassifier"
    case .neuralNetwork: return "neuralNetwork"
    case .itemSimilarityRecommender: return "itemSimilarityRecommender"
    case .classConfidenceThresholding: return "classConfidenceThresholding"
    case .oneHotEncoder: return "oneHotEncoder"
    case .imputer: return "imputer"
    case .featureVectorizer: return "featureVectorizer"
    case .dictionaryVectorizer: return "dictionaryVectorizer"
    case .categoricalMapping: return "categoricalMapping"
    case .normalizer: return "normalizer"
    case .identity: return "identity"
    case .serialized: return "serialized"
    default: return "unknown"
    }
}
let kinds: [(ModelKind, String)] = [
    (.pipeline(pipeline), "pipeline [\"p\"] 0"),
    (.pipelineClassifier(classifierPipeline), "pipelineClassifier [\"c\"]"),
    (.pipelineRegressor(regressorPipeline), "pipelineRegressor [\"r\"]"),
    (.linearRegressor(regressor), "linearRegressor [[1.0, 2.0]] [3.0] probit"),
    (.linearClassifier(classifier), "linearClassifier [[4.0]] [5.0] int [6] logit"),
    (.scaler(scaler), "scaler [1.0] [2.0]"),
    (.arrayFeatureExtractor(extractor), "arrayFeatureExtractor [8]"),
    (.nonMaximumSuppressor(suppressor), "nonMaximumSuppressor 0.25 0.5 abcdef"),
    (.wordTagger(tagger), "wordTagger en 2 [\"t\"] abcd"),
    (.textClassifier(text), "textClassifier de [\"u\"]"),
    (.gazetteer(gazetteer), "gazetteer fr [\"v\"]"),
    (.wordEmbedding(embedding), "wordEmbedding it 3"),
    (.custom(custom), "custom K"),
    (.linked(linked), "linked l /s"),
    (.odieLibrary(odie), "odieLibrary o"),
    (.visionFeaturePrint(.scene(.init(version: 4))), "scene 4"),
    (.visionFeaturePrint(.object(.init(version: 5, outputs: ["w"]))), "object 5 [\"w\"]"),
    (.audioFeaturePrint(.sound(.init(version: 6))), "sound 6"),
    (.soundPreprocessor(.vggish(.init())), "vggish"),
    (.mlProgram(program), "mlProgram CoreML8"),
    (.supportVectorRegressor(.init()), "supportVectorRegressor"),
    (.treeEnsembleRegressor(.init()), "treeEnsembleRegressor"),
    (.neuralNetworkRegressor(.init()), "neuralNetworkRegressor"),
    (.bayesianProbitRegressor(.init()), "bayesianProbitRegressor"),
    (.supportVectorClassifier(.init()), "supportVectorClassifier"),
    (.treeEnsembleClassifier(.init()), "treeEnsembleClassifier"),
    (.neuralNetworkClassifier(.init()), "neuralNetworkClassifier"),
    (.kNearestNeighborsClassifier(.init()), "kNearestNeighborsClassifier"),
    (.neuralNetwork(.init()), "neuralNetwork"),
    (.itemSimilarityRecommender(.init()), "itemSimilarityRecommender"),
    (.classConfidenceThresholding(.init()), "classConfidenceThresholding"),
    (.oneHotEncoder(.init()), "oneHotEncoder"),
    (.imputer(.init()), "imputer"),
    (.featureVectorizer(.init()), "featureVectorizer"),
    (.dictionaryVectorizer(.init()), "dictionaryVectorizer"),
    (.categoricalMapping(.init()), "categoricalMapping"),
    (.normalizer(.init()), "normalizer"),
    (.identity(.init()), "identity"),
    (.serialized(.init()), "serialized"),
]
for (kind, expected) in kinds { check(describe(kind) == expected, expected) }

let model = Model(kind: .scaler(scaler), inputs: [feature], outputs: [])
check(describe(model.kind) == "scaler [1.0] [2.0]" && model.inputs.map(\.name) == ["x"] && model.outputs.isEmpty,
      "model")
check(describe(.pipeline(.init(models: [model], names: ["m"]))) == "pipeline [\"m\"] 1", "nested model")

func loading(_ body: (URL) throws -> Void, _ label: String) {
    let missing = URL(fileURLWithPath: "/nonexistent/model.mlmodel")
    do {
        try body(missing)
        check(false, "\(label): missing file throws")
    } catch let error as CocoaError {
        check(error.code == .fileReadNoSuchFile, "\(label): missing file")
    } catch {
        check(false, "\(label): missing file gives Foundation's error, not \(error)")
    }
    // Any file that exists will do, since nothing is read.
    let present = URL(fileURLWithPath: CommandLine.arguments[0])
    do {
        try body(present)
        check(false, "\(label): unreadable model throws")
    } catch {
        check(!(error is CocoaError) && error.localizedDescription.contains("cannot read Core ML models yet"),
              "\(label): unreadable model")
    }
}
loading({ _ = try Model(contentsOf: $0) }, "model")
loading({ _ = try Package(url: $0) }, "package")

if failures == 0 { print("PASS: mlmodelspecification") }
exit(failures == 0 ? 0 : 1)
