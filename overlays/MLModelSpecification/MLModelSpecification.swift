// MLModelSpecification.framework (private), written for Darling: a Swift view of the Core ML model format
// (apple/coremltools, mlmodel/format), shaped by the names Xcode's MPSToolsUI imports and the SDK's .tbd. The
// initialisers and the meaning of the values are partly guesses. Darling has no parser: loading a model fails.

import Foundation

public struct PipelineConfiguration {
    public let models: [Model]
    public let names: [String]

    public init(models: [Model], names: [String]) {
        self.models = models
        self.names = names
    }
}

public struct PipelineClassifierConfiguration {
    public let models: [Model]
    public let names: [String]

    public init(models: [Model], names: [String]) {
        self.models = models
        self.names = names
    }
}

public struct PipelineRegressorConfiguration {
    public let models: [Model]
    public let names: [String]

    public init(models: [Model], names: [String]) {
        self.models = models
        self.names = names
    }
}

public struct LinearRegressorConfiguration {
    public enum PostEvaluationFunction {
        case identity, logit, probit
    }

    public let weights: [[Double]]
    public let offset: [Double]
    public let postEvaluationFunction: PostEvaluationFunction

    public init(weights: [[Double]], offset: [Double], postEvaluationFunction: PostEvaluationFunction) {
        self.weights = weights
        self.offset = offset
        self.postEvaluationFunction = postEvaluationFunction
    }
}

public struct LinearClassifierConfiguration {
    public enum PostEvaluationFunction {
        case logit, probit
    }

    public enum ClassLabels {
        case string([String])
        case int([Int])
    }

    public let weights: [[Double]]
    public let offset: [Double]
    public let classLabels: ClassLabels
    public let postEvaluationFunction: PostEvaluationFunction

    public init(weights: [[Double]], offset: [Double], classLabels: ClassLabels,
                postEvaluationFunction: PostEvaluationFunction) {
        self.weights = weights
        self.offset = offset
        self.classLabels = classLabels
        self.postEvaluationFunction = postEvaluationFunction
    }
}

public struct ScalerConfiguration {
    public let offset: [Double]
    public let scale: [Double]

    public init(offset: [Double], scale: [Double]) {
        self.offset = offset
        self.scale = scale
    }
}

public struct ArrayFeatureExtractorConfiguration {
    public let indices: [Int]

    public init(indices: [Int]) {
        self.indices = indices
    }
}

public struct NonMaximumSuppressorConfiguration {
    public let iouThreshold: Double
    public let confidenceThreshold: Double
    public let confidenceInputFeatureName: String
    public let coordinatesInputFeatureName: String
    public let iouThresholdInputFeatureName: String
    public let confidenceThresholdInputFeatureName: String
    public let confidenceOutputFeatureName: String
    public let coordinatesOutputFeatureName: String

    public init(iouThreshold: Double, confidenceThreshold: Double, confidenceInputFeatureName: String,
                coordinatesInputFeatureName: String, iouThresholdInputFeatureName: String,
                confidenceThresholdInputFeatureName: String, confidenceOutputFeatureName: String,
                coordinatesOutputFeatureName: String) {
        self.iouThreshold = iouThreshold
        self.confidenceThreshold = confidenceThreshold
        self.confidenceInputFeatureName = confidenceInputFeatureName
        self.coordinatesInputFeatureName = coordinatesInputFeatureName
        self.iouThresholdInputFeatureName = iouThresholdInputFeatureName
        self.confidenceThresholdInputFeatureName = confidenceThresholdInputFeatureName
        self.confidenceOutputFeatureName = confidenceOutputFeatureName
        self.coordinatesOutputFeatureName = coordinatesOutputFeatureName
    }
}

public struct WordTaggerConfiguration {
    public let language: String
    public let revision: Int
    public let tokensOutputFeatureName: String
    public let tokenTagsOutputFeatureName: String
    public let tokenLocationsOutputFeatureName: String
    public let tokenLengthsOutputFeatureName: String
    public let stringTags: [String]

    public init(language: String, revision: Int, tokensOutputFeatureName: String, tokenTagsOutputFeatureName: String,
                tokenLocationsOutputFeatureName: String, tokenLengthsOutputFeatureName: String,
                stringTags: [String]) {
        self.language = language
        self.revision = revision
        self.tokensOutputFeatureName = tokensOutputFeatureName
        self.tokenTagsOutputFeatureName = tokenTagsOutputFeatureName
        self.tokenLocationsOutputFeatureName = tokenLocationsOutputFeatureName
        self.tokenLengthsOutputFeatureName = tokenLengthsOutputFeatureName
        self.stringTags = stringTags
    }
}

public struct TextClassifierConfiguration {
    public let language: String
    public let stringClassLabels: [String]

    public init(language: String, stringClassLabels: [String]) {
        self.language = language
        self.stringClassLabels = stringClassLabels
    }
}

public struct GazetteerConfiguration {
    public let language: String
    public let stringClassLabels: [String]

    public init(language: String, stringClassLabels: [String]) {
        self.language = language
        self.stringClassLabels = stringClassLabels
    }
}

public struct WordEmbeddingConfiguration {
    public let language: String
    public let revision: Int

    public init(language: String, revision: Int) {
        self.language = language
        self.revision = revision
    }
}

public enum VisionFeaturePrintKind {
    public struct SceneParameters {
        public let version: Int

        public init(version: Int) {
            self.version = version
        }
    }

    public struct ObjectParameters {
        public let version: Int
        public let outputs: [String]

