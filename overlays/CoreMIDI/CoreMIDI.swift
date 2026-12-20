// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

// The CoreMIDI Swift overlay: typed access to MIDIPacket, MIDIPacketList, MIDIEventPacket and MIDIEventList, written for
// Darling from the macOS CoreMIDI swiftinterface and Apple's public CoreMIDI documentation. Not Apple code. Packet
// stepping and the list init/add logic are implemented here (MIDIPacketNext, MIDIEventPacketNext, MIDIPacketListAdd and
// MIDIEventListAdd semantics, 4-byte packet alignment as on ARM), so the overlay does not depend on the C functions.

@_exported import CoreMIDI // Clang module: overlays/CoreMIDI/shims

// MARK: layout helpers

private let packetDataOffset = MemoryLayout<MIDIPacket>.offset(of: \MIDIPacket.data)!
private let packetListFirstOffset = MemoryLayout<MIDIPacketList>.offset(of: \MIDIPacketList.packet)!

// MIDIPacketNext rounds up to 4 bytes on ARM only; on Intel the packets are unaligned.
private func alignedPacketEnd(_ address: UnsafeRawPointer) -> UnsafeRawPointer {
  #if arch(arm64) || arch(arm)
  UnsafeRawPointer(bitPattern: (UInt(bitPattern: address) + 3) & ~3)!
  #else
  address
  #endif
}

private func packetData(_ p: UnsafePointer<MIDIPacket>) -> UnsafePointer<UInt8> {
  (UnsafeRawPointer(p) + packetDataOffset).assumingMemoryBound(to: UInt8.self)
}

private func packetNext(_ p: UnsafePointer<MIDIPacket>) -> UnsafePointer<MIDIPacket> {
  alignedPacketEnd(UnsafeRawPointer(packetData(p) + Int(p.pointee.length))).assumingMemoryBound(to: MIDIPacket.self)
}

func timeStampInt(_ t: MIDITimeStamp) -> Int { Int(t) }
func timeStampValue(_ t: Int) -> MIDITimeStamp { MIDITimeStamp(UInt(bitPattern: t)) }

// MARK: MIDIPacket

@available(macOS 10.15, iOS 13.0, *)
public struct UnsafeMutableMIDIPacketPointer {
  fileprivate let pointer: UnsafeMutablePointer<MIDIPacket>
  // The owning Builder's byte capacity; the count setter may not exceed it.
  fileprivate var maximumCount = Int(UInt16.max)

  public init(_ p: UnsafeMutablePointer<MIDIPacket>) { pointer = p }

  public init?(_ p: UnsafeMutablePointer<MIDIPacket>?) {
    guard let p else { return nil }
    pointer = p
  }

  fileprivate init(_ p: UnsafeMutablePointer<MIDIPacket>, maximumCount: Int) {
    pointer = p
    self.maximumCount = maximumCount
  }

  public var count: Int {
    get { Int(pointer.pointee.length) }
    nonmutating set {
      precondition(newValue >= 0 && newValue <= maximumCount, "MIDIPacket length exceeds the packet's capacity")
      pointer.pointee.length = UInt16(newValue)
    }
  }

  public var timeStamp: Int {
    get { timeStampInt(pointer.pointee.timeStamp) }
    nonmutating set { pointer.pointee.timeStamp = timeStampValue(newValue) }
  }
}

@available(macOS 10.15, iOS 13.0, *)
extension UnsafeMutableMIDIPacketPointer: MutableCollection, RandomAccessCollection {
  public typealias Element = UInt8
  public typealias Index = Int
  public typealias Indices = Range<Int>
  public typealias Iterator = MIDIPacket.ByteSequence.Iterator
  public typealias SubSequence = Slice<UnsafeMutableMIDIPacketPointer>

  public var startIndex: Int { 0 }
  public var endIndex: Int { count }

  public subscript(index: Index) -> Element {
    get {
      precondition(index >= 0 && index < count, "MIDIPacket byte index out of range")
      return packetData(pointer)[index]
    }
    nonmutating set {
      precondition(index >= 0 && index < count, "MIDIPacket byte index out of range")
      UnsafeMutablePointer(mutating: packetData(pointer))[index] = newValue
    }
  }
}

