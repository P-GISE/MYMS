import SwiftUI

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
