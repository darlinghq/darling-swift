# Charts.framework: the Swift Charts API, drawn with the views of SwiftUI.framework (OpenSwiftUI). Included from
# overlays/OpenSwiftUI/openswiftui.cmake, which builds SwiftUI. There is one binary for macOS and Mac Catalyst: it is built
# against SwiftUI by install name, which a Catalyst process finds in /System/iOSSupport first.

set(charts_dir "${OPENSWIFTUI_DIR}/../Charts")
# -package-name is SwiftUI's: Charts builds ForEach and Anchor values through declarations of that package.
add_darling_swift_library(Charts
	FRAMEWORK
	SOURCES
		"${charts_dir}/Plottable.swift"
		"${charts_dir}/Content.swift"
		"${charts_dir}/ContentEffects.swift"
		"${charts_dir}/Overflow.swift"
		"${charts_dir}/Scrolling.swift"
		"${charts_dir}/Plots.swift"
		"${charts_dir}/Marks.swift"
		"${charts_dir}/Axes.swift"
		"${charts_dir}/AxisStyle.swift"
		"${charts_dir}/Scales.swift"
		"${charts_dir}/Modifiers.swift"
		"${charts_dir}/Chart.swift"
		"${charts_dir}/Layout.swift"
		"${charts_dir}/Render.swift"
	MODULES SwiftUI Foundation
	FLAGS ${osui_swiftui_test_flags} -package-name darling_private_swiftui
	LIBRARIES Foundation)
add_dependencies(openswiftui swiftCharts)

set(charts_ios_root "${CMAKE_INSTALL_PREFIX}/libexec/darling/System/iOSSupport/System/Library/Frameworks")
InstallSymlink("../../../../Library/Frameworks/Charts.framework" "${charts_ios_root}/Charts.framework")
