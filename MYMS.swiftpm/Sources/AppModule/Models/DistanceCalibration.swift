import Foundation

// 거리 기준은 운동 범위만 확인하며 전신 정자세 판정을 대신하지 않습니다.
// 모든 내부 길이 단위는 mm이고 화면에서만 cm로 변환합니다.
struct DistanceCalibration: Equatable {
    let startMM: Double
    let targetMM: Double
    let toleranceMM: Double
    let increasesDistance: Bool

    init?(exercise: Exercise, startMM: Double, targetMM: Double) {
        guard exercise.isAvailable,
              startMM.isFinite, targetMM.isFinite,
              startMM > 0, startMM <= 65535, targetMM > 0 else { return nil }
        let tolerance = exercise == .pushup ? 20.0 : 30.0
        let increasing = exercise == .legRaise
        guard (increasing ? targetMM - startMM : startMM - targetMM) > 4 * tolerance else { return nil }
        increasesDistance = increasing
        self.startMM = startMM
        self.targetMM = targetMM
        toleranceMM = tolerance
    }

    func isAtStart(_ mm: Double) -> Bool { mm.isFinite && abs(mm - startMM) <= toleranceMM }
    func isAtTarget(_ mm: Double) -> Bool {
        guard mm.isFinite, mm > 0 else { return false }
        return increasesDistance ? (abs(mm - targetMM) <= toleranceMM) : mm <= targetMM + toleranceMM
    }
    func hasDepartedStart(_ mm: Double) -> Bool {
        guard mm.isFinite, mm > 0 else { return false }
        return increasesDistance ? mm > startMM + 2 * toleranceMM : mm < startMM - 2 * toleranceMM
    }
}

/// 준비 시간이 끝난 뒤 받은 안정적인 2초 구간의 중앙값을 구합니다.
struct DistanceReferenceCapture {
    let startedAt: TimeInterval
    private var lastSampleAt: TimeInterval?
    private var samples: [Double] = []
    private(set) var error: String?
    private(set) var progress = 0.0

    init(startedAt: TimeInterval) { self.startedAt = startedAt }

    mutating func observe(_ mm: Double, at now: TimeInterval) -> Double? {
        guard error == nil else { return nil }
        guard mm.isFinite, mm > 0, mm <= 65535, now.isFinite, startedAt.isFinite,
              now >= (lastSampleAt ?? startedAt), now - (lastSampleAt ?? startedAt) <= 0.5 else {
            error = "거리값이 끊기거나 올바르지 않습니다. 센서 배치를 확인하고 다시 측정하세요."
            return nil
        }
        lastSampleAt = now
        samples.append(mm)
        progress = min(1, (now - startedAt) / 2)
        guard progress == 1 else { return nil }
        guard samples.count >= 15, let low = samples.min(), let high = samples.max(), high - low <= 20 else {
            error = "자세가 흔들리거나 측정값이 부족합니다. 자세를 고정하고 다시 측정하세요."
            return nil
        }
        return samples.sorted()[samples.count / 2]
    }
}


/// 시작 구간에서 출발해 목표 구간을 지나 시작 구간으로 복귀해야 1회입니다.
/// 출발 문턱을 허용치의 2배로 분리해 시작 위치의 작은 흔들림을 무시합니다.
struct CalibratedDistanceCounter {
    enum Result { case valid, shallow, tooFast }
    private var armed = false
    private var descentAt: TimeInterval?
    private var reachedTarget = false
    private var lastSampleAt: TimeInterval?

    mutating func observe(_ mm: Double, at now: TimeInterval, reference: DistanceCalibration) -> Result? {
        guard mm.isFinite, mm > 0, now.isFinite else { self = Self(); return nil }
        if let previous = lastSampleAt, now < previous || now - previous > 0.5 { self = Self() }
        lastSampleAt = now
        if !armed { armed = reference.isAtStart(mm); return nil }
        if reference.hasDepartedStart(mm), descentAt == nil { descentAt = now }
        if descentAt != nil && reference.isAtTarget(mm) { reachedTarget = true }
        guard reference.isAtStart(mm), let start = descentAt else { return nil }
        let result: Result = now - start >= 0.5 ? (reachedTarget ? .valid : .shallow) : .tooFast
        descentAt = nil
        reachedTarget = false
        return result
    }
}
