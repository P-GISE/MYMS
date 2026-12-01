import Foundation

@main struct DistanceCalibrationChecks {
    static func main() {
        let reference = DistanceCalibration(exercise: .squat, startMM: 800, targetMM: 420)!
        assert(reference.toleranceMM == 30)
        assert(reference.isAtStart(770) && reference.isAtStart(830))
        assert(!reference.isAtStart(769) && !reference.isAtStart(831))
        assert(reference.isAtTarget(450) && !reference.isAtTarget(451))
        assert(reference.isAtTarget(380) && !reference.isAtTarget(0))
        assert(!reference.hasDepartedStart(740) && reference.hasDepartedStart(739))
        assert(DistanceCalibration(exercise: .pushup, startMM: 400, targetMM: 100)!.toleranceMM == 20)
        assert(DistanceCalibration(exercise: .squat, startMM: 500, targetMM: 400) == nil)
        assert(DistanceCalibration(exercise: .squat, startMM: .nan, targetMM: 200) == nil)
        assert(DistanceCalibration(exercise: .bridge, startMM: 500, targetMM: 100) == nil)
        var capture = DistanceReferenceCapture(startedAt: 0)
        for i in 0..<20 { assert(capture.observe(800 + Double(i % 3), at: Double(i)/10) == nil) }
        assert(capture.observe(801, at: 2) == 801)
        assert(capture.error == nil)
        var missing = DistanceReferenceCapture(startedAt: 0)
        assert(missing.observe(0, at: 0.1) == nil && missing.error != nil)
        var gap = DistanceReferenceCapture(startedAt: 0)
        _ = gap.observe(800, at: 0)
        assert(gap.observe(800, at: 0.6) == nil && gap.error != nil)
        var unstable = DistanceReferenceCapture(startedAt: 0)
        for i in 0...20 { _ = unstable.observe(i % 2 == 0 ? 800 : 830, at: Double(i)/10) }
        assert(unstable.error != nil)
        var counter = CalibratedDistanceCounter()
        let movement: [(Double, Double)] = [(800,0), (700,0.2), (420,0.4), (700,0.6), (800,0.8)]
        for (mm,time) in movement.dropLast() { assert(counter.observe(mm, at: time, reference: reference) == nil) }
        assert(counter.observe(800, at: 0.8, reference: reference) == .valid)
        assert(counter.observe(800, at: 0.9, reference: reference) == nil)
        _ = counter.observe(700, at: 1.1, reference: reference)
        _ = counter.observe(550, at: 1.4, reference: reference)
        assert(counter.observe(800, at: 1.7, reference: reference) == .shallow)
        _ = counter.observe(700, at: 1.8, reference: reference)
        _ = counter.observe(420, at: 1.9, reference: reference)
        assert(counter.observe(800, at: 2.0, reference: reference) == .tooFast)
        // A long sample gap must not complete an old descent.
        _ = counter.observe(700, at: 2.2, reference: reference)
        _ = counter.observe(420, at: 2.4, reference: reference)
        assert(counter.observe(800, at: 3.5, reference: reference) == nil)
        let leg = DistanceCalibration(exercise: .legRaise, startMM: 100, targetMM: 300)!
        assert(leg.toleranceMM == 30)
        assert(leg.hasDepartedStart(161) && !leg.hasDepartedStart(160))
        assert(leg.isAtTarget(270) && !leg.isAtTarget(269))
        assert(!leg.isAtTarget(1200))
        var legCounter = CalibratedDistanceCounter()
        for (mm,time) in [(100.0,0.0),(180,0.2),(300,0.4),(180,0.6)] {
            assert(legCounter.observe(mm, at: time, reference: leg) == nil)
        }
        assert(legCounter.observe(100, at: 0.8, reference: leg) == .valid)
        assert(DistanceCalibration(exercise: .legRaise, startMM: 300, targetMM: 100) == nil)
        print("Distance calibration checks passed")
    }
}
