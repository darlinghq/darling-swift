// CMSampleBuffer's initializers, data readiness, sample attachments and audio data, written for Darling from Apple's
// public documentation over the C functions of CMSampleBuffer.h. Not Apple code.

@_exported import CoreMedia // Clang module
import CoreAudio
import Foundation

@available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
extension CMSampleBuffer {
  public struct Flags: OptionSet {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }

    public static let audioBufferListAssure16ByteAlignment =
      Flags(rawValue: UInt32(kCMSampleBufferFlag_AudioBufferList_Assure16ByteAlignment))
  }

  public enum DataReadiness: Hashable, Sendable {
    case notReady
    case ready
    case failed(OSStatus)
  }

  public var numSamples: Int {
    return CMSampleBufferGetNumSamples(self)
  }

  public var dataReadiness: DataReadiness {
    var status = noErr
    if CMSampleBufferHasDataFailed(self, statusOut: &status) { return .failed(status) }
    return CMSampleBufferDataIsReady(self) ? .ready : .notReady
  }

  public func setDataReadiness(_ newValue: DataReadiness) throws {
    switch newValue {
    // No CoreMedia function takes readiness back. macOS traps as well (black-box, macOS 26.7.3).
    case .notReady: preconditionFailure("A sample buffer cannot be made not ready")
    case .ready: try check(CMSampleBufferSetDataReady(self))
    case .failed(let status): try check(CMSampleBufferSetDataFailed(self, status: status))
    }
  }

  public func setDataBuffer(fromAudioBufferList bufferList: UnsafePointer<AudioBufferList>,
                            blockBufferMemoryAllocator: CFAllocator? = kCFAllocatorDefault,
                            flags: Flags = []) throws {
    try check(CMSampleBufferSetDataBufferFromAudioBufferList(
      self, blockBufferAllocator: kCFAllocatorDefault, blockBufferMemoryAllocator: blockBufferMemoryAllocator,
      flags: flags.rawValue, bufferList: bufferList))
  }

  public func copyPCMData(fromRange range: Range<Int>, into bufferList: UnsafeMutablePointer<AudioBufferList>) throws {
    try check(CMSampleBufferCopyPCMDataIntoAudioBufferList(
      self, at: Int32(range.lowerBound), frameCount: Int32(range.count), into: bufferList))
  }

  /// Calls `body` with the audio data; the list and its data are valid only during the call.
  public func withAudioBufferList<R>(
    blockBufferMemoryAllocator: CFAllocator? = kCFAllocatorDefault, flags: Flags = [],
    body: (UnsafeMutableAudioBufferListPointer, CMBlockBuffer) throws -> R
  ) throws -> R {
    var size = 0
    try check(CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(
      self, bufferListSizeNeededOut: &size, bufferListOut: nil, bufferListSize: 0, blockBufferAllocator: nil,
      blockBufferMemoryAllocator: nil, flags: 0, blockBufferOut: nil))
    let memory = UnsafeMutableRawPointer.allocate(byteCount: size, alignment: MemoryLayout<AudioBufferList>.alignment)
    defer { memory.deallocate() }
    let bufferList = memory.assumingMemoryBound(to: AudioBufferList.self)
    var blockBuffer: CMBlockBuffer?
    try check(CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(
      self, bufferListSizeNeededOut: nil, bufferListOut: bufferList, bufferListSize: size,
      blockBufferAllocator: kCFAllocatorDefault, blockBufferMemoryAllocator: blockBufferMemoryAllocator,
      flags: flags.rawValue, blockBufferOut: &blockBuffer))
    return try body(UnsafeMutableAudioBufferListPointer(bufferList), blockBuffer!)
  }
}

@available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
extension CMSampleBuffer {
  /// The attachments of one sample, read from the sample buffer and written to it each time.
  public struct PerSampleAttachmentsDictionary: Sequence {
    public struct Key: RawRepresentable, Hashable, @unchecked Sendable {
      public let rawValue: CFString
      public init(rawValue: CFString) { self.rawValue = rawValue }

      public static let notSync = Key(rawValue: kCMSampleAttachmentKey_NotSync)
      public static let partialSync = Key(rawValue: kCMSampleAttachmentKey_PartialSync)
      public static let hasRedundantCoding = Key(rawValue: kCMSampleAttachmentKey_HasRedundantCoding)
      public static let isDependedOnByOthers = Key(rawValue: kCMSampleAttachmentKey_IsDependedOnByOthers)
      public static let dependsOnOthers = Key(rawValue: kCMSampleAttachmentKey_DependsOnOthers)
      public static let earlierDisplayTimesAllowed = Key(rawValue: kCMSampleAttachmentKey_EarlierDisplayTimesAllowed)
      public static let displayImmediately = Key(rawValue: kCMSampleAttachmentKey_DisplayImmediately)
      public static let doNotDisplay = Key(rawValue: kCMSampleAttachmentKey_DoNotDisplay)
      public static let hevcTemporalLevelInfo = Key(rawValue: kCMSampleAttachmentKey_HEVCTemporalLevelInfo)
      public static let hevcTemporalSubLayerAccess = Key(rawValue: kCMSampleAttachmentKey_HEVCTemporalSubLayerAccess)
      public static let hevcStepwiseTemporalSubLayerAccess =
        Key(rawValue: kCMSampleAttachmentKey_HEVCStepwiseTemporalSubLayerAccess)
      public static let hevcSyncSampleNALUnitType = Key(rawValue: kCMSampleAttachmentKey_HEVCSyncSampleNALUnitType)
      public static let audioIndependentSampleDecoderRefreshCount =
        Key(rawValue: kCMSampleAttachmentKey_AudioIndependentSampleDecoderRefreshCount)
    }

