import SwiftUI
import AVFoundation
import CoreImage

extension WorkoutHome {
    var session: some View {
        NavigationStack {
            GeometryReader { geometry in
                let wide = geometry.size.width >= 760 && geometry.size.width > geometry.size.height && !typeSize.isAccessibilitySize
                let previewHeight = wide
                    ? max(100.0, geometry.size.height - 144)
                    : max(80.0, geometry.size.height - workoutDetailsHeight - 204)
                let inset: CGFloat = wide ? 28 : 16
                let width = min(1400, max(0, geometry.size.width - inset * 2))
                let controlsWidth: CGFloat = wide ? min(360, max(280, width * 0.31)) : width

                VStack(spacing: 0) {
                    if wide {
                        HStack(alignment: .top, spacing: 24) {
                            cameraPanel(previewHeight: previewHeight)
                                .frame(width: max(0, width - controlsWidth - 24))
                            VStack(spacing: 14) {
                                workoutDetails
                                if coach.hasSelectedWorkout { compactMeasurementSummary }
                            }
                            .frame(width: controlsWidth)
                        }
                        .padding(inset)
                        .frame(maxWidth: .infinity)
                    } else {
                        VStack(spacing: 20) {
                            workoutDetails
                            cameraPanel(previewHeight: previewHeight)
                            if coach.hasSelectedWorkout { compactMeasurementSummary }
                        }
                        .frame(width: width)
                        .padding(inset)
                        .frame(maxWidth: .infinity)
                    }
                    Spacer(minLength: 0)
                }
            }
            .background(MYMSStyle.canvas)
            .navigationTitle("운동")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func cameraPanel(previewHeight: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle(isOn: $showsWorkoutCamera) {
                Label("카메라 자세 보조", systemImage: "viewfinder")
                    .font(.title3.weight(.bold))
            }
            if showsWorkoutCamera && tab == .workout {
                WorkoutCameraView(previewHeight: previewHeight)
            } else {
                Label("전신·손동작을 확인할 때 켜세요.", systemImage: "figure.stand")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(16)
        .mymsCard()
    }

    private var workoutDetails: some View {
        VStack(alignment: .leading, spacing: 14) {
            sessionResult
            if coach.hasSelectedWorkout {
                if coach.phase != .finished { progressPanel }
                sessionControls
            }
            if !coach.hasSelectedWorkout { planSelectionPanel }
        }
        .fixedSize(horizontal: false, vertical: true)
        .background {
            GeometryReader { geometry in
                Color.clear.preference(key: WorkoutDetailsHeightKey.self, value: geometry.size.height)
            }
        }
        .onPreferenceChange(WorkoutDetailsHeightKey.self) { workoutDetailsHeight = $0 }
    }

    private var planSelectionPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !store.loaded {
                ProgressView("운동 계획을 불러오는 중")
            } else if coach.recoveryCandidate != nil {
                Label("먼저 진행 중인 운동을 복구하거나 버려 주세요.", systemImage: "arrow.counterclockwise")
            } else if availablePlans.isEmpty {
                Label("아직 추가한 운동이 없어요", systemImage: "list.bullet.clipboard")
                    .font(.headline)
                Text("횟수와 세트를 정한 뒤 운동을 시작하세요.")
                    .font(.subheadline).foregroundStyle(.secondary)
                Button {
                    tab = .plans
                    editing = Workout()
                } label: {
                    Label("운동 계획 추가", systemImage: "plus")
                }
                .mymsPrimaryButton()
            } else {
                Text(coach.hasSelectedWorkout ? "선택한 운동" : "운동할 계획을 선택하세요")
                    .font(.headline)
                WorkoutPlanPicker(plans: availablePlans, selectedID: coach.selectedWorkoutID,
                                  isEnabled: coach.canSelect) { coach.select($0) }
                    .equatable()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .mymsCard()
    }

    private var workoutStartIssue: String? {
        if !store.loaded { return "운동 계획과 기록을 불러온 뒤 시작할 수 있습니다." }
        if let error = store.localError { return error }
        return coach.startBlockReason
    }

    private var compactMeasurementSummary: some View {
        HStack(spacing: 12) {
            if coach.requiresPersonalDistanceCalibration {
                VStack(alignment: .leading, spacing: 2) {
                    if let mm = coach.latestDistance {
                        Text("거리 \(mm / 10, specifier: "%.1f") cm").monospacedDigit()
                    } else { Text("거리 수신 대기") }
                    Text(coach.currentDistanceReference == nil ? "두 자세 보정 필요" : "개인 거리 기준 적용 중")
                        .foregroundStyle(.secondary)
                }
                .font(.caption)
                DistanceReferenceButton(coach: coach)
            } else {
                Label(coach.isSimulating ? "센서 없이 시연 · 기록 저장 / 0 P" : coach.connection,
                      systemImage: coach.isSimulating ? "play.rectangle" : "sensor.tag.radiowaves.forward")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Button { tab = .sensors } label: {
                Label("센서 설정", systemImage: "slider.horizontal.3")
            }
            .buttonStyle(.bordered)
            .font(.subheadline)
        }
        .padding(.horizontal, 4)
    }

    private var progressPanel: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(coach.phase.rawValue)
                .font(.subheadline.bold()).foregroundStyle(MYMSStyle.lime)
            Text(coach.workout.exercise.rawValue).font(.title2.bold())
            Text("\(coach.requiresPersonalDistanceCalibration ? "개인 거리 기준" : coach.workout.level.title) · 세트 \(coach.set) / \(coach.workout.sets)")
                .font(.subheadline)
            let counterLayout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 6))
            counterLayout {
                Text("\(coach.reps)")
                    .lineLimit(1).minimumScaleFactor(0.4)
                    .font(.system(size: repFontSize, weight: .bold, design: .rounded))
                Text("/ \(coach.workout.target)회").font(.title3.weight(.semibold))
                    .lineLimit(1).minimumScaleFactor(0.6)
            }
            .monospacedDigit()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("목표 \(coach.workout.target)회 중 \(coach.reps)회")
            ProgressView(value: Double(coach.reps), total: Double(coach.workout.target))
                .tint(MYMSStyle.lime)
            if coach.phase == .resting {
                Text("남은 휴식 \(coach.restSeconds)초").monospacedDigit()
                if coach.restInterrupted {
                    Text("휴식을 멈췄습니다. 센서를 연결한 뒤 남은 휴식 재개 또는 다음 세트를 눌러주세요.")
                        .font(.footnote)
                }
            }
            if coach.phase == .paused && !coach.isSimulating {
                Text(coach.requiresPersonalDistanceCalibration && coach.currentDistanceReference == nil
                     ? "센서를 연결하고 거리 보정을 마친 뒤 재개를 눌러주세요."
                     : "센서를 연결한 뒤 재개를 눌러주세요. 앱이 꺼져 있거나 센서 연결이 끊긴 동안의 동작은 집계되지 않습니다.")
                    .font(.footnote)
            }
            if coach.requiresPersonalDistanceCalibration, let reference = coach.currentDistanceReference {
                Text("시작 \(reference.topMM / 10, specifier: "%.1f") · 목표 \(reference.bottomMM / 10, specifier: "%.1f") cm · 허용 \(reference.toleranceMM / 10, specifier: "%.0f") cm")
                    .font(.caption).monospacedDigit()
                if coach.phase == .calibrating { Text("보정한 시작 높이를 2초간 유지하세요").font(.footnote) }
            }
            if coach.shallow {
                Text(coach.workout.exercise == .legRaise ? "보정한 목표 거리 범위를 확인하고 천천히 움직여 보세요" : "동작 범위를 조금 더 늘려 보세요").foregroundStyle(.yellow)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .foregroundStyle(.white)
        .background(MYMSStyle.ink, in: RoundedRectangle(cornerRadius: 24))
    }

    @ViewBuilder
    private var sessionResult: some View {
        if coach.phase == .finished, let summary = coach.summary {
            VStack(alignment: .leading, spacing: 8) {
                Text(summary.workout.exercise.rawValue).font(.title2.bold())
                Text(summary.isSimulation ? "시연 결과" : "운동 결과").font(.subheadline).foregroundStyle(.secondary)
                LabeledContent(summary.isSimulation ? "시연 횟수" : "유효 횟수", value: "\(summary.reps)회")
                LabeledContent("완료 세트", value: "\(summary.sets) / \(summary.workout.sets)")
                LabeledContent("경과 시간", value: "\(summary.seconds)초")
                if !summary.workout.exercise.supportsCloudSync {
                    Label("이 기기에 저장하는 운동 기록", systemImage: "internaldrive")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if let saved = store.records.first(where: { $0.id == summary.id }) {
                    LabeledContent("획득 포인트", value: "\(saved.points) P")
                    Label(saved.isSimulation ? "시연 기록을 저장했습니다" : "운동 기록을 저장했습니다", systemImage: "checkmark.circle.fill")
                        .font(.subheadline).foregroundStyle(.green)
                    Button {
                        historyStatisticsSource = saved.isSimulation ? .simulation : .exercise
                        tab = .history
                    } label: { actionLabel("기록 보기", icon: "clock.arrow.circlepath") }
                        .mymsPrimaryButton()
                }
            }
            .padding(16)
            .mymsCard()
        }
    }

    private func actionLabel(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 24)
    }

    private var sessionControls: some View {
        VStack(spacing: 12) {
            switch coach.phase {
            case .ready, .finished:
                Button { coach.gesture(4) } label: { actionLabel("운동 시작", icon: "play.fill") }
                    .mymsPrimaryButton()
                    .disabled(workoutStartIssue != nil)
                if let issue = workoutStartIssue {
                    Label(issue, systemImage: "info.circle")
                        .font(.footnote).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            case .calibrating, .training:
                Button { coach.pause() } label: { actionLabel("일시정지", icon: "pause.fill") }
                    .mymsPrimaryButton()
                if coach.isSimulating && coach.phase == .training {
                    Button { coach.simulateRep() } label: { actionLabel("가상 동작 1회", icon: "plus.circle") }
                        .buttonStyle(.bordered)
                        .disabled(coach.isSimulatingRep)
                }
            case .paused:
                Button { coach.gesture(4) } label: { actionLabel("운동 재개", icon: "play.fill") }
                    .mymsPrimaryButton()
                    .disabled(!coach.canMeasure || !store.loaded)
                Button { coach.finish() } label: { actionLabel("운동 종료", icon: "stop.fill") }
                    .buttonStyle(.bordered)
            case .resting:
                if coach.restInterrupted {
                    Button { coach.resumeRest() } label: { actionLabel("남은 휴식 재개", icon: "timer") }
                        .mymsPrimaryButton()
                        .disabled(!coach.canMeasure || !store.loaded)
                }
                Button { coach.gesture(1) } label: { actionLabel("다음 세트", icon: "forward.end.fill") }
                    .mymsPrimaryButton()
                    .disabled(!coach.canMeasure || !store.loaded)
                Button { coach.finish() } label: { actionLabel("운동 종료", icon: "stop.fill") }
                    .buttonStyle(.bordered)
            }
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(coach.persistenceError != nil)
    }
}

// Coach publishes measurements about ten times a second while a sensor or simulation is active.
// A menu rebuilt on every publish never registers a tap, so this view re-renders only when its inputs change.
private struct WorkoutPlanPicker: View, Equatable {
    let plans: [Workout]
    let selectedID: UUID?
    let isEnabled: Bool
    let onSelect: (Workout) -> Void

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.plans == rhs.plans && lhs.selectedID == rhs.selectedID && lhs.isEnabled == rhs.isEnabled
    }

    var body: some View {
        Picker("운동 선택", selection: Binding<UUID?>(
            get: { selectedID },
            set: { id in
                guard let plan = plans.first(where: { $0.id == id }) else { return }
                onSelect(plan)
            }
        )) {
            Text("선택하세요").tag(nil as UUID?).disabled(true)
            ForEach(plans) { plan in
                Text("\(plan.exercise.rawValue) · \(plan.target)회 × \(plan.sets)세트")
                    .tag(Optional(plan.id))
            }
        }
        .pickerStyle(.menu)
        .disabled(!isEnabled)
    }
}

private struct WorkoutDetailsHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 320
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

private struct WorkoutCameraView: View {
    let previewHeight: CGFloat
    @Environment(\.scenePhase) private var scenePhase
    @State private var authorized = false
    @State private var checked = false
    @State private var failed = false

    @State private var trackingError: String?

    var body: some View {
        VStack(spacing: 16) {
            if authorized, scenePhase == .active, !failed {
                WorkoutCameraPreview(onStatus: { trackingError = $0.contains("추적 오류") ? $0 : nil }) { failed = true }
                    .frame(height: previewHeight)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .accessibilityLabel("카메라 미리보기")
            } else if failed {
                Label("카메라를 열 수 없어요", systemImage: "camera")
                    .font(.subheadline)
                    .frame(maxWidth: .infinity, minHeight: previewHeight)
            } else if checked && !authorized {
                Label("설정에서 카메라 접근을 허용해 주세요.", systemImage: "camera")
                    .font(.subheadline)
                    .frame(maxWidth: .infinity, minHeight: previewHeight)
            } else if !checked {
                ProgressView("카메라 준비 중")
            }
            if authorized, !failed, let trackingError {
                Label(trackingError, systemImage: "exclamationmark.triangle")
                    .font(.subheadline.weight(.medium))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            let status = AVCaptureDevice.authorizationStatus(for: .video)
            let allowed: Bool
            if status == .notDetermined {
                allowed = await AVCaptureDevice.requestAccess(for: .video)
            } else {
                allowed = status == .authorized
            }
            guard !Task.isCancelled else { return }
            authorized = allowed
            checked = true
        }
    }
}

enum WorkoutCameraDevice {
    static func preferredFront() -> AVCaptureDevice? {
        AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .front)
            ?? AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front)
    }
}

private struct WorkoutCameraPreview: UIViewRepresentable {
    let onStatus: (String) -> Void
    let onFailure: () -> Void

    final class Preview: UIImageView {
        override var intrinsicContentSize: CGSize {
            CGSize(width: UIView.noIntrinsicMetric, height: UIView.noIntrinsicMetric)
        }
        var rotation: AVCaptureDevice.RotationCoordinator?
        var observation: NSKeyValueObservation?
        var active = true
    }

    final class Coordinator: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
        let session = AVCaptureSession()
        let output = AVCaptureVideoDataOutput()
        let queue = DispatchQueue(label: "MYMS.camera")
        let context = CIContext()
        var estimator: MoveNetPoseEstimator?
        var setupError: String?
        var handEstimator: HandGestureEstimator?
        var handSetupError: String?
        var lastFrame = -Double.infinity
        var lastDiagnostic = -Double.infinity
        var onFrame: ((UIImage, String) -> Void)?

        func captureOutput(_ output: AVCaptureOutput, didOutput sample: CMSampleBuffer,
                           from connection: AVCaptureConnection) {
            let time = CMSampleBufferGetPresentationTimeStamp(sample).seconds
            guard time - lastFrame >= 0.12, let buffer = CMSampleBufferGetImageBuffer(sample) else { return }
            lastFrame = time
            let frame = CIImage(cvPixelBuffer: buffer)
            guard let image = context.createCGImage(frame, from: frame.extent) else { return }

            let started = CFAbsoluteTimeGetCurrent()
            var landmarks: [PoseLandmark] = []
            var analysisError: String?
            if estimator == nil && setupError == nil {
                do { estimator = try MoveNetPoseEstimator() }
                catch { setupError = error.localizedDescription }
            }
            do {
                if let estimator { landmarks = try estimator.predict(image) }
                else { analysisError = setupError }
            } catch { analysisError = error.localizedDescription }
            var hands: [TrackedHand] = []
            var handError: String?
            if handEstimator == nil && handSetupError == nil {
                do { handEstimator = try HandGestureEstimator() }
                catch { handSetupError = error.localizedDescription }
            }
            do {
                if let handEstimator, time.isFinite, time >= 0, time < Double(Int.max / 1000) {
                    hands = try handEstimator.predict(image, timestampMilliseconds: Int(time * 1000))
                } else { handError = handSetupError ?? "카메라 시간 정보를 확인할 수 없습니다." }
            } catch { handError = error.localizedDescription }
            let milliseconds = Int((CFAbsoluteTimeGetCurrent() - started) * 1000)
            let points = Dictionary(uniqueKeysWithValues: landmarks.map { ($0.joint, $0) })
            let size = CGSize(width: CGFloat(image.width), height: CGFloat(image.height))
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            format.opaque = true
            let annotated = UIGraphicsImageRenderer(size: size, format: format).image { renderer in
                UIImage(cgImage: image).draw(in: CGRect(origin: .zero, size: size))
                let ctx = renderer.cgContext
                ctx.setStrokeColor(UIColor.systemGreen.cgColor)
                ctx.setFillColor(UIColor.systemGreen.cgColor)
                ctx.setShadow(offset: .zero, blur: 5, color: UIColor.black.cgColor)
                ctx.setLineWidth(6)
                func location(_ joint: PoseJoint) -> CGPoint? {
                    guard let point = points[joint] else { return nil }
                    return CGPoint(x: point.x * size.width, y: point.y * size.height)
                }
                for (a, b) in PoseJoint.connections {
                    guard let start = location(a), let end = location(b) else { continue }
                    ctx.move(to: start)
                    ctx.addLine(to: end)
                    ctx.strokePath()
                }
                func drawDot(_ p: CGPoint) {
                    let dot = CGRect(x: p.x - 6, y: p.y - 6, width: 12, height: 12)
                    ctx.setFillColor(UIColor.systemYellow.cgColor)
                    ctx.fillEllipse(in: dot)
                    ctx.setStrokeColor(UIColor.black.cgColor)
                    ctx.setLineWidth(2)
                    ctx.strokeEllipse(in: dot)

                }
                for joint in PoseJoint.allCases {
                    guard let p = location(joint) else { continue }
                    drawDot(p)
                }

                HandOverlay.draw(hands, in: ctx, size: size)
            }
            let status: String
            let visibleCount = landmarks.count
            if let analysisError {
                status = "전신 추적 오류 · \(analysisError)"
            } else if visibleCount > 0 {
                status = "전신 관절 \(visibleCount) / 17개 감지"
            } else {
                status = "머리부터 발끝까지 화면에 맞춰 주세요"
            }
            let handStatus: String
            if let handError { handStatus = "손 추적 오류 · \(handError)" }
            else if hands.isEmpty { handStatus = "손 감지 대기 · 손가락이 보이게 해 주세요" }
            else { handStatus = "손 \(hands.count)개 감지" }
            let combinedStatus = status + "\n" + handStatus
            if ProcessInfo.processInfo.environment["MYMS_POSE_DIAGNOSTICS"] == "1", time - lastDiagnostic >= 1 {
                lastDiagnostic = time
                let diagnostic: [String: Any] = [
                    "date": ISO8601DateFormatter().string(from: Date()),
                    "engine": "MoveNet Thunder float16 v4",
                    "frameWidth": image.width, "frameHeight": image.height,
                    "rotation": connection.videoRotationAngle,
                    "mirrored": connection.isVideoMirrored,
                    "drawnJoints": visibleCount,
                    "hands": hands.map { ["points": $0.visiblePoints.count, "gesture": $0.gesture.rawValue, "score": $0.score] as [String: Any] },
                    "handError": handError ?? "",
                    "joints": landmarks.map { ["name": $0.joint.title, "score": $0.score] as [String: Any] },
                    "inferenceMilliseconds": milliseconds,
                    "error": analysisError ?? "", "status": combinedStatus
                ]
                if let data = try? JSONSerialization.data(withJSONObject: diagnostic, options: [.prettyPrinted, .sortedKeys]) {
                    let url = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
                        .appendingPathComponent("MYMS-pose-diagnostic.json")
                    try? data.write(to: url, options: [.atomic, .completeFileProtection])
                }
            }
            onFrame?(annotated, combinedStatus)
        }
    }

    func makeCoordinator() -> Coordinator {
        if ProcessInfo.processInfo.environment["MYMS_POSE_DIAGNOSTICS"] != "1" {
            let url = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("MYMS-pose-diagnostic.json")
            try? FileManager.default.removeItem(at: url)
        }
        return Coordinator()
    }

    func makeUIView(context: Context) -> Preview {
        let view = Preview()
        view.contentMode = .scaleAspectFill
        view.clipsToBounds = true
        view.backgroundColor = .black
        let camera = context.coordinator
        let reportFailure = { [weak view] in
            DispatchQueue.main.async {
                guard view?.active == true else { return }
                onFailure()
            }
        }
        guard let device = WorkoutCameraDevice.preferredFront() else {
            reportFailure()
            return view
        }
        let rotation = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: nil)
        view.rotation = rotation
        view.observation = rotation.observe(\.videoRotationAngleForHorizonLevelCapture, options: [.new]) { coordinator, _ in
            let angle = coordinator.videoRotationAngleForHorizonLevelCapture
            camera.queue.async {
                if let connection = camera.output.connection(with: .video),
                   connection.isVideoRotationAngleSupported(angle) {
                    connection.videoRotationAngle = angle
                }
            }
        }
        let initialAngle = rotation.videoRotationAngleForHorizonLevelCapture
        camera.queue.async {
            guard let input = try? AVCaptureDeviceInput(device: device),
                  camera.session.canAddInput(input) else {
                reportFailure()
                return
            }
            camera.session.addInput(input)
            if camera.session.canSetSessionPreset(.hd1280x720) { camera.session.sessionPreset = .hd1280x720 }
            guard camera.session.canAddOutput(camera.output) else {
                reportFailure()
                return
            }
            camera.output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
            camera.output.alwaysDiscardsLateVideoFrames = true
            camera.output.setSampleBufferDelegate(camera, queue: camera.queue)
            camera.session.addOutput(camera.output)
            if let connection = camera.output.connection(with: .video) {
                if connection.isVideoRotationAngleSupported(initialAngle) {
                    connection.videoRotationAngle = initialAngle
                }
                if connection.isVideoMirroringSupported {
                    connection.automaticallyAdjustsVideoMirroring = false
                    connection.isVideoMirrored = true
                }
            }
            camera.onFrame = { [weak view] image, status in
                DispatchQueue.main.async {
                    guard let view, view.active else { return }
                    view.image = image
                    let lens = device.deviceType == .builtInUltraWideCamera ? "초광각" : "1× · 초광각 미지원"
                    onStatus("\(lens) · \(status)")
                }
            }
            camera.session.startRunning()
            if !camera.session.isRunning { reportFailure() }
        }
        return view
    }

