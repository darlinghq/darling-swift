// SPDX-License-Identifier: Apache-2.0
// Copyright (C) 2026 Lubos Dolezel

// The MIDIEventPacket and MIDIEventList half of the CoreMIDI overlay (see CoreMIDI.swift).

private let eventPacketWordsOffset = MemoryLayout<MIDIEventPacket>.offset(of: \MIDIEventPacket.words)!
private let eventListFirstOffset = MemoryLayout<MIDIEventList>.offset(of: \MIDIEventList.packet)!

private func eventPacketWords(_ p: UnsafePointer<MIDIEventPacket>) -> UnsafePointer<UInt32> {
  (UnsafeRawPointer(p) + eventPacketWordsOffset).assumingMemoryBound(to: UInt32.self)
}

private func eventPacketNext(_ p: UnsafePointer<MIDIEventPacket>) -> UnsafePointer<MIDIEventPacket> {
  UnsafeRawPointer(eventPacketWords(p) + Int(p.pointee.wordCount)).assumingMemoryBound(to: MIDIEventPacket.self)
}

// MARK: MIDIEventPacket

@available(macOS 11.0, iOS 14.0, *)
public struct UnsafeMutableMIDIEventPacketPointer {
  fileprivate let pointer: UnsafeMutablePointer<MIDIEventPacket>
  // The owning Builder's word capacity; the count setter may not exceed it.
  fileprivate var maximumCount = Int(UInt32.max)

  public init(_ p: UnsafeMutablePointer<MIDIEventPacket>) { pointer = p }

  fileprivate init(_ p: UnsafeMutablePointer<MIDIEventPacket>, maximumCount: Int) {
    pointer = p
    self.maximumCount = maximumCount
  }

  public init?(_ p: UnsafeMutablePointer<MIDIEventPacket>?) {
    guard let p else { return nil }
    pointer = p
  }

  public var count: Int {
    get { Int(pointer.pointee.wordCount) }
    nonmutating set {
      precondition(newValue >= 0 && newValue <= maximumCount, "MIDIEventPacket wordCount exceeds the packet's capacity")
      pointer.pointee.wordCount = UInt32(newValue)
    }
  }

  public var timeStamp: Int {
    get { timeStampInt(pointer.pointee.timeStamp) }
    nonmutating set { pointer.pointee.timeStamp = timeStampValue(newValue) }
  }
}

@available(macOS 11.0, iOS 14.0, *)
extension UnsafeMutableMIDIEventPacketPointer: MutableCollection, RandomAccessCollection {
  public typealias Element = UInt32
  public typealias Index = Int
  public typealias Indices = Range<Int>
  public typealias Iterator = MIDIEventPacket.WordSequence.Iterator
  public typealias SubSequence = Slice<UnsafeMutableMIDIEventPacketPointer>

  public var startIndex: Int { 0 }
  public var endIndex: Int { count }

  public subscript(index: Index) -> Element {
    get {
      precondition(index >= 0 && index < count, "MIDIEventPacket word index out of range")
      return eventPacketWords(pointer)[index]
    }
    nonmutating set {
      precondition(index >= 0 && index < count, "MIDIEventPacket word index out of range")
      UnsafeMutablePointer(mutating: eventPacketWords(pointer))[index] = newValue
    }
  }
}

@available(macOS 11.0, iOS 14.0, *)
extension UnsafeMutableMIDIEventPacketPointer: Sequence {
  public func makeIterator() -> MIDIEventPacket.WordSequence.Iterator {
    UnsafePointer(pointer).sequence().makeIterator()
  }
}

extension MIDIEventPacket {
  @available(macOS 11.0, iOS 14.0, *)
  public struct WordSequence: Sequence {
    fileprivate let pointer: UnsafePointer<MIDIEventPacket>

    public func makeIterator() -> Iterator { Iterator(self) }

    public var count: Int { Int(pointer.pointee.wordCount) }

