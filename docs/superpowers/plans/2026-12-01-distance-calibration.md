# Personal Distance Calibration Implementation Plan

> Execute inline with superpowers:executing-plans. No commit/push without a user request.

**Goal:** Calibrate personal top/bottom distances for push-ups and squats, display cm, and count completed depth/return movements.
**Architecture:** Pure calibration/capture models in Workout.swift; Coach owns temporary per-exercise references and consumes live ToF data; a modal calibration UI keeps the workout screen compact. Existing simulation, IMU and other exercises retain their behavior.
**Tech Stack:** Swift, SwiftUI, CoreBluetooth, XCTest.

## Spec and constraints
- Floor-mounted sensor points upward toward chest midpoint / buttocks. Distances are from sensor optical plane, not floor height.
- Each reference requires 2 seconds, >=15 valid samples, no >0.5s gaps, and <=20mm spread. Reject missing/nonfinite/nonpositive data.
- Provisional tolerance: push-up 20mm, squat 30mm. The top-bottom gap must exceed four tolerances to keep thresholds separate.
- Capture a matching start posture, reach distance <= bottom+tolerance, then return within top±tolerance; ignore cycles <0.5s. A distance signal verifies range, not whole-body form.
- Squat reference uses thigh approximately horizontal, not a universal knee-angle or knee-behind-toes rule. Push-up reference uses straight torso and chest close to floor. User validates the two postures; no fabricated measured values.
- References are temporary and per exercise, cleared on sensor changes/disconnection and app restart. Capture is allowed before exercise or while paused, allowing recovery/reconnection to be recalibrated. No camera processing or Arduino changes.
- No extra scrolling in the main workout screen; use a modal. Keep all other sensor functions.

## Review focus
Invalid/gapped captures; boundary/hysteresis counts; sensor reconnect/recovery; simulation/IMU isolation; selecting a different exercise during capture.

## Tasks
- [x] Add failing pure-model tests, implement reference/capture model, verify malformed input and threshold boundaries.
- [x] Add failing Coach integration tests; integrate capture, preconditions, reconnection invalidation and count path, retain old paths.
- [x] Add compact cm display + calibration sheet and evidence/measurement instructions.
- [x] Run pure tests and iPad XCTest, review final diff, build clean app and install/launch on iPad.

## Ledger
- User explicitly asked for direct implementation of the proposed measurement approach. Tolerances remain experimental; no claim of clinical posture validation.

- Review fix: starting a new top reference invalidates the old profile immediately; cancelling an incomplete recalibration must not reactivate stale placement.
- Review fix: wait 5 seconds after each capture button before collecting the stable 2-second window so a solo user can assume push-up posture. Countdown is cancelled with the sheet/connection change.

- Validation: pure model executable passed; actual iPad XCTest 23/23 passed after review fixes. Fresh review found no additional blocking issue. Clean install pending; actual body calibration and rendered iPad layout require device observation.

- Delivery: clean device build and signature/resource checks passed; installed and launched on connected iPad; running process confirmed. Physical posture capture, live range-of-motion accuracy and actual layout remain user/device validation items. No Git commit/push performed.

## Follow-up: exercise selection and floor-mounted leg raise
- User removed bridge and seated knee raises; preserve their historical decoding but hide plans and block selection/execution.
- User requested lying double-leg raises and confirmed only floor mounting is possible. Added leg-raise catalog/UI/animation with initial 8 reps, 3 sets, 30s rest; upward distance movement and 30mm provisional target window. Placement must keep thigh in view throughout the movement; physical accuracy unverified.
- Added increasing-direction model tests and local-plan/record refresh preservation test. New leg raises are deliberately device-only until server catalog support is confirmed; no production database mutation.
- Regression found: isLocalOnly had also excluded real leg raises from stats. Added isIMUTest and separated workout type filtering from upload eligibility. Regression now passes; final actual-iPad XCTest 25/25, pure model tests passed, clean build passed, fresh review found no additional code blocker.
- Current supported exercises: push-up, squat, leg raise. Calibration docs and stale percentage-based guide were updated.

## Follow-up: screen warnings (standing knee raise cancelled)
- User cancelled standing knee raise before implementation. No such exercise was added.
- Added root workout-home red tint/border + warning banner without blocking workout controls. Inadequate range or too-fast completed movement shows a 2-second counting-failure reason; simulation remains quiet. Unexpected disconnect/active measurement loss shows a sensor warning until healthy readings or acknowledgement.
- Direct disconnect and expected board switching do not alert; background suspension alone does not alert. Late callbacks remain suppressed after the manual disconnect action.
- Initial device test execution was blocked by untrusted developer certificate; user completed trust settings. Test-without-building then passed all 27 tests on actual iPad. Pure distance/counter checks passed; clean app build and signature validation passed. Review verified expected cancellation suppression. Installation and launch on iPad verified; running process confirmed.
