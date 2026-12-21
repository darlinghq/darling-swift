//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2014 - 2017 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//
//===----------------------------------------------------------------------===//

import SwiftShims
import SwiftOverlayShims

//===----------------------------------------------------------------------===//
// time.h
//===----------------------------------------------------------------------===//

#if os(macOS) || os(iOS) || os(watchOS) || os(tvOS) || os(visionOS) || os(Linux)

@available(SwiftStdlib 5.7, *)
extension timespec {
  @available(SwiftStdlib 5.7, *)
  public init(_ duration: Duration) {
    let comps = duration.components
    self.init(tv_sec: Int(comps.seconds),
              tv_nsec: Int(comps.attoseconds / 1_000_000_000))
  }
}

@available(SwiftStdlib 5.7, *)
extension Duration {
  @available(SwiftStdlib 5.7, *)
  public init(_ ts: timespec) {
    self = .seconds(ts.tv_sec) + .nanoseconds(ts.tv_nsec)
  }
}

@available(SwiftStdlib 5.7, *)
extension timeval {
  @available(SwiftStdlib 5.7, *)
  public init(_ duration: Duration) {
    let comps = duration.components
#if os(Linux)
  // Linux platforms define timeval as Int/Int
  self.init(tv_sec: Int(comps.seconds),
              tv_usec: Int(comps.attoseconds / 1_000_000_000_000))
#else
    // Darwin platforms define timeval as Int/Int32
    self.init(tv_sec: Int(comps.seconds),
              tv_usec: Int32(comps.attoseconds / 1_000_000_000_000))
#endif
  }
}

@available(SwiftStdlib 5.7, *)
extension Duration {
  @available(SwiftStdlib 5.7, *)
  public init(_ tv: timeval) {
    self = .seconds(tv.tv_sec) + .microseconds(tv.tv_usec)
  }
}

#endif
