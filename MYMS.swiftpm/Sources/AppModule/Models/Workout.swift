import Foundation

enum Exercise: String, Codable, CaseIterable {
    case pushup = "푸시업", squat = "스쿼트", legRaise = "레그레이즈"
    // Retain legacy cases solely for decoding existing plans and exercise history.
    case bridge = "힙 브리지", kneeRaise = "앉아서 무릎 들기"

    static let availableCases: [Exercise] = [.pushup, .squat, .legRaise]
    var isAvailable: Bool { Self.availableCases.contains(self) }
    // Enable cloud upload only after the new exercise is registered on the server.
    var supportsCloudSync: Bool { self != .legRaise }

    var cloudCode: String {
        switch self {
        case .pushup: "pushup"
        case .squat: "squat"
        case .legRaise: "leg-raise"
        case .bridge: "bridge"
        case .kneeRaise: "knee-raise"
        }
    }

    var symbol: String {
        switch self {
        case .pushup: "figure.strengthtraining.traditional"
        case .squat: "figure.strengthtraining.functional"
        case .legRaise: "figure.core.training"
        case .bridge: "figure.cooldown"
        case .kneeRaise: "figure.core.training"
        }
    }

    var returnDepth: Double { self == .pushup ? 0.15 : 0.10 }

    func depth(for level: Level) -> Double {
        let thresholds: [Double]
        switch self {
        case .pushup: thresholds = [0.35, 0.50, 0.65]
        case .squat: thresholds = [0.20, 0.30, 0.45]
        case .legRaise, .bridge, .kneeRaise: thresholds = [0.15, 0.25, 0.35]
        }
        return thresholds[level.rawValue - 1]
    }

    var placement: String {
        switch self {
        case .pushup: "센서를 가슴 바로 아래 바닥에 놓고 위를 향하게 하세요."
        case .squat: "센서를 엉덩이 바로 아래 바닥에 놓고 위를 향하게 하세요. 발이나 다리가 센서 앞을 가리지 않게 위치를 맞추세요."
        case .legRaise: "바닥의 허벅지 아래에 센서를 고정하고 위로 향하게 하세요. 다리를 낮춘 자세와 들어 올린 자세 모두 허벅지를 계속 읽는 위치를 찾으세요. 센서에 몸이 닿지 않게 하세요."
        case .bridge: "센서를 고정 거치대에 달아 골반 바로 위에서 아래를 향하게 하세요. 골반을 들어 올렸을 때 센서와 닿지 않을 만큼 공간을 확보하세요."
        case .kneeRaise: "센서를 고정 거치대에 달아 들어 올릴 다리의 무릎 가까운 허벅지 위에서 아래를 향하게 하세요. 세트마다 한쪽 다리만 측정하고, 반대쪽은 센서 위치를 옮긴 뒤 새 세트에서 진행하세요."
        }
    }

    var measurementNote: String? {
        switch self {
        case .pushup: nil
        case .squat: "스쿼트는 센서와 몸 사이가 멀어 거리 측정이 끊길 수 있어 실측이 필요합니다."
        case .legRaise: "바닥 센서는 다리가 시야에서 벗어나면 측정하지 못합니다. 두 보정 자세와 그 사이에서 거리 수신이 유지되는지 먼저 확인하세요. 계획과 기록은 현재 이 기기에 저장합니다."
        case .bridge, .kneeRaise: "난이도별 기준은 초기값입니다. 거치 높이에 따라 같은 동작의 거리 변화 비율이 달라지므로 설치 후 실측이 필요합니다."
        }
    }

    var steps: [String] {
        switch self {
        case .pushup: [
            "손을 어깨너비 정도로 짚고 팔을 펴세요. 무릎을 바닥에 대고 시작해도 됩니다.",
            "팔꿈치를 굽혀 가슴을 센서 쪽으로 내리세요.",
            "바닥을 밀어 가슴을 처음 높이로 되돌리세요."
        ]
        case .squat: [
            "발을 어깨너비 정도로 벌리고 엉덩이가 센서 위에 오도록 서세요.",
            "엉덩이를 뒤로 보내며 무릎을 굽히세요. 무릎은 발끝 방향을 향하게 하세요.",
            "발바닥으로 바닥을 밀며 처음 선 자세로 돌아오세요."
        ]
        case .legRaise: [
            "등을 대고 누워 몸통과 골반을 고정하고 다리를 낮춘 자세에서 시작하세요.",
            "허리가 들리지 않는 범위에서 양다리를 천천히 들어 올리세요. 센서가 허벅지를 계속 읽는 범위로 보정하세요.",
            "다리를 천천히 시작 높이로 되돌리세요. 센서나 바닥에 다리를 부딪치지 않게 하세요."
        ]
        case .bridge: [
            "등을 대고 누워 무릎을 굽히고 발바닥을 바닥에 붙이세요.",
            "발바닥으로 바닥을 누르며 골반을 센서 쪽으로 들어 올리세요.",
            "골반을 천천히 내려 처음 자세로 돌아오세요."
        ]
        case .kneeRaise: [
            "흔들리지 않는 의자에 앉아 두 발을 바닥에 두세요.",
            "몸통을 고정하고 한쪽 무릎을 굽힌 채 허벅지를 센서 쪽으로 들어 올리세요.",
            "발을 천천히 바닥으로 내려 처음 자세로 돌아오세요."
        ]
        }
    }
}