@available(macOS 10.15, iOS 13.0, *)
extension UnsafeMutableMIDIPacketPointer: Sequence {
  public func makeIterator() -> MIDIPacket.ByteSequence.Iterator {
    UnsafePointer(pointer).sequence().makeIterator()
  }
}

extension MIDIPacket {
  @available(macOS 10.15, iOS 13.0, *)
  public struct ByteSequence: Sequence {
    fileprivate let pointer: UnsafePointer<MIDIPacket>

    public func makeIterator() -> Iterator { Iterator(self) }

    public var count: Int { Int(pointer.pointee.length) }

    public struct Iterator: IteratorProtocol {
      fileprivate let sequence: ByteSequence
      fileprivate var index = 0

      public init(_ s: ByteSequence) { sequence = s }

      public mutating func next() -> UInt8? {
        guard index < sequence.count else { return nil }
        defer { index += 1 }
        return packetData(sequence.pointer)[index]
      }
      public typealias Element = UInt8
    }
    public typealias Element = UInt8
  }

  @available(macOS 10.15, iOS 13.0, *)
  public struct ByteCollection: RandomAccessCollection {
    public typealias Element = UInt8
    public typealias Index = Int
    public typealias Indices = Range<Int>
    public typealias Iterator = IndexingIterator<ByteCollection>
    public typealias SubSequence = Slice<ByteCollection>

    fileprivate let pointer: UnsafePointer<MIDIPacket>

    public init(_ p: UnsafePointer<MIDIPacket>) { pointer = p }

    public init?(_ p: UnsafePointer<MIDIPacket>?) {
      guard let p else { return nil }
      pointer = p
    }

    public var count: Int { Int(pointer.pointee.length) }
    public var startIndex: Int { 0 }
    public var endIndex: Int { count }

    public subscript(index: Index) -> Element {
      precondition(index >= 0 && index < count, "MIDIPacket byte index out of range")
      return packetData(pointer)[index]
    }
  }
}

extension UnsafePointer where Pointee == MIDIPacket {
  @available(macOS 10.15, iOS 13.0, *)
  public func sequence() -> MIDIPacket.ByteSequence { MIDIPacket.ByteSequence(pointer: self) }

  @available(macOS 10.15, iOS 13.0, *)
  public func bytes() -> MIDIPacket.ByteCollection { MIDIPacket.ByteCollection(self) }
}

extension MIDIPacket {
  @available(macOS 10.15, iOS 13.0, *)
  public class Builder {
    private let storage: UnsafeMutableRawPointer
    private let storageSize: Int
    private let packet: UnsafeMutablePointer<MIDIPacket>

    private let maximumCapacity: Int
    public var capacity: Int { maximumCapacity }

    public init(maximumNumberMIDIBytes: Int) {
      precondition(maximumNumberMIDIBytes >= 0 && maximumNumberMIDIBytes <= Int(UInt16.max), "invalid MIDIPacket capacity")
      maximumCapacity = maximumNumberMIDIBytes
      storageSize = max(MemoryLayout<MIDIPacket>.size, packetDataOffset + maximumNumberMIDIBytes)
      storage = .allocate(byteCount: storageSize, alignment: 8)
      storage.initializeMemory(as: UInt8.self, repeating: 0, count: storageSize)
      packet = storage.assumingMemoryBound(to: MIDIPacket.self)
    }

    deinit { storage.deallocate() }

    public var count: Int { Int(packet.pointee.length) }

    public var timeStamp: Int {
      get { timeStampInt(packet.pointee.timeStamp) }
      set { packet.pointee.timeStamp = timeStampValue(newValue) }
    }

    public func append(_ midiBytes: UInt8...) {
      precondition(count + midiBytes.count <= capacity, "MIDIPacket.Builder capacity exceeded")
      let destination = UnsafeMutablePointer(mutating: packetData(packet)) + count
      for (i, byte) in midiBytes.enumerated() { destination[i] = byte }
      packet.pointee.length += UInt16(midiBytes.count)
    }

    public func withUnsafePointer<Result>(_ body: (UnsafePointer<MIDIPacket>) -> Result) -> Result {
      body(UnsafePointer(packet))
    }

