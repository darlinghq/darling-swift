// CMFormatDescription's media type, audio properties and creation from an image buffer, as observed on
// macOS 26.7.3 (arm64). Marker: CM-FORMAT-DESCRIPTION-OVERLAY.
import CoreAudio
import CoreMedia
import CoreVideo
import Foundation

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

typealias MediaType = CMFormatDescription.MediaType
func text(_ rawValue: UInt32) -> String { String(describing: MediaType(rawValue: rawValue)) }

let types: [(MediaType, String)] = [
    (.video, "'vide'"), (.audio, "'soun'"), (.muxed, "'muxx'"), (.text, "'text'"), (.closedCaption, "'clcp'"),
    (.subtitle, "'sbtl'"), (.timeCode, "'tmcd'"), (.metadata, "'meta'"), (.taggedBufferGroup, "'tbgr'"),
]
for (type, name) in types { check(String(describing: type) == name, "media type \(name)") }
check(MediaType.video.rawValue == 0x76696465 && MediaType(rawValue: 0x76696465) == .video, "raw value")
check(Set([MediaType.video, .audio, .video]).count == 2, "equal media types hash alike")
check(text(0x72617720) == "'raw '" && text(0x7e7e7e7e) == "'~~~~'", "a space is printable")
check(text(5) == "0x00000005" && text(0x7f616161) == "0x7f616161" && text(0xDEADBEEF) == "0xdeadbeef", "a number otherwise")

do {
    var pcm = AudioStreamBasicDescription(
        mSampleRate: 48000, mFormatID: AudioFormatID(kAudioFormatLinearPCM), mFormatFlags: 12, mBytesPerPacket: 4,
        mFramesPerPacket: 1, mBytesPerFrame: 4, mChannelsPerFrame: 2, mBitsPerChannel: 16, mReserved: 0)
    var layout = AudioChannelLayout()
    layout.mChannelLayoutTag = kAudioChannelLayoutTag_UseChannelDescriptions
    layout.mNumberChannelDescriptions = 1
    layout.mChannelDescriptions.mChannelLabel = kAudioChannelLabel_Center
    let cookie: [UInt8] = [9, 8, 7]
    var plain: CMFormatDescription?, full: CMFormatDescription?
    check(CMAudioFormatDescriptionCreate(nil, &pcm, 0, nil, 0, nil, nil, &plain) == noErr
        && CMAudioFormatDescriptionCreate(nil, &pcm, MemoryLayout<AudioChannelLayout>.size, &layout, cookie.count,
                                          cookie, nil, &full) == noErr, "audio descriptions")
    if let plain = plain {
        check(plain.mediaType == .audio, "media type of audio")
        let format = plain.audioStreamBasicDescription
        check(format?.mSampleRate == 48000 && format?.mFormatID == pcm.mFormatID && format?.mChannelsPerFrame == 2,
              "stream description")
        check(plain.audioChannelLayout == nil && plain.magicCookie == nil, "no layout and no cookie")
    }
    let copies = (full?.audioChannelLayout, full?.magicCookie)
    full = nil
    check(copies.0?.tag == kAudioChannelLayoutTag_UseChannelDescriptions && copies.0?.channelDescriptions.count == 1
        && copies.0?.channelDescriptions.first?.mChannelLabel == kAudioChannelLabel_Center,
          "the layout outlives the description")
    check(copies.1 == Data(cookie), "the cookie outlives the description")

    var image: CVPixelBuffer?
    CVPixelBufferCreate(nil, 16, 8, kCVPixelFormatType_32BGRA, nil, &image)
    let video = try CMFormatDescription(imageBuffer: image!)
    check(video.mediaType == .video && video.mediaSubType.rawValue == kCVPixelFormatType_32BGRA
        && video.dimensions.width == 16 && video.dimensions.height == 8, "description of an image buffer")
    check(video.audioStreamBasicDescription == nil && video.audioChannelLayout == nil && video.magicCookie == nil,
          "video has no audio properties")
} catch {
    check(false, "no error expected: \(error)")
}
print("CM-FORMAT-DESCRIPTION-OVERLAY", failures == 0 ? "PASS" : "FAIL (\(failures))")
exit(failures == 0 ? 0 : 1)
