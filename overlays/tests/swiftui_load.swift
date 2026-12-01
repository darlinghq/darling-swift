import Foundation
let path = "/System/Library/Frameworks/SwiftUI.framework/Versions/A/SwiftUI"
setvbuf(stdout, nil, _IOLBF, 0)
for (name, mode) in [("RTLD_LAZY", RTLD_LAZY), ("RTLD_NOW", RTLD_NOW)] {
    if let h = dlopen(path, mode) {
        print("dlopen(\(name)): loaded"); dlclose(h)
    } else {
        print("dlopen(\(name)): NULL, dlerror: \(String(cString: dlerror()))")
    }
}
print("probe survived")
