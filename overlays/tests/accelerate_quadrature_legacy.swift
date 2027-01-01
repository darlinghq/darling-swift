// Copyright (C) 2026 Lubos Dolezel
import Accelerate
import Darwin

// The Swift wrapper of quadrature_integrate: both forms of the closure, every integrator and the errors.
func value(_ result: Result<(integralResult: Double, estimatedAbsoluteError: Double), Quadrature.Error>) -> Double {
    guard case .success(let success) = result else { fatalError("\(result)") }
    precondition(success.estimatedAbsoluteError >= 0 && success.estimatedAbsoluteError < 1e-6)
    return success.integralResult
}

let integrators: [Quadrature.Integrator] = [.qng, .nonAdaptive, .qag(pointsPerInterval: .fifteen, maxIntervals: 20),
    .adaptive(pointsPerInterval: .sixtyOne, maxIntervals: 20), .qags(maxIntervals: 20),
    .adaptiveWithSingularities(maxIntervals: 20)]
for integrator in integrators {
    let quadrature = Quadrature(integrator: integrator, absoluteTolerance: 1e-8, relativeTolerance: 1e-8)
    precondition(quadrature.absoluteTolerance == 1e-8 && quadrature.relativeTolerance == 1e-8)
    precondition(abs(value(quadrature.integrate(over: 0 ... 1) { x in exp(x) }) - (M_E - 1)) < 1e-12)
    let vectorized = quadrature.integrate(over: 0 ... 1) { (x: UnsafeBufferPointer<Double>, y: UnsafeMutableBufferPointer<Double>) in
        for i in 0 ..< x.count { y[i] = x[i] * x[i] }
    }
    precondition(abs(value(vectorized) - 1.0 / 3) < 1e-12)
}

let singular = Quadrature(integrator: .qags(maxIntervals: 40), absoluteTolerance: 1e-8, relativeTolerance: 1e-8)
precondition(abs(value(singular.integrate(over: 0 ... 1) { x in log(x) }) + 1) < 1e-8)
precondition(abs(value(singular.integrate(over: 0 ... .infinity) { x in exp(-x * x) }) - sqrt(.pi) / 2) < 1e-8)

func error(_ integrator: Quadrature.Integrator, _ range: ClosedRange<Double>) -> Quadrature.Error? {
    let quadrature = Quadrature(integrator: integrator, absoluteTolerance: 1e-12)
    guard case .failure(let error) = quadrature.integrate(over: range, integrand: { x in x < 0.3 ? 1 : 2 }) else { return nil }
    return error
}
guard case .integrateMaxEval? = error(.qng, 0 ... 1) else { fatalError("evaluations") }
guard case .integrateMaxEval? = error(.qag(pointsPerInterval: .fifteen, maxIntervals: 3), 0 ... 1) else { fatalError("intervals") }
guard case .invalidArgument? = error(.qng, 0 ... .infinity) else { fatalError("infinite range") }
print("PASS Swift Accelerate Quadrature")
