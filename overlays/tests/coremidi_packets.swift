// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

// CoreMIDI overlay known-answer checks: MIDIPacketList and MIDIEventList built with the Builders, then iterated, indexed
// and mutated through the Unsafe*Pointer types. Marker: SWIFTOVL-COREMIDI-8C42.
import CoreMIDI
import Darwin

var failures = 0
func check(_ condition: Bool, _ label: String) {
  print(condition ? "ok:" : "FAIL:", label)
  if !condition { failures += 1 }
}

// Layout: pack(4) structs.
check(MemoryLayout<MIDIPacket>.size == 268 && MemoryLayout<MIDIPacket>.alignment == 4, "MIDIPacket layout")
check(MemoryLayout<MIDIPacketList>.offset(of: \.packet) == 4, "MIDIPacketList.packet offset")
check(MemoryLayout<MIDIEventPacket>.size == 268 && MemoryLayout<MIDIEventPacket>.offset(of: \.words) == 12, "MIDIEventPacket layout")
check(MemoryLayout<MIDIEventList>.offset(of: \.packet) == 8, "MIDIEventList.packet offset")
check(MIDIProtocolID._1_0.rawValue == 1 && MIDIProtocolID._2_0.rawValue == 2, "MIDIProtocolID values")

// MIDIPacketNext rounds packet ends up to 4 bytes on ARM only.
#if arch(arm64) || arch(arm)
let expectedSize = 48, expectedSecond = 20, expectedThird = 32, expectedTightSize = 20
let expectedTrapSignal = SIGTRAP
#else
let expectedSize = 43, expectedSecond = 17, expectedThird = 28, expectedTightSize = 17
let expectedTrapSignal = SIGILL   // a Swift trap is ud2 on x86_64
#endif

// MIDIPacket.Builder
let single = MIDIPacket.Builder(maximumNumberMIDIBytes: 8)
single.timeStamp = 99
single.append(0x90, 0x3C)
single.append(0x7F)
check(single.capacity == 8 && single.count == 3 && single.timeStamp == 99, "MIDIPacket.Builder count and time")
single.withUnsafePointer { p in
  check(Array(p.sequence()) == [0x90, 0x3C, 0x7F] && p.sequence().count == 3, "packet sequence")
  check(Array(p.bytes()) == [0x90, 0x3C, 0x7F] && p.bytes()[1] == 0x3C && p.bytes().count == 3, "packet bytes collection")
}
single.withUnsafeMutableMIDIPacketPointer { p in
  check(p.count == 3 && p.timeStamp == 99 && p[0] == 0x90, "mutable packet pointer reads")
  p[0] = 0x80
  p.timeStamp = 100
  check(Array(p) == [0x80, 0x3C, 0x7F] && p.map { Int($0) } == [0x80, 0x3C, 0x7F], "mutable packet pointer writes")
  p.count = 2
  check(Array(p) == [0x80, 0x3C] && p.endIndex == 2, "mutable packet pointer count setter")
}
single.withUnsafePointer { p in check(p.pointee.length == 2 && p.pointee.timeStamp == 100, "writes land in the C struct") }

