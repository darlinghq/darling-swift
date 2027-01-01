// Declarations of SwiftUI's public interface that applications import and OpenSwiftUI does not have, written for
// Darling from Apple's public documentation. They are part of the module itself, so that their symbols are the ones
// an application binds.

@available(OpenSwiftUI_v1_0, *)
public struct InsetGroupedListStyle: ListStyle {
	public init() {}
}

@available(OpenSwiftUI_v2_0, *)
extension ToolbarItemPlacement {
	public static var cancellationAction: ToolbarItemPlacement { .navigation }
	public static var principal: ToolbarItemPlacement { .automatic }
}
