// NSStoryboard's generic creator-based instantiation, written from the public AppKit Swift declarations.
// The creator closure becomes the NSStoryboardControllerCreator block of -instantiateInitialControllerWithCreator:
// and -instantiateControllerWithIdentifier:creator:. A nil creator calls the plain method. Darling's AppKit
// raises NSInvalidArgumentException for a non-nil creator (its nib decoder cannot hand the scene's coder to a block
// yet); that behaviour comes from the framework, not from this overlay.

@_exported import AppKit
import Foundation

extension NSStoryboard {
    @available(macOS 10.15, *)
    public func instantiateInitialController<Controller>(
        creator: ((NSCoder) -> Controller?)? = nil
    ) -> Controller? where Controller: NSViewController {
        return _instantiateInitial(creator: creator)
    }

    @available(macOS 10.15, *)
    public func instantiateInitialController<Controller>(
        creator: ((NSCoder) -> Controller?)? = nil
    ) -> Controller? where Controller: NSWindowController {
        return _instantiateInitial(creator: creator)
    }

    @available(macOS 10.15, *)
    public func instantiateController<Controller>(
        identifier: NSStoryboard.SceneIdentifier,
        creator: ((NSCoder) -> Controller?)? = nil
    ) -> Controller where Controller: NSViewController {
        return _instantiate(identifier: identifier, creator: creator)
    }

    @available(macOS 10.15, *)
    public func instantiateController<Controller>(
        identifier: NSStoryboard.SceneIdentifier,
        creator: ((NSCoder) -> Controller?)? = nil
    ) -> Controller where Controller: NSWindowController {
        return _instantiate(identifier: identifier, creator: creator)
    }

    // The Objective-C methods share their Swift names with the overloads above, so they are reached by selector.
    private func _instantiateInitial<Controller: NSObject>(creator: ((NSCoder) -> Controller?)?) -> Controller? {
        let result: Unmanaged<AnyObject>?
        if let creator = creator {
            result = perform(Selector(("instantiateInitialControllerWithCreator:")), with: _block(creator))
        } else {
            result = perform(Selector(("instantiateInitialController")))
        }
        return result?.takeUnretainedValue() as? Controller
    }

    private func _instantiate<Controller: NSObject>(
        identifier: NSStoryboard.SceneIdentifier, creator: ((NSCoder) -> Controller?)?
    ) -> Controller {
        let result: Unmanaged<AnyObject>?
        if let creator = creator {
            result = perform(Selector(("instantiateControllerWithIdentifier:creator:")), with: identifier, with: _block(creator))
        } else {
            result = perform(Selector(("instantiateControllerWithIdentifier:")), with: identifier)
        }
        return result!.takeUnretainedValue() as! Controller
    }

    private func _block<Controller: NSObject>(_ creator: @escaping (NSCoder) -> Controller?) -> AnyObject {
        let block: @convention(block) (NSCoder?) -> AnyObject? = { coder in coder.flatMap { creator($0) } }
        return unsafeBitCast(block, to: AnyObject.self)
    }
}