    public struct Iterator: IteratorProtocol {
      fileprivate let sequence: WordSequence
      fileprivate var index = 0

      public init(_ s: WordSequence) { sequence = s }

      public mutating func next() -> UInt32? {
        guard index < sequence.count else { return nil }
        defer { index += 1 }
        return eventPacketWords(sequence.pointer)[index]
      }
      public typealias Element = UInt32
    }
    public typealias Element = UInt32
  }

  @available(macOS 11.0, iOS 14.0, *)
  public struct WordCollection: RandomAccessCollection {
    public typealias Element = UInt32
    public typealias Index = Int
    public typealias Indices = Range<Int>
    public typealias Iterator = IndexingIterator<WordCollection>
    public typealias SubSequence = Slice<WordCollection>

    fileprivate let pointer: UnsafePointer<MIDIEventPacket>

    public init(_ p: UnsafePointer<MIDIEventPacket>) { pointer = p }

    public init?(_ p: UnsafePointer<MIDIEventPacket>?) {
      guard let p else { return nil }
      pointer = p
    }

    public var count: Int { Int(pointer.pointee.wordCount) }
    public var startIndex: Int { 0 }
    public var endIndex: Int { count }

    public subscript(index: Index) -> Element {
      precondition(index >= 0 && index < count, "MIDIEventPacket word index out of range")
      return eventPacketWords(pointer)[index]
    }
  }
}

extension UnsafePointer where Pointee == MIDIEventPacket {
  @available(macOS 11.0, iOS 14.0, *)
  public func sequence() -> MIDIEventPacket.WordSequence { MIDIEventPacket.WordSequence(pointer: self) }

  @available(macOS 11.0, iOS 14.0, *)
  public func words() -> MIDIEventPacket.WordCollection { MIDIEventPacket.WordCollection(self) }
}

extension MIDIEventPacket {
  @available(macOS 11.0, iOS 14.0, *)
  public class Builder {
    private let storage: UnsafeMutableRawPointer
    private let storageSize: Int
    private let packet: UnsafeMutablePointer<MIDIEventPacket>

    private let maximumCapacity: Int
    public var capacity: Int { maximumCapacity }

    public init(maximumNumberMIDIWords: Int) {
      precondition(maximumNumberMIDIWords >= 0 && maximumNumberMIDIWords <= 16384, "invalid MIDIEventPacket capacity (maximum 65536 bytes)")
      maximumCapacity = maximumNumberMIDIWords
      storageSize = max(MemoryLayout<MIDIEventPacket>.size,
                        eventPacketWordsOffset + maximumNumberMIDIWords * MemoryLayout<UInt32>.size)
      storage = .allocate(byteCount: storageSize, alignment: 8)
      storage.initializeMemory(as: UInt8.self, repeating: 0, count: storageSize)
      packet = storage.assumingMemoryBound(to: MIDIEventPacket.self)
    }

    deinit { storage.deallocate() }

    public var count: Int { Int(packet.pointee.wordCount) }

    public var timeStamp: Int {
      get { timeStampInt(packet.pointee.timeStamp) }
      set { packet.pointee.timeStamp = timeStampValue(newValue) }
    }

    public func append(_ midiWords: UInt32...) {
      precondition(count + midiWords.count <= capacity, "MIDIEventPacket.Builder capacity exceeded")
      let destination = UnsafeMutablePointer(mutating: eventPacketWords(packet)) + count
      for (i, word) in midiWords.enumerated() { destination[i] = word }
      packet.pointee.wordCount += UInt32(midiWords.count)
    }

    public func withUnsafePointer<Result>(_ body: (UnsafePointer<MIDIEventPacket>) -> Result) -> Result {
      body(UnsafePointer(packet))
    }