        public init(version: Int, outputs: [String]) {
            self.version = version
            self.outputs = outputs
        }
    }

    case scene(SceneParameters)
    case object(ObjectParameters)
}

public enum AudioFeaturePrintKind {
    public struct SoundParameters {
        public let version: Int

        public init(version: Int) {
            self.version = version
        }
    }

    case sound(SoundParameters)
}

public enum SoundAnalysisPreprocessorKind {
    public struct VGGishParameters {
        public init() {}
    }

    case vggish(VGGishParameters)
}

public struct CustomModelConfiguration {
    public let className: String

    public init(className: String) {
        self.className = className
    }
}

public struct LinkedModelConfiguration {
    public let fileName: String
    public let searchPath: String?

    public init(fileName: String, searchPath: String?) {
        self.fileName = fileName
        self.searchPath = searchPath
    }
}

public struct ODIELibrary {
    public let fileName: String

    public init(fileName: String) {
        self.fileName = fileName
    }
}

// Xcode imports no properties of these.
public struct BayesianProbitRegressorConfiguration { public init() {} }
public struct CategoricalMappingConfiguration { public init() {} }
public struct ClassConfidenceThresholding { public init() {} }
public struct DictionaryVectorizerConfiguration { public init() {} }
public struct FeatureVectorizerConfiguration { public init() {} }
public struct IdentityModelConfiguration { public init() {} }
public struct ImputerConfiguration { public init() {} }
public struct ItemSimilarityRecommenderConfiguration { public init() {} }
public struct NearestNeighborsConfiguration { public init() {} }
public struct NeuralNetwork { public init() {} }
public struct NeuralNetworkClassifier { public init() {} }
public struct NeuralNetworkRegressor { public init() {} }
public struct NormalizerConfiguration { public init() {} }
public struct OneHotEncoderConfiguration { public init() {} }
public struct SerializedModelConfiguration { public init() {} }
public struct SupportVectorClassifierConfiguration { public init() {} }
public struct SupportVectorRegressorConfiguration { public init() {} }
public struct TreeEnsembleClassifierConfiguration { public init() {} }
public struct TreeEnsembleRegressorConfiguration { public init() {} }

public enum ModelKind {
    case pipeline(PipelineConfiguration)
    case pipelineClassifier(PipelineClassifierConfiguration)
    case pipelineRegressor(PipelineRegressorConfiguration)
    case linearRegressor(LinearRegressorConfiguration)
    case supportVectorRegressor(SupportVectorRegressorConfiguration)
    case treeEnsembleRegressor(TreeEnsembleRegressorConfiguration)
    case neuralNetworkRegressor(NeuralNetworkRegressor)
    case bayesianProbitRegressor(BayesianProbitRegressorConfiguration)
    case linearClassifier(LinearClassifierConfiguration)
    case supportVectorClassifier(SupportVectorClassifierConfiguration)
    case treeEnsembleClassifier(TreeEnsembleClassifierConfiguration)
    case neuralNetworkClassifier(NeuralNetworkClassifier)
    case kNearestNeighborsClassifier(NearestNeighborsConfiguration)
    case neuralNetwork(NeuralNetwork)
    case itemSimilarityRecommender(ItemSimilarityRecommenderConfiguration)
    case mlProgram(MLProgram)
    case custom(CustomModelConfiguration)
    case linked(LinkedModelConfiguration)
    case classConfidenceThresholding(ClassConfidenceThresholding)
    case oneHotEncoder(OneHotEncoderConfiguration)
    case imputer(ImputerConfiguration)
    case featureVectorizer(FeatureVectorizerConfiguration)
    case dictionaryVectorizer(DictionaryVectorizerConfiguration)
    case scaler(ScalerConfiguration)
    case categoricalMapping(CategoricalMappingConfiguration)
    case normalizer(NormalizerConfiguration)
    case arrayFeatureExtractor(ArrayFeatureExtractorConfiguration)
    case nonMaximumSuppressor(NonMaximumSuppressorConfiguration)
    case identity(IdentityModelConfiguration)
    case textClassifier(TextClassifierConfiguration)
    case wordTagger(WordTaggerConfiguration)
    case visionFeaturePrint(VisionFeaturePrintKind)
    case soundPreprocessor(SoundAnalysisPreprocessorKind)
    case gazetteer(GazetteerConfiguration)
    case wordEmbedding(WordEmbeddingConfiguration)
    case audioFeaturePrint(AudioFeaturePrintKind)
    case serialized(SerializedModelConfiguration)
    case odieLibrary(ODIELibrary)
}

public struct Model {
    public let kind: ModelKind
    public let inputs: [FeatureDescription]
    public let outputs: [FeatureDescription]

    public init(kind: ModelKind, inputs: [FeatureDescription], outputs: [FeatureDescription]) {
        self.kind = kind
        self.inputs = inputs
        self.outputs = outputs
    }

    public init(contentsOf url: URL) throws {
        try refuseToRead(url)
    }
}

public struct Package {
    public let rootModelURL: URL
    public let weightsDirectory: URL

    public init(url: URL) throws {
        try refuseToRead(url)
    }
}

private struct UnreadableModel: LocalizedError {
    let url: URL
    var errorDescription: String? { "Darling cannot read Core ML models yet: \(url.path)" }
}

private func refuseToRead(_ url: URL) throws -> Never {
    // A missing file gives Foundation's own error.
    _ = try FileManager.default.attributesOfItem(atPath: url.path)
    throw UnreadableModel(url: url)
}