// MIDIPacketList: three packets of 3, 1 and 5 bytes
let builder = MIDIPacketList.Builder(byteSize: 1024)
check(builder.count == 0, "empty list")
let listBase = builder.withUnsafePointer { UnsafeRawPointer($0) }
check(builder.withUnsafePointer { MIDIPacketList.sizeInBytes(pktList: $0) } == 4, "empty list sizeInBytes is the header")
let first = builder.append(timestamp: 10, data: [0x90, 0x40, 0x7F])
let second = builder.append(timestamp: 20, data: [0xF8])
let third = builder.append(timestamp: 30, data: [0xF0, 1, 2, 3, 0xF7])
check(first != nil && second != nil && third != nil && builder.count == 3, "three packets appended")
builder.withUnsafePointer { list in
  check(list.pointee.numPackets == 3, "numPackets")
  let seq = list.unsafeSequence()
  check(seq.count == 3, "sequence count")
  var stamps: [UInt64] = [], lengths: [Int] = [], bytes: [[UInt8]] = []
  for packet in seq {
    stamps.append(packet.pointee.timeStamp)
    lengths.append(Int(packet.pointee.length))
    bytes.append(Array(packet.sequence()))
  }
  check(stamps == [10, 20, 30], "timestamps \(stamps)")
  check(lengths == [3, 1, 5], "lengths \(lengths)")
  check(bytes == [[0x90, 0x40, 0x7F], [0xF8], [0xF0, 1, 2, 3, 0xF7]], "bytes \(bytes)")
  // ARM (Mac probe X122): 4 header + (10 + 3 -> 16) + (10 + 1 -> 12) + (10 + 5 -> 16) = 48; Intel: 4 + 13 + 11 + 15 = 43
  check(MIDIPacketList.sizeInBytes(pktList: list) == expectedSize, "sizeInBytes \(MIDIPacketList.sizeInBytes(pktList: list))")
  let raw = UnsafeRawPointer(list)
  check(UnsafeRawPointer(second!) - raw == expectedSecond && UnsafeRawPointer(third!) - raw == expectedThird, "4-byte aligned packet stepping")
  check(UnsafeRawPointer(first!) - raw == 4, "first packet offset")
}
builder.withUnsafeMutableMIDIPacketListPointer { view in
  check(view.count == 3 && view.listSizeInBytes == 1024, "list pointer count; listSizeInBytes is the capacity (probe X125)")
  check(builder.withUnsafePointer { MIDIPacketList.sizeInBytes(pktList: $0) } == expectedSize, "used size")
  check(view.lastPacket.map { Int($0.pointee.length) } == 5, "lastPacket")
  var n = 0
  for packet in view { n += Int(packet.pointee.length) }
  check(n == 9, "list pointer iteration")
  view.lastPacket!.pointee.timeStamp = 31
  check(view.map { $0.pointee.timeStamp } == [10, 20, 31], "mutate last packet time")
  let packetView = UnsafeMutableMIDIPacketPointer(view.lastPacket!)
  packetView[4] = 0xF6
  check(Array(packetView) == [0xF0, 1, 2, 3, 0xF6], "mutate through the packet pointer")
  view.clear()
  check(view.count == 0 && view.listSizeInBytes == 1024, "clear")
  check(view.lastPacket.map { UnsafeRawPointer($0) - listBase } == 4, "lastPacket of an empty list is the first slot")
}
// A list with room for one packet only: header 4 + 10 + 3 = 17 bytes (the Builder refuses sizes below 512)
let tightRaw = UnsafeMutableRawPointer.allocate(byteCount: 512, alignment: 8)
tightRaw.initializeMemory(as: UInt8.self, repeating: 0, count: 512)
var tight = UnsafeMutableMIDIPacketListPointer(tightRaw.assumingMemoryBound(to: MIDIPacketList.self), byteSize: 17)
check(tight.append(timestamp: 1, data: [1, 2, 3]) != nil, "fits exactly")
check(tight.append(timestamp: 2, data: [4]) == nil && tight.count == 1 && tight.listSizeInBytes == 17, "no room: nil, list unchanged")
check(MIDIPacketList.sizeInBytes(pktList: tightRaw.assumingMemoryBound(to: MIDIPacketList.self)) == expectedTightSize, "tight used size")
tight.clear()
check(tight.count == 0 && tight.append(timestamp: 3, data: [9]) != nil, "append after clear")
tightRaw.deallocate()

