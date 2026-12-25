import Foundation
setvbuf(stdout, nil, _IOLBF, 0)
for path in [
    "/System/Library/Frameworks/SwiftUICore.framework/Versions/A/SwiftUICore",
    "/System/Library/Frameworks/SwiftUI.framework/Versions/A/SwiftUI",
] {
    for (name, mode) in [("RTLD_LAZY", RTLD_LAZY), ("RTLD_NOW", RTLD_NOW)] {
        if let h = dlopen(path, mode) {
            print("\(path) dlopen(\(name)): loaded"); dlclose(h)
        } else {
            print("\(path) dlopen(\(name)): NULL, dlerror: \(String(cString: dlerror()))")
        }
    }
}
print("probe survived")
