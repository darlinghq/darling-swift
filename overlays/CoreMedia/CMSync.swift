// CMSyncProtocol, the common face of clocks and timebases, and CMTimebase.source, written for Darling from the
// CoreMedia public API (CMSync.h, CMSyncProtocol documentation) and the SDK's CoreMedia.swiftinterface.
// Not Apple code.
//
// Copyright (C) 2026 Lubos Dolezel

@_exported import CoreMedia // Clang module
import Foundation

public protocol CMSyncProtocol: Sendable {
  func rate<T: CMSyncProtocol>(relativeTo clockOrTimebase: T) -> Double
  func rateAndAnchorTime<T: CMSyncProtocol>(relativeTo clockOrTimebase: T) throws
    -> (rate: Double, anchorTime: CMTime, referenceTime: CMTime)
  func convertTime<T: CMSyncProtocol>(_ time: CMTime, to clockOrTimebase: T) -> CMTime
  func mightDrift<T: CMSyncProtocol>(relativeTo clockOrTimebase: T) -> Bool
  var time: CMTime { get }
}

private func rateAndAnchor(of object: CFTypeRef, relativeTo other: CFTypeRef) throws
  -> (rate: Double, anchorTime: CMTime, referenceTime: CMTime) {
  var rate = 0.0
  var anchorTime = CMTime()
  var referenceTime = CMTime()
  try check(CMSyncGetRelativeRateAndAnchorTime(object, other, &rate, &anchorTime, &referenceTime))
  return (rate, anchorTime, referenceTime)
}

extension CMTimebase: @unchecked Sendable {}

extension CMTimebase: CMSyncProtocol {
  public func rate<T: CMSyncProtocol>(relativeTo clockOrTimebase: T) -> Double {
    return CMSyncGetRelativeRate(self, clockOrTimebase as AnyObject)
  }

  public func rateAndAnchorTime<T: CMSyncProtocol>(relativeTo clockOrTimebase: T) throws
    -> (rate: Double, anchorTime: CMTime, referenceTime: CMTime) {
    return try rateAndAnchor(of: self, relativeTo: clockOrTimebase as AnyObject)
  }

  public func convertTime<T: CMSyncProtocol>(_ time: CMTime, to clockOrTimebase: T) -> CMTime {
    return CMSyncConvertTime(time, self, clockOrTimebase as AnyObject)
  }

  public func mightDrift<T: CMSyncProtocol>(relativeTo clockOrTimebase: T) -> Bool {
    return CMSyncMightDrift(self, clockOrTimebase as AnyObject)
  }

  // The clock or timebase this one follows.
  public var source: any CMSyncProtocol {
    get {
      if let timebase = CMTimebaseCopySourceTimebase(self) {
        return timebase
      }
      return CMTimebaseCopySourceClock(self)!
    }
    set {
      let object = newValue as AnyObject
      if CFGetTypeID(object) == CMTimebaseGetTypeID() {
        _ = CMTimebaseSetSourceTimebase(self, object as! CMTimebase)
      } else {
        _ = CMTimebaseSetSourceClock(self, object as! CMClock)
      }
    }
  }
}

extension CMClock: @unchecked Sendable {}

extension CMClock: CMSyncProtocol {
  public func rate<T: CMSyncProtocol>(relativeTo clockOrTimebase: T) -> Double {
    return CMSyncGetRelativeRate(self, clockOrTimebase as AnyObject)
  }

  public func rateAndAnchorTime<T: CMSyncProtocol>(relativeTo clockOrTimebase: T) throws
    -> (rate: Double, anchorTime: CMTime, referenceTime: CMTime) {
    return try rateAndAnchor(of: self, relativeTo: clockOrTimebase as AnyObject)
  }

  public func convertTime<T: CMSyncProtocol>(_ time: CMTime, to clockOrTimebase: T) -> CMTime {
    return CMSyncConvertTime(time, self, clockOrTimebase as AnyObject)
  }

  public func mightDrift<T: CMSyncProtocol>(relativeTo clockOrTimebase: T) -> Bool {
    return CMSyncMightDrift(self, clockOrTimebase as AnyObject)
  }

  public var time: CMTime {
    return CMClockGetTime(self)
  }
}
