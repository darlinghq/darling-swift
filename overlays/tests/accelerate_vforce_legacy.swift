// Copyright (C) 2026 Lubos Dolezel
import Accelerate

let samples: [Float] = [-0.5, 0, 0.5]
precondition(vForce.sinPi(samples) == [-1, 0, 1])

let doubles: [Double] = [0, 1, 4]
let squares = vForce.sqrt(doubles)
precondition(squares == [0, 1, 2])

print("PASS Swift Accelerate vForce")