    func updateUIView(_ uiView: Preview, context: Context) {}

    static func dismantleUIView(_ uiView: Preview, coordinator: Coordinator) {
        uiView.active = false
        uiView.observation?.invalidate()
        coordinator.queue.async {
            coordinator.output.setSampleBufferDelegate(nil, queue: nil)
            coordinator.session.stopRunning()
        }
    }
}


private struct DistanceReferenceButton: View {
    @ObservedObject var coach: Coach
    @State private var showing = false
    var body: some View {
        Button("거리 보정") { showing = true }
            .buttonStyle(.bordered)
            .font(.caption)
            .disabled(!(coach.canSelect || coach.phase == .paused || (coach.phase == .resting && coach.restInterrupted)))
            .sheet(isPresented: $showing) { DistanceReferenceSheet(coach: coach) }
    }
}

private struct DistanceReferenceSheet: View {
    @ObservedObject var coach: Coach
    @Environment(\.dismiss) private var dismiss
    @State private var checkedPosture = false
    private var squat: Bool { coach.workout.exercise == .squat }
    private var legRaise: Bool { coach.workout.exercise == .legRaise }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(coach.workout.exercise.rawValue).font(.title2.bold())
                    Text(coach.workout.exercise.placement)
                    VStack(alignment: .leading, spacing: 6) {
                        if let mm = coach.latestDistance {
                            Text("\(mm / 10, specifier: "%.1f") cm")
                                .font(.system(size: 44, weight: .bold, design: .rounded)).monospacedDigit()
                        } else { Text("거리 수신 대기").font(.title2) }
                        Text("센서 측정면 기준 거리 · 바닥 높이와는 차이가 있습니다.")
                            .font(.caption).foregroundStyle(.secondary)
                        Text(coach.connection).font(.caption).foregroundStyle(.secondary)
                    }
                    GroupBox("1. 시작 자세") {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(legRaise ? "누워서 다리를 낮춘 자세를 유지하세요. 다리가 센서에 닿지 않게 하세요."
                                 : (squat ? "똑바로 선 자세를 2초간 유지하세요." : "팔을 펴고 몸통을 일직선으로 유지하세요."))
                            if let top = coach.pendingTopDistanceMM ?? coach.currentDistanceReference?.topMM {
                                Text("시작 기준 \(top / 10, specifier: "%.1f") cm").monospacedDigit()
                            }
                            Button("시작 자세 측정 · 5초 후 시작") { coach.beginDistanceReference(.top) }
                                .buttonStyle(.borderedProminent).disabled(!coach.canCaptureDistanceReference)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }
                    GroupBox(legRaise ? "2. 들어 올린 자세" : "2. 내려간 자세") {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(legRaise ? "허리가 들리지 않는 범위에서 양다리를 들어 올리세요. 센서가 허벅지를 계속 읽고 시작 자세보다 거리가 늘어나는지 확인하세요."
                                 : (squat ? "측면에서 허벅지가 바닥과 평행한지 확인하세요. 발바닥을 바닥에 유지하고 무릎은 발끝 방향을 향하게 합니다."
                                 : "몸통을 일직선으로 유지하며 가슴을 바닥 가까이 내리세요. 센서에 닿지 않게 하세요."))
                            Toggle("측면 영상으로 기준 자세를 확인했어요", isOn: $checkedPosture)
                            if let reference = coach.currentDistanceReference {
                                Text("목표 기준 \(reference.bottomMM / 10, specifier: "%.1f") cm").monospacedDigit()
                            }
                            Button(legRaise ? "들어 올린 자세 측정 · 5초 후 시작" : "내려간 자세 측정 · 5초 후 시작") { coach.beginDistanceReference(.bottom) }
                                .buttonStyle(.borderedProminent)
                                .disabled(!coach.canCaptureDistanceReference || coach.pendingTopDistanceMM == nil || !checkedPosture)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }
                    if coach.referencePreparationRemaining > 0 {
                        Text("\(coach.referencePreparationRemaining)초 뒤 측정합니다. 자세를 잡고 2초간 유지하세요.")
                            .font(.headline).monospacedDigit()
                    } else if let point = coach.referenceCapturePoint {
                        ProgressView(point == .top ? "시작 자세를 유지하세요" : (legRaise ? "들어 올린 자세를 유지하세요" : "내려간 자세를 유지하세요"), value: coach.referenceCaptureProgress)
                    }
                    if let error = coach.referenceCaptureError {
                        Label(error, systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
                    }
                    if coach.currentDistanceReference != nil && coach.pendingTopDistanceMM == nil && coach.referenceCapturePoint == nil {
                        Label("보정 완료 · 시작 높이로 돌아온 뒤 운동하세요", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                    }
                    Text("임시 허용치: \(coach.workout.exercise == .pushup ? "2" : "3") cm. 목표 거리 도달 후 시작 높이로 돌아와야 1회입니다. 거리로 동작 범위를 확인하며 무릎·허리 자세를 자동 판정하지 않습니다.")
                        .font(.footnote).foregroundStyle(.secondary)
                    if legRaise {
                        Text("바닥 설치는 실측 검증이 필요합니다. 다리가 센서 시야에서 벗어나거나 목표 거리와 크게 다른 값이 나오면 배치를 다시 맞추세요. 계획과 기록은 이 기기에 저장합니다.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Text("센서 위치나 사용자가 바뀌면 다시 보정하세요. 재연결하거나 앱을 다시 열면 보정값을 새로 측정합니다.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .padding(24)
            }
            .navigationTitle("거리 보정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("닫기") { dismiss() } } }
        }
        .onDisappear { coach.cancelDistanceReferenceCapture() }
    }
}


struct WorkoutWarningOverlay: View {
    @ObservedObject var coach: Coach

    var body: some View {
        if let warning = coach.workoutWarning {
            ZStack(alignment: .top) {
                Color.red.opacity(0.18).ignoresSafeArea().allowsHitTesting(false)
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.red, lineWidth: 8)
                    .ignoresSafeArea().allowsHitTesting(false)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top, spacing: 16) {
                        Label(warning.title, systemImage: "exclamationmark.triangle.fill")
                            .font(.title3.bold())
                        Spacer(minLength: 8)
                        Button("확인") { coach.dismissWorkoutWarning() }
                            .buttonStyle(.bordered).tint(.white)
                            .accessibilityLabel("경고 확인")
                    }
                    Text(warning.message).font(.body)
                }
                .foregroundStyle(.white)
                .padding(18)
                .frame(maxWidth: 650, alignment: .leading)
                .background(Color(red: 0.65, green: 0.04, blue: 0.07), in: RoundedRectangle(cornerRadius: 18))
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .shadow(radius: 12)
            }
        }
    }
}
