import SwiftUI
import UIKit

struct TimerScreen: View {
    @AppStorage(TimerLiveActivityStyle.storageKey) private var liveActivityStyle = TimerLiveActivityStyle.classic
    @State private var viewModel = TimerViewModel()
    @State private var isPresentingDurationEditor = false
    @State private var isPresentingPresets = false
    @State private var isConfirmingReset = false
    @State private var isPresentingInvalidTimerLinkAlert = false
    @State private var isPresentingActiveTimerLinkAlert = false
    @State private var startFeedbackTrigger = 0
    @State private var startHapticPlayer = TimerStartHapticPlayer()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let timerFormat = viewModel.runningCountdownInterval.map {
            TimerDisplayTiming.format(start: $0.lowerBound, deadline: $0.upperBound)
        }

        NavigationStack {
            TimerSurfaceButton(
                isReady: viewModel.state == .ready,
                isStarting: viewModel.isStarting,
                isAwaitingCompletionAcknowledgement: viewModel.isAwaitingCompletionAcknowledgement,
                isAwaitingRepeatCycleAcknowledgement: viewModel.isAwaitingRepeatCycleAcknowledgement,
                accessibilityValue: viewModel.displayText,
                onStart: startTimer,
                onEnableRepeatAndStart: startRepeatingTimer,
                onEnableRepeatFromFinishedOneShot: viewModel.enableRepeatFromFinishedOneShot,
                onAcknowledge: viewModel.acknowledgeCompletion,
                onCancelAlarm: viewModel.cancelAlarm
            ) {
                VStack {
                    Spacer(minLength: 0)

                    VStack {
                        if let completedCycleDisplayText = viewModel.completedCycleDisplayText {
                            CountdownDisplay(
                                text: viewModel.displayText,
                                timerFormat: timerFormat,
                                fontScale: 2,
                                startFeedbackTrigger: startFeedbackTrigger
                            )

                            CountdownDisplay(
                                text: completedCycleDisplayText,
                                accessibilityLabel: "Previous cycle complete"
                            )
                        } else {
                            CountdownDisplay(
                                text: viewModel.displayText,
                                timerFormat: timerFormat,
                                startFeedbackTrigger: startFeedbackTrigger
                            )
                        }
                    }
                    .frame(maxWidth: .infinity)

                    Spacer(minLength: 0)
                }
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .ignoresSafeArea(.container, edges: .vertical)
            .toolbar {
                if viewModel.shouldShowToolbarControls {
                    if viewModel.isRunning {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Reset", systemImage: "arrow.counterclockwise") {
                                isConfirmingReset = true
                            }
                            .confirmationDialog("Reset timer?", isPresented: $isConfirmingReset, titleVisibility: .visible) {
                                Button("Reset Timer", role: .destructive) {
                                    Task {
                                        await viewModel.reset()
                                    }
                                }
                            } message: {
                                Text("The timer will return to its full configured duration.")
                            }
                        }
                    } else {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Presets", systemImage: "bookmark") {
                                isPresentingPresets = true
                            }
                        }
                    }

