# The sources SwiftUI.framework is built from (DARLING_BUILD_OPENSWIFTUI, see README.md), each at one commit.
#
# Entry: <name>|<git url>|<commit>|<paths>. <paths> are the only directories checked out (a sparse checkout, empty for
# the whole tree). Every commit is on the default branch of the url, none is on a personal fork: what Darling needs on
# top of them is in patches/<name>/, applied in file name order by fetch-sources.cmake, which refuses to continue when a
# patch does not apply or a checkout is not the commit named here.
#
#   OpenSwiftUI         0f791a97  upstream main, 2026-09-21 (patches/OpenSwiftUI/0009 carries DragGesture, upstream 4a8e9bd7)
#   OpenAttributeGraph  1d8e7623  upstream main
#   OpenRenderBox       ab24fe2b  upstream main
#   OpenObservation     51c52f31  upstream main, used as it is
#   OpenCoreGraphics    df5ab4c4  upstream main, used as it is
#   swift-log           9c6fb142  1.15.1, used as it is
#   swift               064859e4  tag swift-6.3.3-RELEASE: only the C++ headers of the runtime that OpenAttributeGraph and
#                                 OpenRenderBox include (the Swift toolchain on the build host is for Linux and has none)
set(OPENSWIFTUI_SOURCES
	"OpenSwiftUI|https://github.com/OpenSwiftUIProject/OpenSwiftUI.git|0f791a97a64ac82ded659fd5475876a25e2d6001|"
	"OpenAttributeGraph|https://github.com/OpenSwiftUIProject/OpenAttributeGraph.git|1d8e762338d6447c0b8c98cd08ccf1efca981e82|"
	"OpenRenderBox|https://github.com/OpenSwiftUIProject/OpenRenderBox.git|ab24fe2b42de832b4d0eecd0d395d303b884eaf1|"
	"OpenObservation|https://github.com/OpenSwiftUIProject/OpenObservation.git|51c52f318eb3278b1eaa8b724f50d1af9f9f8bae|"
	"OpenCoreGraphics|https://github.com/OpenSwiftUIProject/OpenCoreGraphics.git|df5ab4c4dcd0afc8fde978f6a0ad5228bb8aee17|"
	"swift-log|https://github.com/apple/swift-log.git|9c6fb14227f55d8f711ce3847dc2f419fb0ecacb|"
	"swift|https://github.com/swiftlang/swift.git|064859e41d68596f486c5d724401cb370f260409|include stdlib/include stdlib/public/SwiftShims stdlib/public/runtime"
)
