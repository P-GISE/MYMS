import Foundation

/// MoveNet's COCO ordering. Coordinates use the displayed image's top-left origin.
enum PoseJoint: Int, CaseIterable {
    case nose, leftEye, rightEye, leftEar, rightEar
    case leftShoulder, rightShoulder, leftElbow, rightElbow, leftWrist, rightWrist
    case leftHip, rightHip, leftKnee, rightKnee, leftAnkle, rightAnkle

    var title: String {
        ["얼굴", "왼눈", "오른눈", "왼귀", "오른귀", "왼어깨", "오른어깨",
         "왼팔꿈치", "오른팔꿈치", "왼손목", "오른손목", "왼골반", "오른골반",
         "왼무릎", "오른무릎", "왼발목", "오른발목"][rawValue]
    }

    static let connections: [(PoseJoint, PoseJoint)] = [
        (.leftEar, .leftEye), (.leftEye, .nose), (.nose, .rightEye), (.rightEye, .rightEar),
        (.leftShoulder, .rightShoulder), (.leftShoulder, .leftElbow), (.leftElbow, .leftWrist),
        (.rightShoulder, .rightElbow), (.rightElbow, .rightWrist),
        (.leftShoulder, .leftHip), (.rightShoulder, .rightHip), (.leftHip, .rightHip),
        (.leftHip, .leftKnee), (.leftKnee, .leftAnkle), (.rightHip, .rightKnee), (.rightKnee, .rightAnkle)
    ]
}

struct PoseLandmark {
    let joint: PoseJoint
    let x: Double
    let y: Double
    let score: Float
}

enum PoseDecodeError: Error { case invalidTensor }

struct PoseLetterbox {
    let width: Double
    let height: Double
    var side: Double { max(width, height) }
    var padX: Double { (side - width) / 2 }
    var padY: Double { (side - height) / 2 }

    func decode(_ values: [Float], threshold: Float = 0.25) throws -> [PoseLandmark] {
        guard values.count == 51, width.isFinite, height.isFinite, width > 0, height > 0,
              threshold.isFinite, (0...1).contains(threshold) else { throw PoseDecodeError.invalidTensor }
        return PoseJoint.allCases.compactMap { joint in
            let index = joint.rawValue * 3
            let y = Double(values[index]), x = Double(values[index + 1]), score = values[index + 2]
            guard x.isFinite, y.isFinite, score.isFinite, (0...1).contains(x), (0...1).contains(y),
                  score >= threshold, score <= 1 else { return nil }
            let imageX = (x * side - padX) / width
            let imageY = (y * side - padY) / height
            guard (0...1).contains(imageX), (0...1).contains(imageY) else { return nil }
            return PoseLandmark(joint: joint, x: imageX, y: imageY, score: score)
        }
    }
}

/// The joint angle the camera assist shows for an exercise, beside the angle good form reaches.
/// It is a visual reference only: repetitions are still counted from the distance sensor.
struct FormAngle {
    let title: String
    /// Degrees. The exercise's lowered (or raised) pose bends the joint at least this far.
    let reference: Double
    /// The still end, the corner and the moving end of the angle, on each side of the body.
    let left: [PoseJoint], right: [PoseJoint]

    struct Reading {
        /// The corner, in image pixels.
        let x: Double, y: Double
        /// Radians: the bearing of the still bone, and the turn from it to the moving bone.
        let from: Double, swing: Double
        /// The moving bone's length in pixels.
        let reach: Double
        var degrees: Int { Int((abs(swing) * 180 / .pi).rounded()) }
    }

    /// Whether an angle is within 10 degrees of the reference, or past it.
    func reached(_ degrees: Int) -> Bool { Double(degrees) <= reference + 10 }

    /// The angle on one side, measured in image pixels so that a frame that is not square does not skew it.
    func reading(_ landmarks: [PoseLandmark], width: Double, height: Double) -> Reading? {
        let found = Dictionary(landmarks.map { ($0.joint, $0) }) { first, _ in first }
        func seen(_ side: [PoseJoint]) -> [PoseLandmark]? {
            let ends = side.compactMap { found[$0] }
            return ends.count == 3 ? ends : nil
        }
        func weakest(_ ends: [PoseLandmark]) -> Float { ends.map(\.score).min() ?? 0 }
        let near = seen(left), far = seen(right)
        guard var side = near ?? far else { return nil }
        // The right side takes over only when it is clearly the better seen, so a front view does not hop sides.
        // ponytail: a stateless margin; keep the last side across frames if it still flickers.
        if let near, let far, weakest(far) > weakest(near) + 0.1 { side = far }
        func bone(_ end: PoseLandmark) -> (x: Double, y: Double) {
            ((end.x - side[1].x) * width, (end.y - side[1].y) * height)
        }
        let still = bone(side[0]), moving = bone(side[2]), reach = hypot(moving.x, moving.y)
        guard hypot(still.x, still.y) > 0, reach > 0 else { return nil }
        let from = atan2(still.y, still.x), turn = atan2(moving.y, moving.x) - from
        return Reading(x: side[1].x * width, y: side[1].y * height, from: from,
                       swing: atan2(sin(turn), cos(turn)), reach: reach)
    }
}

extension Exercise {
    /// The elbow for push-ups, the knee for squats and the hip for leg raises. Legacy exercises have none.
    var formAngle: FormAngle? {
        switch self {
        case .pushup:
            FormAngle(title: "팔꿈치", reference: 90, left: [.leftWrist, .leftElbow, .leftShoulder],
                      right: [.rightWrist, .rightElbow, .rightShoulder])
        case .squat:
            FormAngle(title: "무릎", reference: 90, left: [.leftAnkle, .leftKnee, .leftHip],
                      right: [.rightAnkle, .rightKnee, .rightHip])
        case .legRaise:
            FormAngle(title: "고관절", reference: 120, left: [.leftShoulder, .leftHip, .leftKnee],
                      right: [.rightShoulder, .rightHip, .rightKnee])
        case .bridge, .kneeRaise: nil
        }
    }
}
