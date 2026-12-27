// SPDX-License-Identifier: GPL-3.0-or-later

// TipUIView and TipUIPopoverViewController of TipKit for Mac Catalyst. Needs no window: nothing is presented.
import SwiftUI
import TipKit
import UIKit

struct Full: Tip {
    var title: Text { Text("Title") }
    var message: Text? { Text("A message") }
    var image: Image? { Image(systemName: "star") }
    var actions: [Action] { Action(id: "one", title: "One") }
}
struct Plain: Tip { var title: Text { Text("Title") } }
struct Long: Tip {
    var title: Text { Text("Title") }
    var message: Text? { Text("A message that is much too long for one line of a narrow view, so it needs several lines.") }
}

final class Delegate: NSObject, UIPopoverPresentationControllerDelegate {
    var calls: [String] = []
    func presentationControllerDidDismiss(_ controller: UIPresentationController) { calls.append("did") }
    func presentationControllerWillDismiss(_ controller: UIPresentationController) { calls.append("will") }
    func presentationControllerShouldDismiss(_ controller: UIPresentationController) -> Bool {
        calls.append("should")
        return false
    }
    func adaptivePresentationStyle(for controller: UIPresentationController) -> UIModalPresentationStyle {
        calls.append("adaptive")
        return .overFullScreen
    }
}

@main struct Main {
    @MainActor static var failures = 0
    @MainActor static var checks = 0

    @MainActor static func check(_ ok: Bool, _ name: String, _ got: Any = "") {
        checks += 1
        if !ok { failures += 1 }
        print(ok ? "ok: \(name)" : "FAILED: \(name): \(got)")
        fflush(stdout)
    }

    @MainActor static func main() {
        // The datastore is not configured, so both tips are pending.
        check(Plain().status == .pending, "the tips are pending")
        let plain = TipUIView(Plain()), arrow = TipUIView(Plain(), arrowEdge: .top), full = TipUIView(Full())
        check(plain.frame == .zero, "no frame", plain.frame)
        check(plain.backgroundColor == nil && plain.imageStyle == nil, "no color and no image style")
        check(plain.cornerRadius == 16, "corner radius", plain.cornerRadius)
        check(plain.imageSize == CGSize(width: 49, height: 49), "image size", plain.imageSize)
        check(plain.viewStyle is MiniTipViewStyle, "view style", plain.viewStyle)
        check(plain.backgroundStyle is HierarchicalShapeStyle, "background style", plain.backgroundStyle)
        let size = plain.intrinsicContentSize
        check(size.width > 40 && size.height > 20, "a pending tip has a size", size)
        check(arrow.intrinsicContentSize.height == size.height + 13, "the arrow is 13 points high", arrow.intrinsicContentSize)
        check(full.intrinsicContentSize.height > size.height, "message, image and action need space", full.intrinsicContentSize)
        let fitting = full.sizeThatFits(CGSize(width: 320, height: 1000))
        check(fitting.width == 320 && fitting.height > 0, "sizeThatFits takes the width", fitting)
        full.backgroundColor = .red
        full.cornerRadius = 3
        full.imageSize = CGSize(width: 10, height: 12)
        full.imageStyle = Color.red
        check(full.backgroundColor == .red && full.cornerRadius == 3 && full.imageStyle is Color, "changed properties")
        check(full.imageSize == CGSize(width: 10, height: 12), "changed image size", full.imageSize)
        full.imageStyle = nil
        check(full.imageStyle == nil, "image style can be removed")
        full.frame = CGRect(x: 0, y: 0, width: 320, height: 200)
        full.layoutIfNeeded()
        check(!full.subviews.isEmpty, "the tip has a subview")
        #if DARLING_ONLY
        // The parts are pictures here, and macOS has its own views.
        let parts = full.subviews.first?.subviews ?? []
        let pictures = parts.compactMap { ($0 as? UIImageView)?.image ?? ($0 as? UIButton)?.image(for: []) }
        check(parts.count == 6 && pictures.count == 6, "card, image, title, message, action and close button", parts)
        check(parts.allSatisfy { full.bounds.contains($0.frame) }, "the parts are inside the card", parts.map { $0.frame })
        #endif

        let long = TipUIView(Long())
        let wide = long.sizeThatFits(CGSize(width: 1000, height: 1000)), narrow = long.sizeThatFits(CGSize(width: 150, height: 1000))
        check(narrow.height > wide.height + 20, "a narrow view is higher", "\(narrow) \(wide)")
        let container = UIView(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        long.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(long)
        NSLayoutConstraint.activate([long.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                                     long.topAnchor.constraint(equalTo: container.topAnchor),
                                     long.widthAnchor.constraint(equalToConstant: 150)])
        container.layoutIfNeeded()
        container.setNeedsLayout()
        container.layoutIfNeeded()
        check(abs(long.frame.height - narrow.height) <= 1, "Auto Layout gives the height for the width", long.frame)

        let source = UIView(frame: CGRect(x: 0, y: 0, width: 20, height: 20))
        let normal = TipUIPopoverViewController(Full(), sourceItem: source)
        let used = normal.presentationController as? UIPopoverPresentationController
        check(used?.delegate != nil && (used?.sourceItem as AnyObject?) === source, "source and delegate as UIKit reads them")
        let popover = TipUIPopoverViewController(Full(), sourceItem: source)
        let presentation = popover.popoverPresentationController
        check(popover.modalPresentationStyle == .popover, "presented as a popover")
        check((popover.sourceItem as AnyObject?) === source, "source item")
        check((presentation?.sourceItem as AnyObject?) === source, "source item of the presentation")
        check(popover.presentationDelegate == nil, "no delegate")
        check(popover.imageSize == CGSize(width: 49, height: 49) && popover.imageStyle == nil, "popover image", popover.imageSize)
        check(popover.backgroundColor?.cgColor.alpha == 0, "clear background", String(describing: popover.backgroundColor))
        check(popover.viewStyle is MiniTipViewStyle, "popover view style")
        let other = UIView()
        popover.sourceItem = other
        check((presentation?.sourceItem as AnyObject?) === other, "changed source item")

        guard let presentation, let relay = presentation.delegate else {
            check(false, "the presentation has a delegate")
            exit(1)
        }
        check(relay !== popover, "a delegate of its own")
        check(relay.presentationControllerShouldDismiss?(presentation) == true, "dismisses without a delegate")
        let delegate = Delegate()
        popover.presentationDelegate = delegate
        check(popover.presentationDelegate === delegate && presentation.delegate !== delegate, "the delegate is not the presentation's")
        check(relay.presentationControllerShouldDismiss?(presentation) == false, "the delegate decides about dismissing")
        check(relay.adaptivePresentationStyle?(for: presentation) == UIModalPresentationStyle.none, "no adaptive style")
        relay.presentationControllerWillDismiss?(presentation)
        relay.presentationControllerDidDismiss?(presentation)
        check(delegate.calls == ["should", "will", "did"], "calls of the delegate", delegate.calls)

        weak var released: TipUIPopoverViewController?
        autoreleasepool {
            let popover = TipUIPopoverViewController(Plain(), sourceItem: source)
            released = popover
        }
        check(released == nil, "a popover is released")
        print(failures == 0 ? "PASS: \(checks) checks" : "FAIL: \(failures) of \(checks)")
        exit(failures == 0 ? 0 : 1)
    }
}
