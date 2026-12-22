// Copyright (C) 2026 Lubos Dolezel
import Accelerate

var values = Array(repeating: -1 as Float, count: 12)
values.withUnsafeMutableBufferPointer { buffer in
    let shape = BNNS.Shape.vector(4, stride: 3)
    precondition(shape.rank == 1 && shape.size.0 == 4 && shape.stride.0 == 3)
    precondition(shape.layout == BNNSDataLayoutVector)
    precondition(shape.batchStride == 12)

    guard var descriptor = BNNSNDArrayDescriptor(data: buffer, shape: shape) else {
        fatalError("Expected the complete strided buffer to be accepted")
    }
    precondition(descriptor.data == UnsafeMutableRawPointer(buffer.baseAddress))
    precondition(descriptor.data_type == BNNSDataTypeFloat32)
    precondition(descriptor.flags.rawValue == 0 && descriptor.data_scale == 1 && descriptor.data_bias == 0)
    precondition(descriptor.size.0 == 4 && descriptor.stride.0 == 3)
    let short = UnsafeMutableBufferPointer(start: buffer.baseAddress, count: 10)
    precondition(BNNSNDArrayDescriptor(data: short, shape: shape) == nil)
    precondition(BNNSNDArrayDescriptor(data: buffer, shape: .vector(4)) == nil)

    guard let generator = BNNSCreateRandomGenerator(BNNSRandomGeneratorMethodAES_CTR, nil) else {
        fatalError("BNNS could not create a random generator")
    }
    defer { BNNSDestroyRandomGenerator(generator) }
    precondition(BNNSRandomFillUniformFloat(generator, &descriptor, 2, 4) == 0)
    let written = (0..<4).map { buffer[$0 * 3] }
    precondition(written.allSatisfy { (2...4).contains($0) })
    precondition((0..<12).filter { $0 % 3 != 0 }.allSatisfy { buffer[$0] == -1 })
}

var matrix = Array(repeating: 0 as Int16, count: 6)
matrix.withUnsafeMutableBufferPointer { buffer in
    let shape = BNNS.Shape.matrixRowMajor(2, 3)
    guard let descriptor = BNNSNDArrayDescriptor(data: buffer, shape: shape) else {
        fatalError("Expected the dense row-major buffer to be accepted")
    }
    precondition(descriptor.layout == BNNSDataLayoutRowMajorMatrix)
    precondition(descriptor.size.0 == 2 && descriptor.size.1 == 3)
    precondition(descriptor.stride.0 == 0 && descriptor.stride.1 == 0)
    precondition(descriptor.data_type == BNNSDataTypeInt16)
}
print("PASS Swift Accelerate BNNS descriptor")
