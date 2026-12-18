// BNNS.Shape, BNNSScalar and BNNSNDArrayDescriptor(data:shape:) from the Accelerate overlay.
import Accelerate

let marker = "SMALLGAPS_ACCELERATE_BNNS_SHAPE_MARKER_c8f1"
var failures = 0
func check(_ ok: Bool, _ what: String) {
	print("\(ok ? "PASS" : "FAIL"): \(what)")
	if !ok { failures += 1 }
}

let vec = BNNS.Shape.vector(4)
check(vec.rank == 1 && vec.size.0 == 4 && vec.size.1 == 0 && vec.layout.rawValue == 0x10000, "vector shape")
check(vec.batchStride == 4, "vector batch stride")
let strided = BNNS.Shape.vector(4, stride: 2)
check(strided.stride.0 == 2 && strided.batchStride == 8, "strided vector spans stride * size")
let mat = BNNS.Shape.matrixRowMajor(3, 2)
check(mat.rank == 2 && mat.size.0 == 3 && mat.size.1 == 2 && mat.layout.rawValue == 0x20000 && mat.batchStride == 6, "row-major matrix")
check(BNNS.Shape.tensor4DFirstMajor(1, 2, 3, 4).layout.rawValue == 0x48001, "4D first-major layout")
check(Float.bnnsDataType.rawValue == 0x10020, "Float is BNNSDataTypeFloat32")

var storage = [Float](repeating: 1.5, count: 4)
storage.withUnsafeMutableBufferPointer { buf in
	let d = BNNSNDArrayDescriptor(data: buf, shape: .vector(4))
	check(d != nil, "descriptor for a matching buffer")
	if let d = d {
		check(d.size.0 == 4 && d.layout.rawValue == 0x10000 && d.data_type.rawValue == 0x10020 && d.data == UnsafeMutableRawPointer(buf.baseAddress), "descriptor fields")
		check(d.data_scale == 1 && d.data_bias == 0, "descriptor scale and bias")
	}
	check(BNNSNDArrayDescriptor(data: buf, shape: .vector(5)) == nil, "buffer too small for the shape gives nil")
}
check(BNNS.Shape.imageCHW(4, 3, 2).layout.rawValue == 0x30000 && BNNS.Shape.imageCHW(4, 3, 2).batchStride == 24, "image CHW layout and span")
check(BNNS.Shape.matrixColumnMajor(2, 5).layout.rawValue == 0x20001 && BNNS.Shape.matrixColumnMajor(2, 5).rank == 2, "column-major matrix")
check(BNNS.Shape.tensor3DLastMajor(2, 3, 4).layout.rawValue == 0x38000 && BNNS.Shape.tensor3DLastMajor(2, 3, 4).batchStride == 24, "3D last-major layout and span")
check(BNNS.Shape.matrixRowMajor(3, 2, stride: (1, 8)).batchStride == 48, "explicit matrix strides set the span (macOS 26.7.3: 48)")
check(BNNS.Shape.matrixRowMajor(3, 2, stride: (2, 5)).batchStride == 60, "row-major span with two strides (macOS: 60)")
check(BNNS.Shape.matrixRowMajor(3, 2, stride: (4, 0)).batchStride == 24 && BNNS.Shape.matrixRowMajor(3, 2, stride: (0, 4)).batchStride == 24, "a 0 stride is the default (macOS: 24)")
check(BNNS.Shape.matrixColumnMajor(2, 5, stride: (2, 1)).batchStride == 20, "column-major span (macOS: 20)")
check(BNNS.Shape.vector(4, stride: 3).batchStride == 12 && BNNS.Shape.vector(4).batchStride == 4, "vector span (macOS: 12 and 4)")
check(BNNS.Shape.imageCHW(4, 3, 2, stride: (1, 2, 3)).batchStride == 144, "strided image span (macOS: 144)")
check(BNNS.Shape.tensor3DLastMajor(2, 3, 4, stride: (5, 0, 0)).batchStride == 120, "strided 3D span (macOS: 120)")
check(Int32.bnnsDataType.rawValue == 0x20020 && Int8.bnnsDataType.rawValue == 0x20008 && UInt8.bnnsDataType.rawValue == 0x40008
	&& Bool.bnnsDataType.rawValue == 0x100008 && Int64.bnnsDataType.rawValue == 0x20040, "scalar data types")
var ints = [Int32](repeating: 7, count: 6)
ints.withUnsafeMutableBufferPointer { buf in
	let d = BNNSNDArrayDescriptor(data: buf, shape: .matrixRowMajor(3, 2))
	check(d != nil && d!.data_type.rawValue == 0x20020 && d!.layout.rawValue == 0x20000 && d!.size.0 == 3 && d!.size.1 == 2, "Int32 matrix descriptor")
	check(BNNSNDArrayDescriptor(data: buf, shape: .matrixRowMajor(3, 3)) == nil, "Int32 buffer too small for 3x3")
}
// Double is not a BNNSScalar in the SDK, so there is no descriptor for it.
print(marker)
exit(failures == 0 ? 0 : 1)
