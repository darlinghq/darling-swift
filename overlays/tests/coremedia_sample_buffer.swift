// CMSampleBuffer's initializers, data readiness, sample attachments and PCM data, as observed on
// macOS 26.7.3 (arm64). Marker: CM-SAMPLE-BUFFER-OVERLAY.
import CoreAudio
import CoreMedia
import CoreVideo
import Darwin
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func expectError<T>(_ status: Int, _ label: String, _ body: () throws -> T) {
    do {
        _ = try body()
        check(false, "\(label): no error")
    } catch {
        let error = error as NSError
        check(error.domain == NSOSStatusErrorDomain && error.code == status, "\(label): \(error.domain) \(error.code)")
    }
}

var pcm = AudioStreamBasicDescription(
    mSampleRate: 48000, mFormatID: AudioFormatID(kAudioFormatLinearPCM), mFormatFlags: 12, mBytesPerPacket: 4,
    mFramesPerPacket: 1, mBytesPerFrame: 4, mChannelsPerFrame: 2, mBitsPerChannel: 16, mReserved: 0)
var audio: CMFormatDescription?
CMAudioFormatDescriptionCreate(nil, &pcm, 0, nil, 0, nil, nil, &audio)

func timing(_ value: Int64) -> CMSampleTimingInfo {
    CMSampleTimingInfo(duration: CMTime(value: 1, timescale: 48000),
                       presentationTimeStamp: CMTime(value: value, timescale: 48000), decodeTimeStamp: kCMTimeInvalid)
}

/// Four stereo frames, whose data becomes available through `load`.
func frames(_ data: CMBlockBuffer? = nil, load: @escaping (CMSampleBuffer) -> OSStatus = { _ in noErr }) throws -> CMSampleBuffer {
    try CMSampleBuffer(dataBuffer: data, dataReady: false, formatDescription: audio, numSamples: 4,
                       sampleTimings: [timing(5)], sampleSizes: [4], makeDataReadyHandler: load)
}

func attachments(_ buffer: CMSampleBuffer) -> [NSDictionary]? {
    CMSampleBufferGetSampleAttachmentsArray(buffer, false) as? [NSDictionary]
}

