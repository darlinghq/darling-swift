// CMTimebase creation through the _CMTimebaseInitTrampoline protocol, written for Darling from the CoreMedia
// public API (CMSync.h, CMTimebase documentation) and the SDK's CoreMedia.swiftinterface. Not Apple code.

@_exported import CoreMedia // Clang module

public protocol _CMInitTrampoline<T> {
  associatedtype T: AnyObject
  init(referencing: T)
}

public protocol _CMTimebaseInitTrampoline: _CMInitTrampoline where T == CMTimebase {}

extension _CMTimebaseInitTrampoline {
  @available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
  public init(sourceClock: CMClock) throws {
    var timebase: Unmanaged<CMTimebase>?
    let status = CMTimebaseCreateWithSourceClock(kCFAllocatorDefault, sourceClock, &timebase)
    guard status == noErr, let created = timebase else { throw _CMTimebaseInitError(status) }
    self.init(referencing: created.takeRetainedValue())
  }

  @available(macOS, introduced: 10.15, deprecated: 12.0, renamed: "init(sourceClock:)")
  public init(masterClock: CMClock) throws {
    try self.init(sourceClock: masterClock)
  }

  @available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
  public init(sourceTimebase: CMTimebase) throws {
    var timebase: Unmanaged<CMTimebase>?
    let status = CMTimebaseCreateWithSourceTimebase(kCFAllocatorDefault, sourceTimebase, &timebase)
    guard status == noErr, let created = timebase else { throw _CMTimebaseInitError(status) }
    self.init(referencing: created.takeRetainedValue())
  }

  @available(macOS, introduced: 10.15, deprecated: 12.0, renamed: "init(sourceTimebase:)")
  public init(masterTimebase: CMTimebase) throws {
    try self.init(sourceTimebase: masterTimebase)
  }
}

// GUESS: Apple's thrown error type is unknown; an NSError in NSOSStatusErrorDomain carries the OSStatus.
private func _CMTimebaseInitError(_ status: OSStatus) -> Error {
  return NSError(domain: NSOSStatusErrorDomain, code: Int(status), userInfo: nil)
}

extension CMTimebase: _CMTimebaseInitTrampoline {
  public typealias T = CMTimebase
}

// Witness for init(referencing:): a CF type has no designated initializer to declare in an extension.
extension _CMInitTrampoline where Self == CMTimebase {
  public init(referencing timebase: CMTimebase) {
    self = timebase
  }
}
