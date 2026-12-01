import XCTest
@testable import MYMS

final class WorkoutPreparationTests: XCTestCase {
    @MainActor func testUnexpectedSensorLossWarnsButManualDisconnectStaysQuiet() {
        let coach = Coach()
        defer { coach.stopConnection() }
        coach.reportSensorConnectionIssue()
        XCTAssertEqual(coach.workoutWarning, .sensorConnection)
        coach.disconnectDevice()
        XCTAssertNil(coach.workoutWarning)
        coach.reportSensorConnectionIssue()
        XCTAssertNil(coach.workoutWarning, "Late callbacks after user disconnect must stay quiet")
    }

    @MainActor func testCountingFailureWarningCanBeDismissedAndSimulationDoesNotWarn() {
        let coach = Coach()
        defer { coach.stopConnection() }
        coach.reportCountingFailure("목표 범위 미달")
        XCTAssertEqual(coach.workoutWarning, .countingFailed("목표 범위 미달"))
        coach.dismissWorkoutWarning()
        XCTAssertNil(coach.workoutWarning)
        coach.setSimulation(true)
        coach.reportCountingFailure("목표 범위 미달")
        coach.reportSensorConnectionIssue()
        XCTAssertNil(coach.workoutWarning)
    }

    @MainActor func testOnlyPushupAndSquatAreAvailableWithoutBreakingLegacyRecords() throws {
        XCTAssertEqual(Exercise.availableCases, [.pushup, .squat, .legRaise])
        XCTAssertEqual(try JSONDecoder().decode(Exercise.self, from: Data("\"힙 브리지\"".utf8)), .bridge)
        let coach = Coach()
        defer { coach.stopConnection() }
        var legacy = Workout()
        legacy.exercise = .kneeRaise
        coach.select(legacy)
        XCTAssertFalse(coach.hasSelectedWorkout)
    }

    @MainActor func testPersonalDistanceReferenceIsOnlyRequiredForRealPushupsAndSquats() {
        let coach = Coach()
        defer { coach.stopConnection() }
        coach.select(Workout())
        XCTAssertTrue(coach.requiresPersonalDistanceCalibration)
        XCTAssertFalse(coach.canCaptureDistanceReference)
        coach.setSimulation(true)
        XCTAssertFalse(coach.requiresPersonalDistanceCalibration)
        XCTAssertFalse(coach.canCaptureDistanceReference)
        coach.setSimulation(false)
        coach.setMeasurementMode(.acceleration)
        XCTAssertFalse(coach.requiresPersonalDistanceCalibration)
        coach.setMeasurementMode(.distance)
        var other = Workout()
        other.exercise = .bridge
        coach.select(other)
        XCTAssertEqual(coach.workout.exercise, .pushup, "Removed exercises cannot replace a selected plan")
    }

    func testPersonalDistanceReferenceRejectsSmallExcursionAndCountsOnlyFullReturn() {
        XCTAssertNil(DistanceCalibration(exercise: .squat, topMM: 600, bottomMM: 500))
        let reference = DistanceCalibration(exercise: .squat, topMM: 800, bottomMM: 420)!
        var counter = CalibratedDistanceCounter()
        XCTAssertNil(counter.observe(800, at: 0, reference: reference))
        XCTAssertNil(counter.observe(700, at: 0.2, reference: reference))
        XCTAssertNil(counter.observe(450, at: 0.4, reference: reference))
        XCTAssertNil(counter.observe(600, at: 0.6, reference: reference))
        XCTAssertEqual(counter.observe(770, at: 0.8, reference: reference), .valid)
        XCTAssertNil(counter.observe(800, at: 0.9, reference: reference))
    }

    @MainActor func testUnselectedDefaultWorkoutCannotStartEvenWhenMeasurementIsReady() {
        let coach = Coach()
        defer { coach.stopConnection() }
        XCTAssertNil(coach.selectedWorkoutID)
        XCTAssertFalse(coach.hasSelectedWorkout)
        coach.setSimulation(true)
        coach.gesture(4)
        XCTAssertEqual(coach.phase, .ready, "Internal default workout must not act as a selected plan")
    }

    @MainActor func testSelectedPlanNeedsRealMeasurementAndShowsReason() {
        let coach = Coach()
        defer { coach.stopConnection() }
        let plan = Workout()
        coach.recordingAvailable = true
        coach.select(plan)
        XCTAssertEqual(coach.selectedWorkoutID, plan.id)
        XCTAssertTrue(coach.hasSelectedWorkout)
        XCTAssertFalse(coach.canStartWorkout)
        XCTAssertTrue(coach.startBlockReason?.contains("센서") == true)
        coach.gesture(4)
        XCTAssertEqual(coach.phase, .ready)
    }

    @MainActor func testExplicitSelectionAndPreparedMeasurementCanStart() {
        let coach = Coach()
        defer { coach.stopConnection() }
        let plan = Workout()
        coach.select(plan)
        coach.setSimulation(true)
        XCTAssertTrue(coach.canStartWorkout)
        XCTAssertNil(coach.startBlockReason)
        coach.gesture(4)
        XCTAssertEqual(coach.phase, .calibrating)
        coach.reconcilePlans([])
        XCTAssertEqual(coach.selectedWorkoutID, plan.id, "Active workout keeps its snapshot")
    }

    @MainActor func testEditingAndDeletingSelectedIdlePlanUpdatesSelection() {
        let coach = Coach()
        defer { coach.stopConnection() }
        var plan = Workout()
        coach.select(plan)
        plan.target = 15
        coach.reconcilePlans([plan])
        XCTAssertEqual(coach.workout.target, 15)
        coach.reconcilePlans([])
        XCTAssertNil(coach.selectedWorkoutID)
        XCTAssertFalse(coach.hasSelectedWorkout)
        coach.setSimulation(true)
        XCTAssertFalse(coach.canStartWorkout)
    }

    @MainActor func testRecoveryKeepsItsPlanEvenIfRemovedFromCurrentPlans() {
        let coach = Coach()
        defer { coach.stopConnection() }
        let plan = Workout()
        let now = Date()
        let progress = WorkoutProgress(id: UUID(), workout: plan, startedAt: now, elapsedSeconds: 5,
            reps: 1, set: 1, totalReps: 1, completedSets: 0, restSeconds: 0, phase: .training,
            measurementSource: "ToF 거리", environment: nil, updatedAt: now)
        coach.onCheckpoint = { _ in true }
        coach.onComplete = { _ in true }
        coach.offerRecovery(progress)
        XCTAssertTrue(coach.restoreRecovery())
        XCTAssertEqual(coach.selectedWorkoutID, plan.id)
        coach.reconcilePlans([])
        XCTAssertTrue(coach.hasSelectedWorkout)
        XCTAssertEqual(coach.phase, .paused)
        coach.finish()
        coach.reconcilePlans([])
        XCTAssertFalse(coach.hasSelectedWorkout)
        XCTAssertNotNil(coach.summary, "Plan removal must not erase the completed result")
    }
}
