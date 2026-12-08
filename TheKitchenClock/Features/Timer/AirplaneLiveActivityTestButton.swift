import SwiftUI

struct AirplaneLiveActivityTestButton: View {
    private let launcher = AirplaneLiveActivityLauncher()
    @Environment(\.scenePhase) private var scenePhase
    @State private var isStarting = false
    @State private var showsStartError = false
    @State private var startError = ""
    @State private var acceptedActivityID: String?

    var body: some View {
        VStack {
            if let acceptedActivityID {
                Text("ActivityKit accepted \(String(acceptedActivityID.prefix(8))).")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Button("Test Live Activity") { startTest() }
                    .accessibilityHint("Starts the eight-hour gradient countdown test.")
                Menu("Compare effects", systemImage: "ellipsis.circle") {
                    ForEach(AirplaneLiveActivityAttributes.ContentState.Comparison.allCases, id: \.self) { comparison in
                        Button(comparison.title) { startTest(comparison: comparison) }
                    }
                }
                .labelStyle(.iconOnly)
            }
            .buttonStyle(.bordered)

            Button("Split Flap · 8 hours") { startTest(style: .splitFlap) }
                .buttonStyle(.borderedProminent)
                .accessibilityHint("Starts an eight-hour Live Activity with bitmap digits.")
        }
        .disabled(isStarting)
        .padding(.bottom)
        .alert("Couldn’t Start Live Activity", isPresented: $showsStartError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(verbatim: startError)
        }
        .task(id: scenePhase) {
            if scenePhase == .active {
                await launcher.endExpiredTests()
            }
        }
    }

    private func startTest(
        style: AirplaneLiveActivityAttributes.ContentState.ClockStyle = .wallpaper,
        comparison: AirplaneLiveActivityAttributes.ContentState.Comparison? = nil
    ) {
        isStarting = true
        acceptedActivityID = nil
        Task {
            defer { isStarting = false }
            do {
                acceptedActivityID = try await launcher.start(style: style, comparison: comparison)
            } catch {
                let details = error as NSError
                startError = "\(details.localizedDescription)\n\(details.domain) (\(details.code))"
                AirplaneLiveActivityAttributes.logger.error("ActivityKit request failed: \(String(reflecting: error), privacy: .public)")
                showsStartError = true
            }
        }
    }
}
