// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

// CoreMIDI overlay known-answer checks: MIDIPacketList and MIDIEventList built with the Builders, then iterated, indexed
// and mutated through the Unsafe*Pointer types. Marker: SWIFTOVL-COREMIDI-7A3C.
import CoreMIDI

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
  // 4 header + (10 + 3 -> 16) + (10 + 1 -> 12) + (10 + 5) = 4 + 16 + 12 + 15 = 47
  check(MIDIPacketList.sizeInBytes(pktList: list) == 47, "sizeInBytes \(MIDIPacketList.sizeInBytes(pktList: list))")
  let raw = UnsafeRawPointer(list)
  check(UnsafeRawPointer(second!) - raw == 20 && UnsafeRawPointer(third!) - raw == 32, "4-byte aligned packet stepping")
  check(UnsafeRawPointer(first!) - raw == 4, "first packet offset")
}
builder.withUnsafeMutableMIDIPacketListPointer { view in
  check(view.count == 3 && view.listSizeInBytes == 47, "list pointer count and size")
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
  check(view.count == 0 && view.lastPacket == nil && view.listSizeInBytes == 4, "clear")
}
// A list with room for one packet only: header 4 + 10 + 3 = 17 bytes
let tight = MIDIPacketList.Builder(byteSize: 17)
check(tight.append(timestamp: 1, data: [1, 2, 3]) != nil, "fits exactly")
check(tight.append(timestamp: 2, data: [4]) == nil && tight.count == 1, "no room for a second packet")
tight.clear()
check(tight.count == 0 && tight.append(timestamp: 3, data: [9]) != nil, "append after clear")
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

// MIDIEventList: two packets
let events = MIDIEventList.Builder(inProtocol: ._2_0, wordSize: 64)
let e1 = events.append(timestamp: 500, words: [0x4090_3C00, 0xFFFF_0000])
let e2 = events.append(timestamp: 600, words: [0x2080_3C00])
check(e1 != nil && e2 != nil && events.count == 2, "two event packets appended")
events.withUnsafePointer { list in
  check(list.pointee.protocol == ._2_0 && list.pointee.numPackets == 2, "event list header")
  var stamps: [UInt64] = [], words: [[UInt32]] = []
  for packet in list.unsafeSequence() {
    stamps.append(packet.pointee.timeStamp)
    words.append(Array(packet.sequence()))
  }
  check(stamps == [500, 600], "event timestamps \(stamps)")
  check(words == [[0x4090_3C00, 0xFFFF_0000], [0x2080_3C00]], "event words")
  // 8 header + (12 + 8) + (12 + 4) = 44
  check(MIDIEventList.sizeInBytes(pktList: list) == 44, "event sizeInBytes \(MIDIEventList.sizeInBytes(pktList: list))")
  check(UnsafeRawPointer(e2!) - UnsafeRawPointer(list) == 28, "event packet stepping")
  check(list.unsafeSequence().count == 2, "event sequence count")
}
events.withUnsafeMutableMIDIEventListPointer { view in
  check(view.count == 2 && view.midiProtocol == ._2_0 && view.listSizeInBytes == 44, "event list pointer")
  check(view.lastPacket.map { Int($0.pointee.wordCount) } == 1, "event lastPacket")
  var total = 0
  for packet in view { total += packet.words().count }
  check(total == 3, "event list pointer iteration")
  let lastView = UnsafeMutableMIDIEventPacketPointer(view.lastPacket!)
  lastView[0] = 0x2090_0000
  check(Array(lastView) == [0x2090_0000], "mutate last event word")
  view.clear()
  check(view.count == 0 && view.lastPacket == nil && view.midiProtocol == ._2_0, "event clear keeps the protocol")
}
// Room for exactly one packet of one word: 8 + 12 + 4 = 24 bytes = 6 words
let tightEvents = MIDIEventList.Builder(inProtocol: ._1_0, wordSize: 6)
check(tightEvents.append(timestamp: 1, words: [0x2090_0000]) != nil, "event list fits exactly")
check(tightEvents.append(timestamp: 2, words: [0x2080_0000]) == nil && tightEvents.count == 1, "no room for a second event")
tightEvents.withUnsafeMutableMIDIEventListPointer { check($0.midiProtocol == ._1_0, "protocol 1.0") }

print("SWIFTOVL-COREMIDI-7A3C", failures == 0 ? "PASS" : "FAIL")
exit(failures == 0 ? 0 : 1)