// Equal timestamps extend the previous packet; the pointer init zeroes numPackets of a garbage buffer (Mac probe X125).
let merging = MIDIPacketList.Builder(byteSize: 1024)
let m1 = merging.append(timestamp: 100, data: [1, 2, 3])
let m2 = merging.append(timestamp: 100, data: [4, 5, 6])
let m3 = merging.append(timestamp: 200, data: [7, 8, 9])
check(m1 != nil && m1 == m2 && m3 != nil && m3 != m1 && merging.count == 2, "equal timestamps merge into one packet")
merging.withUnsafePointer { list in
  let packets = Array(list.unsafeSequence())
  check(packets.map { Int($0.pointee.length) } == [6, 3] && Array(packets[0].sequence()) == [1, 2, 3, 4, 5, 6], "merged packet bytes")
  check(packets.map { UnsafeRawPointer($0) - UnsafeRawPointer(list) } == [4, 20], "merged packet offsets")
  check(MIDIPacketList.sizeInBytes(pktList: list) == (expectedTightSize == 20 ? 36 : 33), "merged used size")
}
let garbage = UnsafeMutableRawPointer.allocate(byteCount: 512, alignment: 8)
garbage.initializeMemory(as: UInt8.self, repeating: 0xAA, count: 512)
var garbageView = UnsafeMutableMIDIPacketListPointer(garbage.assumingMemoryBound(to: MIDIPacketList.self), byteSize: 512)
check(garbageView.count == 0 && garbage.load(as: UInt32.self) == 0, "init zeroes numPackets")
check(garbage.load(fromByteOffset: 4, as: UInt8.self) == 0xAA, "init writes only numPackets")
check(garbageView.append(timestamp: 1, data: [1]) != nil && garbageView.count == 1, "append after a garbage init")
garbage.deallocate()
check(MIDIPacketList.Builder(byteSize: 65537).append(timestamp: 1, data: [1, 2, 3]) != nil, "no upper limit on byteSize")
check(MIDIEventList.Builder(inProtocol: ._2_0, wordSize: 16385).append(timestamp: 1, words: [1, 2]) != nil, "no upper limit on wordSize")
check(MIDIPacketList.Builder(byteSize: 272).append(timestamp: 1, data: [1, 2, 3]) != nil, "byteSize 272 is accepted")
check(UnsafeMutableMIDIPacketListPointer(nil, byteSize: 8) == nil, "nil list pointer")

// MIDIEventPacket.Builder
let eventBuilder = MIDIEventPacket.Builder(maximumNumberMIDIWords: 4)
eventBuilder.timeStamp = 7
eventBuilder.append(0x2090_3C7F)
eventBuilder.append(0x4090_0000, 0xFFFF_0000)
check(eventBuilder.capacity == 4 && eventBuilder.count == 3 && eventBuilder.timeStamp == 7, "MIDIEventPacket.Builder")
eventBuilder.withUnsafePointer { p in
  check(Array(p.sequence()) == [0x2090_3C7F, 0x4090_0000, 0xFFFF_0000] && p.sequence().count == 3, "event words sequence")
  check(p.words()[2] == 0xFFFF_0000 && p.words().count == 3 && Array(p.words().reversed()).first == 0xFFFF_0000, "event words collection")
}
eventBuilder.withUnsafeMutableMIDIEventPacketPointer { p in
  p[1] = 0x1234
  p.timeStamp = 8
  check(p.count == 3 && Array(p) == [0x2090_3C7F, 0x1234, 0xFFFF_0000] && p.timeStamp == 8, "mutable event packet pointer")
  p.count = 1
  check(Array(p) == [0x2090_3C7F], "event packet count setter")
}

