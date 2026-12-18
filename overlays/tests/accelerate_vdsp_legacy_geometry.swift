// Copyright (C) 2026 Lubos Dolezel
import Accelerate

let horizontal: [Float] = [3, 5]
let vertical: [Float] = [4, 12]
precondition(vDSP.hypot(horizontal, vertical) == [5, 13])
precondition(vDSP.dot(horizontal, vertical) == 72)
precondition(vDSP.distanceSquared(horizontal, vertical) == 50)

let lookup: [Double] = [2, 10, 18, 30]
let control: [Double] = [0.25, 2.5]
precondition(vDSP.linearInterpolate(elementsOf: lookup, using: control) == [4, 24])
print("PASS Swift Accelerate vDSP geometry and interpolation")
