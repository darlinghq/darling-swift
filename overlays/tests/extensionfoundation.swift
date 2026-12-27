// SPDX-License-Identifier: Apache-2.0
// ExtensionFoundation: AppExtension and AppExtensionConfiguration, conformed to the way an extension's main type does.
// Marker: SWIFTOVL-EXTENSIONFOUNDATION-7B2E
import Darwin
import Foundation
import ExtensionFoundation

let marker = "SWIFTOVL-EXTENSIONFOUNDATION-7B2E"
var failures = 0
setvbuf(stdout, nil, _IONBF, 0)
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

var image = Dl_info()
if let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "$s19ExtensionFoundation03AppA0Mp"), dladdr(symbol, &image) != 0 {
    print("LOADED: \(marker): \(String(cString: image.dli_fname))")
}

// A configuration with state: it serves only the connections of one service.
struct ServiceConfiguration: AppExtensionConfiguration {
    let serviceName: String
    func accept(connection: NSXPCConnection) -> Bool { connection.serviceName == serviceName }
}

struct EditorExtension: AppExtension {
    var configuration: ServiceConfiguration { ServiceConfiguration(serviceName: "org.darling.test.editor") }
    init() {}
}

// The extension is created by its protocol alone, as the framework's entry point does.
func makeConfiguration<E: AppExtension>(_ type: E.Type) -> E.Configuration {
    MainActor.assumeIsolated { E().configuration }
}

let configuration = makeConfiguration(EditorExtension.self)
check(configuration.serviceName == "org.darling.test.editor", "the associated Configuration is the declared type")
check(configuration.accept(connection: NSXPCConnection(serviceName: "org.darling.test.editor")), "a connection to the served service is accepted")
check(!configuration.accept(connection: NSXPCConnection(serviceName: "org.darling.test.other")), "a connection to another service is refused")

// The configuration protocol is also used on its own, through an existential.
let erased: any AppExtensionConfiguration = configuration
check(erased.accept(connection: NSXPCConnection(serviceName: "org.darling.test.editor")), "the existential dispatches to the conformer")

// A configuration that ignores the connection.
struct OpenConfiguration: AppExtensionConfiguration {
    func accept(connection: NSXPCConnection) -> Bool { true }
}
struct OpenExtension: AppExtension {
    var configuration: OpenConfiguration { OpenConfiguration() }
    init() {}
}
check(makeConfiguration(OpenExtension.self).accept(connection: NSXPCConnection(serviceName: "any")), "a second conformer with its own Configuration")

// Private names that System Settings links, looked up at run time.
for (name, coding) in [("_EXExtensionIdentity", true), ("_EXQuery", true), ("_EXQueryController", false)] {
    let type: AnyClass? = NSClassFromString(name)
    check(type.flatMap { class_getSuperclass($0) } == NSObject.self, "\(name) exists and descends from NSObject")
    check(type.map { class_conformsToProtocol($0, NSSecureCoding.self) } == coding, "\(name) \(coding ? "supports" : "has no") secure coding")
}
let domain = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "EXExtensionKitErrorDomain")?.assumingMemoryBound(to: NSString.self).pointee
check(domain == "com.apple.extensionKit.errorDomain", "EXExtensionKitErrorDomain")

// The private query that Freeform imports answers at once, with no extension.
var answer: Int?
for await identities in _AppExtensionQuery(extensionPointIdentifier: "org.darling.test.none").results {
    answer = identities.count
    break
}
check(answer == 0, "_AppExtensionQuery gives an empty set")

print(failures == 0 ? "PASS: \(marker)" : "FAILED: \(marker): \(failures)")
exit(failures == 0 ? 0 : 1)
