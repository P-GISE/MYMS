import SwiftUI

struct DistanceReferenceButton: View {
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
                            if let top = coach.pendingStartDistanceMM ?? coach.currentDistanceReference?.startMM {
                                Text("시작 기준 \(top / 10, specifier: "%.1f") cm").monospacedDigit()
                            }
                            Button("시작 자세 측정 · 5초 후 시작") { coach.beginDistanceReference(.start) }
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
                                Text("목표 기준 \(reference.targetMM / 10, specifier: "%.1f") cm").monospacedDigit()
                            }
                            Button(legRaise ? "들어 올린 자세 측정 · 5초 후 시작" : "내려간 자세 측정 · 5초 후 시작") { coach.beginDistanceReference(.target) }
                                .buttonStyle(.borderedProminent)
                                .disabled(!coach.canCaptureDistanceReference || coach.pendingStartDistanceMM == nil || !checkedPosture)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }
                    if coach.referencePreparationRemaining > 0 {
                        Text("\(coach.referencePreparationRemaining)초 뒤 측정합니다. 자세를 잡고 2초간 유지하세요.")
                            .font(.headline).monospacedDigit()
                    } else if let point = coach.referenceCapturePoint {
                        ProgressView(point == .start ? "시작 자세를 유지하세요" : (legRaise ? "들어 올린 자세를 유지하세요" : "내려간 자세를 유지하세요"), value: coach.referenceCaptureProgress)
                    }
                    if let error = coach.referenceCaptureError {
                        Label(error, systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
                    }
                    if coach.currentDistanceReference != nil && coach.pendingStartDistanceMM == nil && coach.referenceCapturePoint == nil {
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