    public func withUnsafeMutableMIDIPacketPointer<Result>(
      _ body: (inout UnsafeMutableMIDIPacketPointer) -> Result
    ) -> Result {
      var view = UnsafeMutableMIDIPacketPointer(packet, maximumCount: capacity)
      return body(&view)
    }
  }
}

// MARK: MIDIPacketList

extension UnsafePointer where Pointee == MIDIPacketList {
  @available(macOS 10.15, iOS 13.0, *)
  public func unsafeSequence() -> MIDIPacketList.UnsafeSequence { MIDIPacketList.UnsafeSequence(list: self) }
}

private func packetListFirst(_ list: UnsafePointer<MIDIPacketList>) -> UnsafePointer<MIDIPacket> {
  (UnsafeRawPointer(list) + packetListFirstOffset).assumingMemoryBound(to: MIDIPacket.self)
}

// The walk stops at the last packet whose header lies inside `limit` bytes, so a corrupt numPackets cannot leave the list.
private func packetListLast(_ list: UnsafePointer<MIDIPacketList>, limit: Int = .max) -> UnsafePointer<MIDIPacket>? {
  var packet = packetListFirst(list)
  guard list.pointee.numPackets > 0 else { return nil }
  for _ in 1..<list.pointee.numPackets {
    let next = packetNext(packet)
    guard UnsafeRawPointer(next) - UnsafeRawPointer(list) + packetDataOffset <= limit else { break }
    packet = next
  }
  return packet
}

private func listSize(_ list: UnsafePointer<MIDIPacketList>, limit: Int) -> Int {
  guard let last = packetListLast(list, limit: limit) else { return packetListFirstOffset }
  return alignedPacketEnd(UnsafeRawPointer(packetData(last) + Int(last.pointee.length))) - UnsafeRawPointer(list)
}

extension MIDIPacketList {
  // The end of the last packet's data rounded up like MIDIPacketNext (the 4-byte header alone when empty); Mac probe X122.
  @available(macOS 10.15, iOS 13.0, *)
  public static func sizeInBytes(pktList: UnsafePointer<MIDIPacketList>) -> Int { listSize(pktList, limit: .max) }

  @available(macOS 10.15, iOS 13.0, *)
  public struct UnsafeSequence: Sequence {
    fileprivate let list: UnsafePointer<MIDIPacketList>

    public func makeIterator() -> Iterator { Iterator(self) }

    public var count: Int { Int(list.pointee.numPackets) }

    public struct Iterator: IteratorProtocol {
      fileprivate var remaining: UInt32
      fileprivate var current: UnsafePointer<MIDIPacket>

      public init(_ s: UnsafeSequence) {
        remaining = s.list.pointee.numPackets
        current = packetListFirst(s.list)
      }

      public mutating func next() -> UnsafePointer<MIDIPacket>? {
        guard remaining > 0 else { return nil }
        let packet = current
        remaining -= 1
        if remaining > 0 { current = packetNext(packet) }
        return packet
      }
      public typealias Element = UnsafePointer<MIDIPacket>
    }
    public typealias Element = UnsafePointer<MIDIPacket>
  }
}

@available(macOS 10.15, iOS 13.0, *)
public struct UnsafeMutableMIDIPacketListPointer: Sequence {
  fileprivate let pointer: UnsafeMutablePointer<MIDIPacketList>
  fileprivate let byteSize: Int

  // The public initialisers zero numPackets of whatever buffer they are given, as on the Mac (probe X125).
  public init(_ p: UnsafeMutablePointer<MIDIPacketList>, byteSize: Int) {
    pointer = p
    self.byteSize = byteSize
    p.pointee.numPackets = 0
  }

  public init?(_ p: UnsafeMutablePointer<MIDIPacketList>?, byteSize: Int) {
    guard let p else { return nil }
    self.init(p, byteSize: byteSize)
  }

  // A view over a list that is already built: nothing is written.
  fileprivate init(existing p: UnsafeMutablePointer<MIDIPacketList>, byteSize: Int) {
    pointer = p
    self.byteSize = byteSize
  }

  // The buffer capacity; the used size is MIDIPacketList.sizeInBytes (probe X125).
  public var listSizeInBytes: Int { byteSize }

