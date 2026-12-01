import SwiftUI

struct ExerciseGuide: View {
    @Environment(\.dismiss) private var dismiss
    // Keeps the header icon growing with the text, as the symbol it replaced did.
    @ScaledMetric(relativeTo: .title) private var iconSide = 40.0
    let plan: Workout
    let canSelect: Bool
    var onSelect: () -> Void

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        ExerciseIcon(exercise: plan.exercise, leading: true).frame(width: iconSide, height: iconSide)
                            .foregroundStyle(MYMSStyle.lime)
                            .accessibilityHidden(true)
                        Text(plan.exercise.rawValue).font(.largeTitle.bold())
                        Text("\(plan.level.title) · \(plan.target)회 × \(plan.sets)세트 · 휴식 \(plan.rest)초")
                            .font(.subheadline)
                    }
                    .padding(.vertical, 8)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .listRowBackground(MYMSStyle.ink)
                }
                Section("운동 방법") {
                    ExerciseAnimation(exercise: plan.exercise)
                    ForEach(plan.exercise.steps.indices, id: \.self) { index in
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Text("\(index + 1)").font(.headline.monospacedDigit()).foregroundStyle(.tint)
                            Text(plan.exercise.steps[index])
                        }
                    }
                }
                Section("센서 배치와 시작 자세") {
                    Text(plan.exercise.placement)
                    Text("실제 ToF 운동은 운동 화면의 ‘거리 보정’에서 두 자세를 먼저 측정하세요. 측정 버튼을 누르면 5초 준비 후 2초간 측정합니다. 운동 시작 후에는 보정한 시작 높이를 2초간 유지하세요.")
                    if let note = plan.exercise.measurementNote {
                        Label(note, systemImage: "info.circle")
                            .foregroundStyle(.secondary)
                    }
                }
                Section("개인 거리 기준") {
                    Text(plan.exercise == .legRaise
                         ? "다리를 들어 올려 목표 거리 범위에 도달하고 낮춘 시작 높이로 돌아오면 1회입니다."
                         : "보정한 깊이에 도달한 뒤 시작 높이로 돌아오면 1회입니다.")
                    Text("임시 허용치 \(plan.exercise == .pushup ? "2" : "3") cm · 실제 자세와 거리값으로 검증이 필요합니다.")
                        .font(.footnote).foregroundStyle(.secondary)
                    Text("시연은 가상 거리값으로 동작하며, IMU 동작 테스트는 별도 측정 방식입니다.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(MYMSStyle.canvas)
            .navigationTitle("운동 안내")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button(action: onSelect) {
                    Label("이 운동 선택", systemImage: "arrow.right").font(.headline)
                        .frame(maxWidth: 480)
                }
                    .mymsPrimaryButton()
                    .controlSize(.large)
                    .disabled(!canSelect)
                    .frame(maxWidth: .infinity)
                    .padding(12)
                    .background(.regularMaterial)
            }
        }
    }
}