let samples: [Int16] = [1, 2, 3, 4, 5, 6, 7, 8]
do {
    // Initializers
    let data = try CMBlockBuffer(length: 16, flags: .assureMemoryNow)
    try samples.withUnsafeBytes { try data.replaceDataBytes(with: $0) }
    let ready = try CMSampleBuffer(dataBuffer: data, formatDescription: audio, numSamples: 4,
                                   sampleTimings: [timing(5)], sampleSizes: [4])
    check(ready.dataBuffer === data && ready.numSamples == 4 && ready.dataReadiness == .ready, "ready sample buffer")
    check(ready.presentationTimeStamp.value == 5, "timing")
    let invalidCount = Int(kCMSampleBufferError_InvalidEntryCount)
    expectError(invalidCount, "two timings for four samples") {
        try CMSampleBuffer(dataBuffer: data, formatDescription: audio, numSamples: 4,
                           sampleTimings: [timing(0), timing(1)], sampleSizes: [4])
    }
    expectError(invalidCount, "two sizes for four samples") {
        try CMSampleBuffer(dataBuffer: data, formatDescription: audio, numSamples: 4, sampleTimings: [timing(0)],
                           sampleSizes: [4, 4])
    }
    let copy = try CMSampleBuffer(copying: ready, withNewTiming: [timing(9)])
    check(copy.presentationTimeStamp.value == 9 && ready.presentationTimeStamp.value == 5, "copy with new timing")
    check(copy.dataBuffer === data && copy.numSamples == 4 && copy.dataReadiness == .ready, "a copy has the same data")
    expectError(invalidCount, "copy with two timings for four samples") {
        try CMSampleBuffer(copying: ready, withNewTiming: [timing(0), timing(1)])
    }
    // A range of samples
    let middle = try CMSampleBuffer(copying: ready, forRange: 1..<3)
    check(middle.numSamples == 2 && middle.presentationTimeStamp.value == 6, "count and timing of a range")
    var bytes = [Int16](repeating: 0, count: 4)
    try bytes.withUnsafeMutableBytes { try middle.dataBuffer!.copyDataBytes(to: $0) }
    check(middle.dataBuffer!.dataLength == 8 && bytes == [3, 4, 5, 6], "bytes of a range")
    let outOfRange = Int(kCMSampleBufferError_SampleIndexOutOfRange)
    expectError(outOfRange, "a range past the end") { try CMSampleBuffer(copying: ready, forRange: 3..<5) }
    expectError(outOfRange, "an empty range") { try CMSampleBuffer(copying: ready, forRange: 1..<1) }
    check(dlsym(UnsafeMutableRawPointer(bitPattern: -2),
                "$s9CoreMedia29_CMSampleBufferInitTrampolinePAAE7copying8forRangexSo0cD3Refa_SnySiGtKcfC") != nil,
          "the initializer's symbol")
    var image: CVPixelBuffer?
    CVPixelBufferCreate(nil, 16, 8, kCVPixelFormatType_32BGRA, nil, &image)
    var video: CMFormatDescription?
    CMVideoFormatDescriptionCreateForImageBuffer(nil, image!, &video)
    let picture = try CMSampleBuffer(imageBuffer: image!, formatDescription: video!, sampleTiming: timing(7))
    check(picture.imageBuffer === image && picture.numSamples == 1 && picture.presentationTimeStamp.value == 7
        && picture.dataReadiness == .ready, "sample buffer of an image")

    // Data readiness
    var calls: [CMSampleBuffer] = []
    let pending = try frames(data) { calls.append($0); return calls.count == 1 ? -5 : noErr }
    check(pending.dataReadiness == .notReady && calls.isEmpty, "not ready until the handler runs")
    check(CMSampleBufferMakeDataReady(pending) == -5 && pending.dataReadiness == .notReady, "the handler's error")
    check(CMSampleBufferMakeDataReady(pending) == noErr && pending.dataReadiness == .ready, "the handler makes it ready")
    check(calls.count == 2 && calls.allSatisfy { $0 === pending }, "the handler gets the sample buffer")
    calls = []
    try pending.setDataReadiness(.ready)
    expectError(Int(kCMSampleBufferError_AlreadyHasDataBuffer), "ready data cannot fail") { try pending.setDataReadiness(.failed(-3)) }

    let failed = try frames()
    try failed.setDataReadiness(.failed(-3))
    check(failed.dataReadiness == .failed(-3) && failed.dataReadiness != .failed(-4), "failed with a status")
    expectError(-3, "failed data cannot become ready") { try failed.setDataReadiness(.ready) }
    expectError(Int(kCMSampleBufferError_DataFailed), "data fails once") { try failed.setDataReadiness(.failed(-4)) }
    let marked = try frames()
    try marked.setDataReadiness(.ready)
    check(marked.dataReadiness == .ready, "marked as ready")

    // Sample attachments
    let list = ready.sampleAttachments
    check(list.count == 4 && list.startIndex == 0 && list.endIndex == 4, "attachments of each sample")
    check(list[1][.notSync] == nil && Array(list[1]).isEmpty && attachments(ready) == nil, "reading creates no attachments")
    ready.sampleAttachments[1][.notSync] = true
    ready.sampleAttachments[1][.dependsOnOthers] = "x"
    check(attachments(ready) == [[:], ["NotSync": true, "DependsOnOthers": "x"], [:], [:]], "setting changes the sample buffer")
    check(list[1][.notSync] as? Bool == true && ready.sampleAttachments[0][.notSync] == nil, "reading them back")
    let pairs = list[1].map { "\($0.key.rawValue)=\($0.value)" }.sorted()
    check(pairs == ["DependsOnOthers=x", "NotSync=1"], "iterating over the attachments of a sample")
    ready.sampleAttachments[3] = ready.sampleAttachments[1]
    let other = try frames()
    other.sampleAttachments = ready.sampleAttachments
    check(attachments(ready)?[3] == [:] && attachments(other) == nil, "assigning attachments has no effect")
    ready.sampleAttachments[1][.notSync] = nil
    check(attachments(ready)?[1] == ["DependsOnOthers": "x"], "removing an attachment")
    let keys: [CMSampleBuffer.PerSampleAttachmentsDictionary.Key] = [
        .notSync, .partialSync, .hasRedundantCoding, .isDependedOnByOthers, .dependsOnOthers, .earlierDisplayTimesAllowed,
        .displayImmediately, .doNotDisplay, .hevcTemporalLevelInfo, .hevcTemporalSubLayerAccess,
        .hevcStepwiseTemporalSubLayerAccess, .hevcSyncSampleNALUnitType, .audioIndependentSampleDecoderRefreshCount,
    ]
    check(Set(keys).count == 13 && keys[0].rawValue as String == kCMSampleAttachmentKey_NotSync as String
        && keys[12].rawValue as String == kCMSampleAttachmentKey_AudioIndependentSampleDecoderRefreshCount as String, "keys")

    // PCM data
    let memory = UnsafeMutableRawBufferPointer.allocate(byteCount: 16, alignment: 16)
    defer { memory.deallocate() }
    func bufferList(_ byteCount: Int) -> AudioBufferList {
        AudioBufferList(mNumberBuffers: 1, mBuffers: AudioBuffer(mNumberChannels: 2, mDataByteSize: UInt32(byteCount),
                                                                 mData: memory.baseAddress))
    }
    memory.copyBytes(from: samples.withUnsafeBytes { Array($0) })
    let recorded = try frames()
    var input = bufferList(16)
    check(CMSampleBuffer.Flags.audioBufferListAssure16ByteAlignment.rawValue == 1, "flag value")
    try recorded.setDataBuffer(fromAudioBufferList: &input, flags: .audioBufferListAssure16ByteAlignment)
    check(recorded.dataReadiness == .ready && recorded.dataBuffer?.dataLength == 16, "data from an audio buffer list")
    expectError(Int(kCMSampleBufferError_AlreadyHasDataBuffer), "data is set once") {
        try recorded.setDataBuffer(fromAudioBufferList: &input)
    }
    memory.initializeMemory(as: UInt8.self, repeating: 0)
    var output = bufferList(8)
    try recorded.copyPCMData(fromRange: 1..<3, into: &output)
    check(Array(memory.bindMemory(to: Int16.self)) == [3, 4, 5, 6, 0, 0, 0, 0], "frames copied from a range")
    expectError(Int(kCMSampleBufferError_SampleIndexOutOfRange), "frames past the end") {
        try recorded.copyPCMData(fromRange: 3..<5, into: &output)
    }
    expectError(Int(kCMBlockBufferBadOffsetParameterErr), "frames before the start") {
        try recorded.copyPCMData(fromRange: -1..<1, into: &output)
    }
    expectError(Int(kCMSampleBufferError_RequiredParameterMissing), "no frames") {
        try recorded.copyPCMData(fromRange: 1..<1, into: &output)
    }
    expectError(Int(kCMSampleBufferError_InvalidMediaTypeForOperation), "frames of an image") {
        try picture.copyPCMData(fromRange: 0..<1, into: &output)
    }

    // Audio buffer lists
    func values(_ buffer: AudioBuffer) -> [Int16] { Array(UnsafeMutableBufferPointer(buffer)) }
    let whole = try ready.withAudioBufferList { list, block in
        check(block === data && list.count == 1 && list[0].mNumberChannels == 2, "one buffer, which is the data itself")
        return values(list[0])
    }
    check(whole == samples, "samples of the audio buffer list")
    var planarFormat = pcm, planar: CMFormatDescription?
    planarFormat.mFormatFlags |= kAudioFormatFlagIsNonInterleaved
    planarFormat.mBytesPerPacket = 2
    planarFormat.mBytesPerFrame = 2
    CMAudioFormatDescriptionCreate(nil, &planarFormat, 0, nil, 0, nil, nil, &planar)
    let channels = try CMSampleBuffer(dataBuffer: data, formatDescription: planar, numSamples: 4,
                                      sampleTimings: [timing(5)], sampleSizes: [2])
    try channels.withAudioBufferList(flags: .audioBufferListAssure16ByteAlignment) { list, block in
        check(list.map(values) == [[1, 2, 3, 4], [5, 6, 7, 8]] && list.allSatisfy { $0.mNumberChannels == 1 },
              "a buffer for each channel")
        check(list.allSatisfy { Int(bitPattern: $0.mData) % 16 == 0 } && block !== data && block.dataLength == 16,
              "aligned buffers")
    }
    expectError(-7, "the error of the closure") {
        try ready.withAudioBufferList { _, _ in throw NSError(domain: NSOSStatusErrorDomain, code: -7) }
    }
    expectError(Int(kCMSampleBufferError_BufferNotReady), "list of data that is not ready") {
        try frames(data).withAudioBufferList { _, _ in check(false, "called without data") }
    }
    expectError(Int(kCMFormatDescriptionError_InvalidParameter), "list of an image") {
        try picture.withAudioBufferList { _, _ in check(false, "called for an image") }
    }
} catch {
    check(false, "no error expected: \(error)")
}
print("CM-SAMPLE-BUFFER-OVERLAY", failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