    public struct Iterator: IteratorProtocol {
      var entries: Array<(key: Key, value: Any)>.Iterator

      public mutating func next() -> (key: Key, value: Any)? {
        return entries.next()
      }
    }

    let owner: CMSampleBuffer
    let sample: Int

    func dictionary(createIfNecessary: Bool) -> NSMutableDictionary? {
      guard let array = CMSampleBufferGetSampleAttachmentsArray(owner, createIfNecessary) else { return nil }
      return ((array as NSArray)[sample] as! NSMutableDictionary)
    }

    public subscript(key: Key) -> Any? {
      get { return dictionary(createIfNecessary: false)?[key.rawValue] }
      set { dictionary(createIfNecessary: true)![key.rawValue] = newValue }
    }

    public func makeIterator() -> Iterator {
      let entries = dictionary(createIfNecessary: false)?.map { (key: Key(rawValue: $0.key as! CFString), value: $0.value) }
      return Iterator(entries: (entries ?? []).makeIterator())
    }
  }

  /// The attachments of each sample.
  public struct SampleAttachmentsArray: Collection {
    let owner: CMSampleBuffer

    public var startIndex: Int { return 0 }
    public var endIndex: Int { return owner.numSamples }
    public func index(after i: Int) -> Int { return i + 1 }

    // QUIRK: assigning the attachments of another sample, or of all samples, has no effect; only setting a key
    // does. Not documented. Evidence: black-box observation on macOS 26.7.3 (tier 2).
    // Test: overlays/tests/coremedia_sample_buffer.swift ("assigning attachments has no effect").
    public subscript(position: Int) -> PerSampleAttachmentsDictionary {
      get { return PerSampleAttachmentsDictionary(owner: owner, sample: position) }
      set {}
    }
  }

  public var sampleAttachments: SampleAttachmentsArray {
    get { return SampleAttachmentsArray(owner: self) }
    set {} // the quirk of the subscript of SampleAttachmentsArray
  }
}

public protocol _CMSampleBufferInitTrampoline: _CMInitTrampoline where T == CMSampleBuffer {}

@available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
extension _CMSampleBufferInitTrampoline {
  public init(dataBuffer: CMBlockBuffer?, dataReady: Bool, formatDescription: CMFormatDescription?, numSamples: Int,
              sampleTimings: [CMSampleTimingInfo], sampleSizes: [Int],
              makeDataReadyHandler: @escaping (CMSampleBuffer) -> OSStatus) throws {
    var buffer: CMSampleBuffer?
    try check(CMSampleBufferCreateWithMakeDataReadyHandler(
      kCFAllocatorDefault, dataBuffer, dataReady, formatDescription, numSamples, sampleTimings.count, sampleTimings,
      sampleSizes.count, sampleSizes, &buffer, { makeDataReadyHandler($0!) }))
    self.init(referencing: buffer!)
  }

  public init(dataBuffer: CMBlockBuffer?, formatDescription: CMFormatDescription?, numSamples: Int,
              sampleTimings: [CMSampleTimingInfo], sampleSizes: [Int]) throws {
    var buffer: CMSampleBuffer?
    try check(CMSampleBufferCreateReady(
      kCFAllocatorDefault, dataBuffer, formatDescription, numSamples, sampleTimings.count, sampleTimings,
      sampleSizes.count, sampleSizes, &buffer))
    self.init(referencing: buffer!)
  }

  public init(imageBuffer: CVImageBuffer, formatDescription: CMFormatDescription,
              sampleTiming: CMSampleTimingInfo) throws {
    var buffer: CMSampleBuffer?
    var sampleTiming = sampleTiming
    try check(CMSampleBufferCreateReadyWithImageBuffer(kCFAllocatorDefault, imageBuffer, formatDescription,
                                                       &sampleTiming, &buffer))
    self.init(referencing: buffer!)
  }

  public init(copying original: CMSampleBuffer, withNewTiming newTiming: [CMSampleTimingInfo]) throws {
    var buffer: CMSampleBuffer?
    try check(CMSampleBufferCreateCopyWithNewTiming(
      allocator: kCFAllocatorDefault, sampleBuffer: original, sampleTimingEntryCount: newTiming.count,
      sampleTimingArray: newTiming, sampleBufferOut: &buffer))
    self.init(referencing: buffer!)
  }

  public init(copying original: CMSampleBuffer, forRange range: Range<Int>) throws {
    var buffer: CMSampleBuffer?
    try check(CMSampleBufferCopySampleBufferForRange(
      allocator: kCFAllocatorDefault, sampleBuffer: original,
      sampleRange: CFRange(location: range.lowerBound, length: range.count), sampleBufferOut: &buffer))
    self.init(referencing: buffer!)
  }
}

extension CMSampleBuffer: _CMSampleBufferInitTrampoline {
  public typealias T = CMSampleBuffer
}

extension _CMInitTrampoline where Self == CMSampleBuffer {
  public init(referencing buffer: CMSampleBuffer) {
    self = buffer
  }
}
