import Foundation

@main
struct PoseLandmarkChecks {
    static func main() throws {
        func check(_ condition: @autoclosure () throws -> Bool) rethrows {
            let result = try condition()
            precondition(result)
        }
        func output(x: Float, y: Float, score: Float = 0.9) -> [Float] {
            Array(repeating: [y, x, score], count: 17).flatMap { $0 }
        }
        let landscape = PoseLetterbox(width: 640, height: 480)
        let portrait = PoseLetterbox(width: 480, height: 640)
        let points = try landscape.decode(output(x: 0.25, y: 0.3125))
        precondition(points.count == 17)
        precondition(abs(points[0].x - 0.25) < 0.0001)
        precondition(abs(points[0].y - 0.25) < 0.0001)
        precondition(points[0].joint == .nose && points[7].joint == .leftElbow)
        precondition(points[9].joint == .leftWrist && points[16].joint == .rightAnkle)
        let tall = try portrait.decode(output(x: 0.3125, y: 0.25))
        precondition(abs(tall[0].x - 0.25) < 0.0001 && abs(tall[0].y - 0.25) < 0.0001)
        try check(try landscape.decode(output(x: 0.5, y: 0.5, score: 0.1)).isEmpty)
        try check(try landscape.decode(output(x: .nan, y: 0.5)).isEmpty)
        try check(try landscape.decode(output(x: 0.5, y: .infinity)).isEmpty)
        try check(try landscape.decode(output(x: 0.5, y: 0.05)).isEmpty)
        try check(try portrait.decode(output(x: 0.05, y: 0.5)).isEmpty)
        try check(try landscape.decode(output(x: 0.5, y: 0.5, score: 2)).isEmpty)
        do {
            _ = try landscape.decode([0, 0, 1])
            preconditionFailure("Invalid tensor accepted")
        } catch PoseDecodeError.invalidTensor {}
        // Form angle: a knee bent to a right angle, on a frame twice as wide as it is tall.
        func mark(_ joint: PoseJoint, _ x: Double, _ y: Double, _ score: Float = 0.9) -> PoseLandmark {
            PoseLandmark(joint: joint, x: x, y: y, score: score)
        }
        let knee = Exercise.squat.formAngle!
        let bent = [mark(.leftAnkle, 0.5, 0.9), mark(.leftKnee, 0.5, 0.5), mark(.leftHip, 0.3, 0.5)]
        let right = knee.reading(bent, width: 800, height: 400)!
        precondition(right.degrees == 90 && right.x == 400 && right.y == 200 && abs(right.reach - 160) < 0.0001)
        // Normalised coordinates would read this pose as 135 degrees; the frame's pixels make it 117.
        precondition(knee.reading([mark(.leftAnkle, 0.5, 0.9), mark(.leftKnee, 0.5, 0.5), mark(.leftHip, 0.3, 0.3)],
                                  width: 800, height: 400)!.degrees == 117)
        precondition(knee.reading([mark(.leftAnkle, 0.5, 0.9), mark(.leftKnee, 0.5, 0.5), mark(.leftHip, 0.5, 0.1)],
                                  width: 800, height: 400)!.degrees == 180)
        precondition(knee.reached(100) && !knee.reached(101) && knee.reached(60))
        precondition(Exercise.legRaise.formAngle!.reached(130) && !Exercise.legRaise.formAngle!.reached(131))
        // The better seen side is read, but the right side must be clearly better to take over from the left.
        let straight = [mark(.rightAnkle, 0.6, 0.9, 0.5), mark(.rightKnee, 0.6, 0.5, 0.5), mark(.rightHip, 0.6, 0.1, 0.5)]
        precondition(knee.reading(bent + straight, width: 800, height: 400)!.degrees == 90)
        precondition(knee.reading(bent.map { mark($0.joint, $0.x, $0.y, 0.3) } + straight, width: 800, height: 400)!.degrees == 180)
        precondition(knee.reading(bent.map { mark($0.joint, $0.x, $0.y, 0.45) } + straight, width: 800, height: 400)!.degrees == 90)
        precondition(knee.reading(straight, width: 800, height: 400)!.degrees == 180)
        // No reading without all three joints of a side, for a bone of no length, or for a legacy exercise.
        precondition(knee.reading(Array(bent.dropLast()) + Array(straight.dropFirst()), width: 800, height: 400) == nil)
        precondition(knee.reading([mark(.leftAnkle, 0.5, 0.5), mark(.leftKnee, 0.5, 0.5), mark(.leftHip, 0.3, 0.5)],
                                  width: 800, height: 400) == nil)
        precondition(Exercise.bridge.formAngle == nil && Exercise.kneeRaise.formAngle == nil)
        precondition(Exercise.availableCases.allSatisfy { $0.formAngle != nil })
        precondition(PoseJoint.allCases.count == 17)
        precondition(PoseJoint.connections.allSatisfy { $0.0 != $0.1 })
        print("Pose landmark checks passed: ordering, letterbox, confidence, invalid input, no stale points, form angle")
    }
}
