import XPC

let appendIndex: Int = XPC_ARRAY_APPEND
let array = xpc_array_create(nil, 0)
let bytes: [UInt8] = Array(0..<16)
bytes.withUnsafeBufferPointer { uuid in
    xpc_array_set_uuid(array, appendIndex, uuid.baseAddress!)
}
xpc_array_set_int64(array, appendIndex, 123)
guard appendIndex == -1,
      xpc_get_type(array) == XPC_TYPE_ARRAY,
      xpc_get_type(XPC_ERROR_CONNECTION_INVALID) == XPC_TYPE_ERROR,
      xpc_array_get_count(array) == 2,
      let uuid = xpc_array_get_uuid(array, 0),
      Array(UnsafeBufferPointer(start: uuid, count: 16)) == bytes,
      xpc_array_get_int64(array, 1) == 123 else {
    fatalError("XPC array append or singleton mismatch")
}
print("PASS XPC append index, UUID and integer array elements, and public singletons")
