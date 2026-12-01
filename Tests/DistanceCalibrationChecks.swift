import Foundation

@main struct DistanceCalibrationChecks {
    static func main() {
        let reference = DistanceCalibration(exercise: .squat, topMM: 800, bottomMM: 420)!
        assert(reference.toleranceMM == 30)
        assert(reference.isAtTop(770) && reference.isAtTop(830))
        assert(!reference.isAtTop(769) && !reference.isAtTop(831))
        assert(reference.isAtBottom(450) && !reference.isAtBottom(451))
        assert(reference.isAtBottom(380) && !reference.isAtBottom(0))
        assert(!reference.hasDepartedTop(740) && reference.hasDepartedTop(739))
        assert(DistanceCalibration(exercise: .pushup, topMM: 400, bottomMM: 100)!.toleranceMM == 20)
        assert(DistanceCalibration(exercise: .squat, topMM: 500, bottomMM: 400) == nil)
        assert(DistanceCalibration(exercise: .squat, topMM: .nan, bottomMM: 200) == nil)
        assert(DistanceCalibration(exercise: .bridge, topMM: 500, bottomMM: 100) == nil)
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
        let leg = DistanceCalibration(exercise: .legRaise, topMM: 100, bottomMM: 300)!
        assert(leg.toleranceMM == 30)
        assert(leg.hasDepartedTop(161) && !leg.hasDepartedTop(160))
        assert(leg.isAtBottom(270) && !leg.isAtBottom(269))
        assert(!leg.isAtBottom(1200))
        var legCounter = CalibratedDistanceCounter()
        for (mm,time) in [(100.0,0.0),(180,0.2),(300,0.4),(180,0.6)] {
            assert(legCounter.observe(mm, at: time, reference: leg) == nil)
        }
        assert(legCounter.observe(100, at: 0.8, reference: leg) == .valid)
        assert(DistanceCalibration(exercise: .legRaise, topMM: 300, bottomMM: 100) == nil)
        print("Distance calibration checks passed")
    }
}