  public var lastPacket: UnsafeMutablePointer<MIDIPacket>? {
    // An empty list answers the first packet slot, as on the Mac (probe X122).
    let list = UnsafePointer(pointer)
    return UnsafeMutablePointer(mutating: packetListLast(list, limit: byteSize) ?? packetListFirst(list))
  }

  public var count: Int { Int(pointer.pointee.numPackets) }

  public mutating func clear() { pointer.pointee.numPackets = 0 }

  @discardableResult
  public mutating func append(timestamp: MIDITimeStamp, data: [UInt8]) -> UnsafePointer<MIDIPacket>? {
    guard data.count <= Int(UInt16.max) else { return nil }
    let list = UnsafePointer(pointer)
    let last = packetListLast(list, limit: byteSize)
    // An append with the previous packet's timestamp extends that packet (probe X125).
    if let last, last.pointee.timeStamp == timestamp {
      let merged = Int(last.pointee.length) + data.count
      let mergedEnd = UnsafeRawPointer(packetData(last)) + merged
      guard merged <= Int(UInt16.max), mergedEnd - UnsafeRawPointer(list) <= byteSize else { return nil }
      let destination = UnsafeMutablePointer(mutating: packetData(last)) + Int(last.pointee.length)
      for (i, byte) in data.enumerated() { destination[i] = byte }
      UnsafeMutablePointer(mutating: last).pointee.length = UInt16(merged)
      return last
    }
    let slot = last.map(packetNext) ?? packetListFirst(list)
    let end = UnsafeRawPointer(slot) + packetDataOffset + data.count
    guard end - UnsafeRawPointer(list) <= byteSize else { return nil }
    let packet = UnsafeMutablePointer(mutating: slot)
    packet.pointee.timeStamp = timestamp
    packet.pointee.length = UInt16(data.count)
    let destination = UnsafeMutablePointer(mutating: packetData(slot))
    for (i, byte) in data.enumerated() { destination[i] = byte }
    pointer.pointee.numPackets += 1
    return slot
  }

  public func makeIterator() -> MIDIPacketList.UnsafeSequence.Iterator {
    UnsafePointer(pointer).unsafeSequence().makeIterator()
  }

  public typealias Element = UnsafePointer<MIDIPacket>
  public typealias Iterator = MIDIPacketList.UnsafeSequence.Iterator
}

extension MIDIPacketList {
  @available(macOS 10.15, iOS 13.0, *)
  public class Builder {
    private let storage: UnsafeMutableRawPointer
    private let byteSize: Int
    private let list: UnsafeMutablePointer<MIDIPacketList>

    public init(byteSize: Int) {
      // Mac probes X122 and X125: 256 and 271 trap, 272 (the structure size) works, and there is no upper limit.
      precondition(byteSize >= MemoryLayout<MIDIPacketList>.size, "MIDIPacketList.Builder size too small")
      self.byteSize = byteSize
      let storageSize = max(MemoryLayout<MIDIPacketList>.size, byteSize)
      storage = .allocate(byteCount: storageSize, alignment: 8)
      storage.initializeMemory(as: UInt8.self, repeating: 0, count: storageSize)
      list = storage.assumingMemoryBound(to: MIDIPacketList.self)
    }

    deinit { storage.deallocate() }

    @discardableResult
    public func append(timestamp: MIDITimeStamp, data: [UInt8]) -> UnsafePointer<MIDIPacket>? {
      var view = UnsafeMutableMIDIPacketListPointer(existing: list, byteSize: byteSize)
      return view.append(timestamp: timestamp, data: data)
    }

    public func clear() { list.pointee.numPackets = 0 }

    public var count: Int { Int(list.pointee.numPackets) }

    public func withUnsafePointer<Result>(_ body: (UnsafePointer<MIDIPacketList>) -> Result) -> Result {
      body(UnsafePointer(list))
    }

    public func withUnsafeMutableMIDIPacketListPointer<Result>(
      _ body: (inout UnsafeMutableMIDIPacketListPointer) -> Result
    ) -> Result {
      var view = UnsafeMutableMIDIPacketListPointer(existing: list, byteSize: byteSize)
      return body(&view)
    }
  }
}