// MIDIEventList: packets of 2 and 4 words (Mac probe X122: offsets [8, 28], size 56, empty size 8)
let events = MIDIEventList.Builder(inProtocol: ._2_0, wordSize: 256)
let eventBase = events.withUnsafePointer { UnsafeRawPointer($0) }
check(events.withUnsafePointer { MIDIEventList.sizeInBytes(pktList: $0) } == 8, "empty event list sizeInBytes is the header")
let e1 = events.append(timestamp: 500, words: [0x4090_3C00, 0xFFFF_0000])
let e2 = events.append(timestamp: 600, words: [0x2080_3C00, 1, 2, 3])
check(e1 != nil && e2 != nil && events.count == 2, "two event packets appended")
events.withUnsafePointer { list in
  check(list.pointee.protocol == ._2_0 && list.pointee.numPackets == 2, "event list header")
  var stamps: [UInt64] = [], words: [[UInt32]] = [], offsets: [Int] = []
  for packet in list.unsafeSequence() {
    stamps.append(packet.pointee.timeStamp)
    words.append(Array(packet.sequence()))
    offsets.append(UnsafeRawPointer(packet) - UnsafeRawPointer(list))
  }
  check(stamps == [500, 600], "event timestamps \(stamps)")
  check(words == [[0x4090_3C00, 0xFFFF_0000], [0x2080_3C00, 1, 2, 3]], "event words")
  check(offsets == [8, 28], "event packet offsets \(offsets)")
  check(MIDIEventList.sizeInBytes(pktList: list) == 56, "event sizeInBytes \(MIDIEventList.sizeInBytes(pktList: list))")
  check(list.unsafeSequence().count == 2, "event sequence count")
}
events.withUnsafeMutableMIDIEventListPointer { view in
  check(view.count == 2 && view.midiProtocol == ._2_0 && view.listSizeInBytes == 1024, "event list pointer (size is the capacity)")
  check(view.lastPacket.map { Int($0.pointee.wordCount) } == 4, "event lastPacket")
  var total = 0
  for packet in view { total += packet.words().count }
  check(total == 6, "event list pointer iteration")
  let lastView = UnsafeMutableMIDIEventPacketPointer(view.lastPacket!)
  lastView[0] = 0x2090_0000
  check(Array(lastView) == [0x2090_0000, 1, 2, 3], "mutate last event word")
  view.clear()
  check(view.count == 0 && view.midiProtocol == ._2_0, "event clear keeps the protocol")
  check(view.lastPacket.map { UnsafeRawPointer($0) - eventBase } == 8, "event lastPacket of an empty list is the first slot")
}
// N is the whole list in 32-bit words: a one-word packet needs 8 + 12 + 4 = 24 bytes = 6 words (Mac probe X122)
let tightEventRaw = UnsafeMutableRawPointer.allocate(byteCount: 1024, alignment: 8)
tightEventRaw.initializeMemory(as: UInt8.self, repeating: 0, count: 1024)
let tightEventList = tightEventRaw.assumingMemoryBound(to: MIDIEventList.self)
for (wordSize, fits) in [(4, 0), (5, 0), (6, 1)] {
  var view = UnsafeMutableMIDIEventListPointer(tightEventList, wordSize: wordSize, inProtocol: ._1_0)
  let first = view.append(timestamp: 1, words: [0x2090_0000]) != nil
  let second = view.append(timestamp: 2, words: [0x2080_0000]) != nil
  check((first ? 1 : 0) + (second ? 1 : 0) == fits && view.count == fits && view.midiProtocol == ._1_0, "wordSize \(wordSize) holds \(fits) one-word packets")
}
tightEventRaw.deallocate()

// The Mac traps (SIGTRAP on arm64, SIGILL on x86_64) in these cases (Mac probe X122); each runs in a spawned child of this binary.
let trapCases: [String: () -> Void] = [
  "packet-list-builder-256": { _ = MIDIPacketList.Builder(byteSize: 256) },
  "packet-list-builder-271": { _ = MIDIPacketList.Builder(byteSize: 271) },
  "event-list-builder-68": { _ = MIDIEventList.Builder(inProtocol: ._1_0, wordSize: 68) },
  "event-packet-over-capacity": { MIDIEventPacket.Builder(maximumNumberMIDIWords: 3).append(1, 2, 3, 4) },
  "timestamp-getter-uint64-max": {
    let b = MIDIPacketList.Builder(byteSize: 512)
    b.append(timestamp: UInt64.max, data: [1])
    b.withUnsafeMutableMIDIPacketListPointer { view in
      _ = UnsafeMutableMIDIPacketPointer(view.lastPacket!).timeStamp
    }
  },
]
if CommandLine.arguments.count == 3 && CommandLine.arguments[1] == "--trap" {
  trapCases[CommandLine.arguments[2]]!()
  exit(0)   // reached only when the case did not trap
}
// Swift does not expose `environ`: pass the variables the loader and the guest need.
var childEnv: [UnsafeMutablePointer<CChar>?] = []
for key: String in ["DYLD_LIBRARY_PATH", "DYLD_FRAMEWORK_PATH", "PATH", "HOME"] {
  if let value = getenv(key) { childEnv.append(strdup("\(key)=\(String(cString: value))")) }
}
childEnv.append(nil)
for name in trapCases.keys.sorted() {
  var pid: pid_t = 0
  var argv: [UnsafeMutablePointer<CChar>?] = [strdup(CommandLine.arguments[0]), strdup("--trap"), strdup(name), nil]
  let rc = posix_spawn(&pid, CommandLine.arguments[0], nil, nil, &argv, &childEnv)
  var status: Int32 = 0
  if rc == 0 { waitpid(pid, &status, 0) }
  check(rc == 0 && (status & 0x7f) == expectedTrapSignal, "\(name) traps with signal \(expectedTrapSignal) (wait status \(status))")
}

print("SWIFTOVL-COREMIDI-8C42", failures == 0 ? "PASS" : "FAIL")
exit(failures == 0 ? 0 : 1)