    public func withUnsafeMutableMIDIEventPacketPointer<Result>(
      _ body: (inout UnsafeMutableMIDIEventPacketPointer) -> Result
    ) -> Result {
      var view = UnsafeMutableMIDIEventPacketPointer(packet, maximumCount: capacity)
      return body(&view)
    }
  }
}

// MARK: MIDIEventList

extension UnsafePointer where Pointee == MIDIEventList {
  @available(macOS 11.0, iOS 14.0, *)
  public func unsafeSequence() -> MIDIEventList.UnsafeSequence { MIDIEventList.UnsafeSequence(list: self) }
}

private func eventListFirst(_ list: UnsafePointer<MIDIEventList>) -> UnsafePointer<MIDIEventPacket> {
  (UnsafeRawPointer(list) + eventListFirstOffset).assumingMemoryBound(to: MIDIEventPacket.self)
}

// The walk stops at the last packet whose header lies inside `limit` bytes, so a corrupt numPackets cannot leave the list.
private func eventListLast(_ list: UnsafePointer<MIDIEventList>, limit: Int = .max) -> UnsafePointer<MIDIEventPacket>? {
  var packet = eventListFirst(list)
  guard list.pointee.numPackets > 0 else { return nil }
  for _ in 1..<list.pointee.numPackets {
    let next = eventPacketNext(packet)
    guard UnsafeRawPointer(next) - UnsafeRawPointer(list) + eventPacketWordsOffset <= limit else { break }
    packet = next
  }
  return packet
}

private func eventListSize(_ list: UnsafePointer<MIDIEventList>, limit: Int) -> Int {
  guard let last = eventListLast(list, limit: limit) else { return eventListFirstOffset }
  return UnsafeRawPointer(eventPacketNext(last)) - UnsafeRawPointer(list)
}

extension MIDIEventList {
  // The end of the last packet's words (the header alone when empty).
  @available(macOS 11.0, iOS 14.0, *)
  public static func sizeInBytes(pktList: UnsafePointer<MIDIEventList>) -> Int {
    eventListSize(pktList, limit: .max)
  }

  @available(macOS 11.0, iOS 14.0, *)
  public struct UnsafeSequence: Sequence {
    fileprivate let list: UnsafePointer<MIDIEventList>

    public func makeIterator() -> Iterator { Iterator(self) }

    public var count: Int { Int(list.pointee.numPackets) }

    public struct Iterator: IteratorProtocol {
      fileprivate var remaining: UInt32
      fileprivate var current: UnsafePointer<MIDIEventPacket>

      public init(_ s: UnsafeSequence) {
        remaining = s.list.pointee.numPackets
        current = eventListFirst(s.list)
      }

      public mutating func next() -> UnsafePointer<MIDIEventPacket>? {
        guard remaining > 0 else { return nil }
        let packet = current
        remaining -= 1
        if remaining > 0 { current = eventPacketNext(packet) }
        return packet
      }
      public typealias Element = UnsafePointer<MIDIEventPacket>
    }
    public typealias Element = UnsafePointer<MIDIEventPacket>
  }
}

@available(macOS 11.0, iOS 14.0, *)
public struct UnsafeMutableMIDIEventListPointer: Sequence {
  fileprivate let pointer: UnsafeMutablePointer<MIDIEventList>
  fileprivate let byteSize: Int

  // wordSize is the list's capacity in 32-bit words, header included.
  public init(_ p: UnsafeMutablePointer<MIDIEventList>, wordSize: Int, inProtocol: MIDIProtocolID) {
    pointer = p
    byteSize = wordSize * MemoryLayout<UInt32>.size
    p.pointee.protocol = inProtocol
    p.pointee.numPackets = 0
  }

  // Deliberate difference: on the Mac this initialiser always crashes with SIGSEGV (probe X122); here it wraps the list.
  public init?(_ p: UnsafeMutablePointer<MIDIEventList>?, wordSize: Int) {
    guard let p else { return nil }
    pointer = p
    byteSize = wordSize * MemoryLayout<UInt32>.size
  }

