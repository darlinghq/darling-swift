import XPC

let key: UnsafePointer<CChar> = XPC_ERROR_KEY_DESCRIPTION
precondition(key == XPC_ERROR_KEY_DESCRIPTION)
precondition(String(cString: key) == "XPCErrorDescription")

guard let description = xpc_dictionary_get_string(XPC_ERROR_CONNECTION_INVALID, key),
      !String(cString: description).isEmpty else {
    fatalError("The XPC error description key did not resolve on the connection error")
}

print("PASS XPC error description key and stable borrowed storage")
