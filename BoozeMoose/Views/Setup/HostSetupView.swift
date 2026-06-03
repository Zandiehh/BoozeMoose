import SwiftUI

struct HostSetupView: View {
    @EnvironmentObject var gameVM: GameViewModel
    @State private var rounds: Double = 10
    @State private var gulps: Double = 2
    @State private var ruleCards: Bool = true
    @State private var connectionMode: ConnectionMode = .wifi

    var body: some View {
        ZStack {
            AnimatedBackgroundView().ignoresSafeArea()

            VStack(spacing: 30) {
                Text("Party Settings")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(colors: [.yellow, .orange],
                                       startPoint: .leading, endPoint: .trailing)
                    )
                    .padding(.top, 60)

                VStack(spacing: 24) {
                    SliderCard(title: "Number of Rounds",
                               value: $rounds,
                               range: 5...20,
                               suffix: Int(rounds) == 1 ? "round" : "rounds",
                               tint: .orange)

                    SliderCard(title: "Starting Gulps",
                               value: $gulps,
                               range: 1...5,
                               suffix: Int(gulps) == 1 ? "gulp" : "gulps",
                               tint: .cyan)

                    ToggleCard(title: "Rule Cards",
                               subtitle: "Random house rules appear mid-game",
                               icon: "rectangle.on.rectangle.angled",
                               isOn: $ruleCards,
                               tint: .purple)

                    ConnectionModePicker(selected: $connectionMode)
                }
                .padding(.horizontal, 24)

                // Info panel
                HStack(spacing: 8) {
                    Image(systemName: "info.circle.fill")
                        .foregroundColor(.cyan)
                    Text("Gulps double each time the Booze Moose appears!")
                        .font(.footnote)
                        .foregroundColor(.white.opacity(0.75))
                }
                .padding(12)
                .background(Color.white.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .padding(.horizontal, 24)

                Spacer()

                Button {
                    gameVM.confirmHostSetup(rounds: Int(rounds), gulps: Int(gulps), ruleCards: ruleCards, mode: connectionMode)
                } label: {
                    Text("Pick Your Avatar")
                        .font(.title3.bold())
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            LinearGradient(colors: [.yellow, .orange],
                                           startPoint: .leading, endPoint: .trailing)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(color: .orange.opacity(0.5), radius: 10)
                        .padding(.horizontal, 40)
                }

                Button("Back") { gameVM.appPhase = .mainMenu }
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.5))
                    .padding(.bottom, 30)
            }
        }
    }
}

struct ConnectionModePicker: View {
    @Binding var selected: ConnectionMode

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Connection")
                .font(.headline)
                .foregroundColor(.white)
                .padding(.horizontal, 4)

            HStack(spacing: 12) {
                ForEach(ConnectionMode.allCases, id: \.self) { mode in
                    let isSelected = selected == mode
                    Button { selected = mode } label: {
                        VStack(spacing: 8) {
                            Image(systemName: mode.icon)
                                .font(.title2)
                                .foregroundColor(isSelected ? .white : .white.opacity(0.4))
                            Text(mode.label)
                                .font(.subheadline.bold())
                                .foregroundColor(isSelected ? .white : .white.opacity(0.4))
                            Text(mode.description)
                                .font(.caption2)
                                .foregroundColor(isSelected ? .white.opacity(0.75) : .white.opacity(0.3))
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(isSelected ? Color.green.opacity(0.25) : Color.white.opacity(0.07))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(isSelected ? Color.green : Color.white.opacity(0.15), lineWidth: isSelected ? 2 : 1)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
                }
            }
        }
        .padding(18)
        .background(Color.white.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct ToggleCard: View {
    let title: String
    let subtitle: String
    let icon: String
    @Binding var isOn: Bool
    let tint: Color

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(isOn ? tint : .white.opacity(0.4))
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .foregroundColor(.white)
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.5))
            }

            Spacer()

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(tint)
        }
        .padding(18)
        .background(Color.white.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct SliderCard: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let suffix: String
    let tint: Color

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text(title)
                    .font(.headline)
                    .foregroundColor(.white)
                Spacer()
                Text("\(Int(value)) \(suffix)")
                    .font(.title3.bold())
                    .foregroundColor(tint)
                    .monospacedDigit()
            }
            Slider(value: $value, in: range, step: 1)
                .tint(tint)
        }
        .padding(18)
        .background(Color.white.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}