  // On the Mac this is the list's capacity, wordSize * 4, even when empty (probe X122, wordSize 4, 5 and 6).
  public var listSizeInBytes: Int { byteSize }

  public var lastPacket: UnsafeMutablePointer<MIDIEventPacket>? {
    // An empty list answers the first packet slot, as on the Mac (probe X122).
    let list = UnsafePointer(pointer)
    return UnsafeMutablePointer(mutating: eventListLast(list, limit: byteSize) ?? eventListFirst(list))
  }

  public var midiProtocol: MIDIProtocolID { pointer.pointee.protocol }

  public var count: Int { Int(pointer.pointee.numPackets) }

  public mutating func clear() { pointer.pointee.numPackets = 0 }

  @discardableResult
  public mutating func append(timestamp: MIDITimeStamp, words: [UInt32]) -> UnsafePointer<MIDIEventPacket>? {
    guard words.count <= Int(UInt32.max) else { return nil }
    let list = UnsafePointer(pointer)
    let slot = eventListLast(list, limit: byteSize).map(eventPacketNext) ?? eventListFirst(list)
    let end = UnsafeRawPointer(eventPacketWords(slot) + words.count)
    guard end - UnsafeRawPointer(list) <= byteSize else { return nil }
    let packet = UnsafeMutablePointer(mutating: slot)
    packet.pointee.timeStamp = timestamp
    packet.pointee.wordCount = UInt32(words.count)
    let destination = UnsafeMutablePointer(mutating: eventPacketWords(slot))
    for (i, word) in words.enumerated() { destination[i] = word }
    pointer.pointee.numPackets += 1
    return slot
  }

  public func makeIterator() -> MIDIEventList.UnsafeSequence.Iterator {
    UnsafePointer(pointer).unsafeSequence().makeIterator()
  }

  public typealias Element = UnsafePointer<MIDIEventPacket>
  public typealias Iterator = MIDIEventList.UnsafeSequence.Iterator
}

extension MIDIEventList {
  @available(macOS 11.0, iOS 14.0, *)
  public class Builder {
    private let storage: UnsafeMutableRawPointer
    private let storageWords: Int
    private let list: UnsafeMutablePointer<MIDIEventList>

    public init(inProtocol: MIDIProtocolID, wordSize: Int) {
      // The Mac traps below 69 words (probe X122); 16384 words is the documented 65536-byte maximum.
      precondition(wordSize >= 69 && wordSize <= 16384, "invalid MIDIEventList size (69...16384 words)")
      storageWords = wordSize
      let size = max(MemoryLayout<MIDIEventList>.size, wordSize * MemoryLayout<UInt32>.size)
      storage = .allocate(byteCount: size, alignment: 8)
      storage.initializeMemory(as: UInt8.self, repeating: 0, count: size)
      list = storage.assumingMemoryBound(to: MIDIEventList.self)
      list.pointee.protocol = inProtocol
    }

    deinit { storage.deallocate() }

    @discardableResult
    public func append(timestamp: MIDITimeStamp, words: [UInt32]) -> UnsafePointer<MIDIEventPacket>? {
      var view = UnsafeMutableMIDIEventListPointer(list, wordSize: storageWords)!
      return view.append(timestamp: timestamp, words: words)
    }

    public func clear() { list.pointee.numPackets = 0 }

    public var count: Int { Int(list.pointee.numPackets) }

    public func withUnsafePointer<Result>(_ body: (UnsafePointer<MIDIEventList>) -> Result) -> Result {
      body(UnsafePointer(list))
    }

    public func withUnsafeMutableMIDIEventListPointer<Result>(
      _ body: (inout UnsafeMutableMIDIEventListPointer) -> Result
    ) -> Result {
      var view = UnsafeMutableMIDIEventListPointer(list, wordSize: storageWords)!
      return body(&view)
    }
  }
}