enum Level: Int, Codable, CaseIterable {
    case easy = 1, normal, deep
    var title: String { ["초급", "중급", "상급"][rawValue - 1] }
}

struct Workout: Codable, Identifiable, Equatable {
    var id = UUID()
    var exercise = Exercise.pushup
    var level = Level.normal
    var target = 10
    var sets = 3
    var rest = 30

    var isValid: Bool { (1...100).contains(target) && (1...10).contains(sets) && (5...300).contains(rest) }

    var cloudFields: [String: Any] {
        ["exercise_slug": exercise.cloudCode, "level": level.rawValue, "target_reps": target,
         "target_sets": sets, "rest_seconds": rest]
    }
}

struct WorkoutRecord: Codable, Identifiable {
    static let simulationSource = "센서 없이 시연"
    var id = UUID()
    var workout: Workout
    var date = Date()
    var reps: Int
    var sets: Int
    var seconds: Int
    var note = ""
    var points: Int
    var environment: SensorEnvironment? = nil
    var measurementSource: String? = nil

    var isSimulation: Bool { measurementSource == Self.simulationSource }
    var isIMUTest: Bool { measurementSource == "IMU 동작 테스트" }
    var isLocalOnly: Bool { isSimulation || isIMUTest || !workout.exercise.supportsCloudSync }

    /// Bounds protect legacy history as well as server rows from overflow/corrupt values.
    /// Completion performs the stricter per-workout rep/set consistency checks.
    var hasSafeStoredValues: Bool {
        workout.isValid && (0...1000).contains(reps) && (0...workout.sets).contains(sets)
            && (0..<(Int.max / 2)).contains(seconds) && (0...300).contains(points) && (!isSimulation || points == 0)
            && date.timeIntervalSinceReferenceDate.isFinite && (Date.distantPast...Date.distantFuture).contains(date)
    }
}

// References describe range of motion, not a complete posture assessment.
struct DistanceCalibration: Equatable {
    let topMM: Double
    let bottomMM: Double
    let toleranceMM: Double
    let increasesDistance: Bool

    init?(exercise: Exercise, topMM: Double, bottomMM: Double) {
        guard exercise.isAvailable,
              topMM.isFinite, bottomMM.isFinite,
              topMM > 0, topMM <= 65535, bottomMM > 0 else { return nil }
        let tolerance = exercise == .pushup ? 20.0 : 30.0
        let increasing = exercise == .legRaise
        guard (increasing ? bottomMM - topMM : topMM - bottomMM) > 4 * tolerance else { return nil }
        increasesDistance = increasing
        self.topMM = topMM
        self.bottomMM = bottomMM
        toleranceMM = tolerance
    }

    func isAtTop(_ mm: Double) -> Bool { mm.isFinite && abs(mm - topMM) <= toleranceMM }
    func isAtBottom(_ mm: Double) -> Bool {
        guard mm.isFinite, mm > 0 else { return false }
        return increasesDistance ? (abs(mm - bottomMM) <= toleranceMM) : mm <= bottomMM + toleranceMM
    }
    func hasDepartedTop(_ mm: Double) -> Bool {
        guard mm.isFinite, mm > 0 else { return false }
        return increasesDistance ? mm > topMM + 2 * toleranceMM : mm < topMM - 2 * toleranceMM
    }
}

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


struct CalibratedDistanceCounter {
    enum Result { case valid, shallow, tooFast }
    private var armed = false
    private var descentAt: TimeInterval?
    private var reachedBottom = false
    private var lastSampleAt: TimeInterval?

    mutating func observe(_ mm: Double, at now: TimeInterval, reference: DistanceCalibration) -> Result? {
        guard mm.isFinite, mm > 0, now.isFinite else { self = Self(); return nil }
        if let previous = lastSampleAt, now < previous || now - previous > 0.5 { self = Self() }
        lastSampleAt = now
        if !armed { armed = reference.isAtTop(mm); return nil }
        if reference.hasDepartedTop(mm), descentAt == nil { descentAt = now }
        if descentAt != nil && reference.isAtBottom(mm) { reachedBottom = true }
        guard reference.isAtTop(mm), let start = descentAt else { return nil }
        let result: Result = now - start >= 0.5 ? (reachedBottom ? .valid : .shallow) : .tooFast
        descentAt = nil
        reachedBottom = false
        return result
    }
}
