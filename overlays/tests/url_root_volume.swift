import Foundation

let root = URL(fileURLWithPath: "/", isDirectory: true)
let devices = URL(fileURLWithPath: "/dev", isDirectory: true)
let rootVolume = try root.resourceValues(forKeys: [.volumeIsRootFileSystemKey])
let deviceVolume = try devices.resourceValues(forKeys: [.volumeIsRootFileSystemKey])
let unrelated = try root.resourceValues(forKeys: [.volumeIsLocalKey])

precondition(rootVolume.volumeIsRootFileSystem == true)
precondition(deviceVolume.volumeIsRootFileSystem == false)
precondition(unrelated.volumeIsRootFileSystem == nil)

print("PASS root volume, device mount and unrequested property")