                    ToolbarItemGroup(placement: .topBarTrailing) {
                        if !viewModel.isRunning {
                            Menu("Live Activity Style", systemImage: "paintpalette") {
                                Picker("Live Activity Style", selection: $liveActivityStyle) {
                                    Text("Classic").tag(TimerLiveActivityStyle.classic)
                                    Text("Split Flap").tag(TimerLiveActivityStyle.splitFlap)
                                }
                                .pickerStyle(.inline)
                            }
                            .disabled(viewModel.isStarting)

                            Button("Edit Duration", systemImage: "slider.horizontal.3") {
                                isPresentingDurationEditor = true
                            }
                        }

                        if viewModel.isRunning || viewModel.isRepeatEnabled {
                            Button(
                                viewModel.isRepeatEnabled ? "Turn Repeat Off" : "Turn Repeat On",
                                systemImage: viewModel.isRepeatEnabled ? "repeat.1" : "repeat"
                            ) {
                                Task {
                                    await viewModel.toggleRepeat()
                                }
                            }
                            .disabled(viewModel.isStarting)
                        }
                    }
                }
            }
        }
        .modifier(AlarmShakeEffect(isActive: viewModel.isAwaitingCompletionAcknowledgement))
        .statusBarHidden(viewModel.isAwaitingCompletionAcknowledgement)
        .sheet(isPresented: $isPresentingDurationEditor) {
            DurationEditor(duration: viewModel.selectedDuration) { duration in
                Task {
                    await viewModel.configure(duration: duration)
                }
            }
                .presentationDetents([.large])
        }
        .sheet(isPresented: $isPresentingPresets) {
            PresetsSheet(
                presets: viewModel.presets,
                selectedDuration: viewModel.selectedDuration,
                onSelect: { duration in
                    Task {
                        await viewModel.configure(duration: duration)
                    }
                },
                onSaveSelectedDuration: viewModel.saveSelectedDurationAsPreset,
                onRemove: viewModel.removePreset
            )
            .presentationDetents([.large])
        }
        .alert("Couldn’t Open Timer", isPresented: $isPresentingInvalidTimerLinkAlert) {
        } message: {
            Text("Use a link in the format kitchenclock://timer?seconds=30.")
        }
        .alert("Timer Already Active", isPresented: $isPresentingActiveTimerLinkAlert) {
        } message: {
            Text("Reset the running timer before opening another timer link.")
        }
        .alert(
            viewModel.alarmIssue?.title ?? "Alarm Not Scheduled",
            isPresented: alarmIssueIsPresented
        ) {
            Button("OK", action: viewModel.dismissAlarmIssue)
        } message: {
            Text(viewModel.alarmIssue?.message ?? "")
        }
        .onOpenURL(perform: handleIncomingURL)
        .onAppear {
            startHapticPlayer.prepare()
            Task {
                await updateApplicationActivity()
            }
            updateIdleTimerState()
        }
        .onDisappear {
            viewModel.applicationDidBecomeInactive()
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .onChange(of: scenePhase) { _, _ in
            if scenePhase == .active {
                startHapticPlayer.prepare()
            }
            Task {
                await updateApplicationActivity()
            }
            updateIdleTimerState()
        }
        .onChange(of: viewModel.isRunning) { _, isRunning in
            if isRunning {
                startFeedbackTrigger += 1
                startHapticPlayer.play()
            }
        }
    }

    private var alarmIssueIsPresented: Binding<Bool> {
        Binding(
            get: { viewModel.alarmIssue != nil },
            set: { isPresented in
                if !isPresented {
                    viewModel.dismissAlarmIssue()
                }
            }
        )
    }

    private func updateIdleTimerState() {
        UIApplication.shared.isIdleTimerDisabled = scenePhase == .active
    }

    private func updateApplicationActivity() async {
        if scenePhase == .active {
            await viewModel.applicationDidBecomeActive()
        } else {
            viewModel.applicationDidBecomeInactive()
        }
    }

    private func startTimer() async {
        await viewModel.start()
    }

    private func startRepeatingTimer() async {
        await viewModel.enableRepeatAndStart()
    }

    private func handleIncomingURL(_ url: URL) {
        Task {
            await applyIncomingURL(url)
        }
    }

    private func applyIncomingURL(_ url: URL) async {
        do {
            let request = try TimerLinkParser.parse(url)

            switch await viewModel.applyTimerLink(request) {
            case .configured:
                break
            case .rejectedWhileTimerIsActive:
                isPresentingActiveTimerLinkAlert = true
            }
        } catch {
            isPresentingInvalidTimerLinkAlert = true
        }
    }
}

#Preview("iPhone") {
    TimerScreen()
}

#Preview("iPad", traits: .fixedLayout(width: 1_024, height: 768)) {
    TimerScreen()
}
