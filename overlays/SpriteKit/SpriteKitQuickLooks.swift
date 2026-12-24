//===----------------------------------------------------------*- swift -*-===//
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

// Generated from swift-5.2.2-RELEASE (apple/swift d66af1642915) stdlib/public/Darwin/SpriteKit/SpriteKitQuickLooks.swift.gyb by
// utils/gyb.py --line-directive ''.



extension SKShapeNode : _CustomPlaygroundQuickLookable {
  @available(*, deprecated, message: "SKShapeNode.customPlaygroundQuickLook will be removed in a future Swift version")
  public var customPlaygroundQuickLook: PlaygroundQuickLook {
    let data = (self as AnyObject)._copyImageData?() as Data?

    // we could send a Raw, but I don't want to make a copy of the
    // bytes for no good reason make an NSImage out of them and
    // send that
#if os(macOS)
    let image = data.flatMap(NSImage.init(data:)) ?? NSImage()
#elseif os(iOS) || os(watchOS) || os(tvOS)
    let image = data.flatMap(UIImage.init(data:)) ?? UIImage() 
#endif

    return .sprite(image)
  }
}

extension SKSpriteNode : _CustomPlaygroundQuickLookable {
  @available(*, deprecated, message: "SKSpriteNode.customPlaygroundQuickLook will be removed in a future Swift version")
  public var customPlaygroundQuickLook: PlaygroundQuickLook {
    let data = (self as AnyObject)._copyImageData?() as Data?

    // we could send a Raw, but I don't want to make a copy of the
    // bytes for no good reason make an NSImage out of them and
    // send that
#if os(macOS)
    let image = data.flatMap(NSImage.init(data:)) ?? NSImage()
#elseif os(iOS) || os(watchOS) || os(tvOS)
    let image = data.flatMap(UIImage.init(data:)) ?? UIImage() 
#endif

    return .sprite(image)
  }
}

extension SKTextureAtlas : _CustomPlaygroundQuickLookable {
  @available(*, deprecated, message: "SKTextureAtlas.customPlaygroundQuickLook will be removed in a future Swift version")
  public var customPlaygroundQuickLook: PlaygroundQuickLook {
    let data = (self as AnyObject)._copyImageData?() as Data?

    // we could send a Raw, but I don't want to make a copy of the
    // bytes for no good reason make an NSImage out of them and
    // send that
#if os(macOS)
    let image = data.flatMap(NSImage.init(data:)) ?? NSImage()
#elseif os(iOS) || os(watchOS) || os(tvOS)
    let image = data.flatMap(UIImage.init(data:)) ?? UIImage() 
#endif

    return .sprite(image)
  }
}

extension SKTexture : _CustomPlaygroundQuickLookable {
  @available(*, deprecated, message: "SKTexture.customPlaygroundQuickLook will be removed in a future Swift version")
  public var customPlaygroundQuickLook: PlaygroundQuickLook {
    let data = (self as AnyObject)._copyImageData?() as Data?

    // we could send a Raw, but I don't want to make a copy of the
    // bytes for no good reason make an NSImage out of them and
    // send that
#if os(macOS)
    let image = data.flatMap(NSImage.init(data:)) ?? NSImage()
#elseif os(iOS) || os(watchOS) || os(tvOS)
    let image = data.flatMap(UIImage.init(data:)) ?? UIImage() 
#endif

    return .sprite(image)
  }
}
