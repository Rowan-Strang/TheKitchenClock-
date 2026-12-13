import Foundation
import Testing
@testable import TheKitchenClock

@MainActor
struct TimerViewModelTests {
    @Test func defaultTimerIsReadyForThirtySeconds() async {
        let viewModel = TimerViewModel(timerStateStore: InMemoryTimerStateStore(), alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())

        #expect(viewModel.selectedDuration == .seconds(30))
        #expect(viewModel.state == .ready)
        #expect(viewModel.displayText == "0:30")
        #expect(viewModel.presets == [.defaultPreset])
    }

    @Test func configuredDurationIsClampedToSupportedRange() async {
        let viewModel = TimerViewModel(selectedDuration: .zero, timerStateStore: InMemoryTimerStateStore(), alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())

        #expect(viewModel.selectedDuration == .seconds(1))

        await viewModel.configure(duration: .seconds(100 * 3_600))

        #expect(viewModel.selectedDuration == .seconds(99 * 3_600 + 59 * 60 + 59))
        #expect(viewModel.displayText == "99:59:59")
    }

    @Test func kitchenTimerKeepsSecondsAndTheClassicCountdown() async {
        let start = Date(timeIntervalSinceReferenceDate: 0)
        let clock = TestTimerClock(start)
        let activity = TestTimerLiveActivityManager()
        let viewModel = TimerViewModel(
            selectedDuration: .seconds(75),
            clock: clock,
            timerStateStore: InMemoryTimerStateStore(),
            alarmScheduler: TestTimerAlarmScheduler(),
            liveActivityManager: activity
        )

        viewModel.setStyle(.kitchenTimer)
        #expect(viewModel.selectedDuration == .seconds(75))
        #expect(viewModel.displayText == "1:15")
        await viewModel.start()
        #expect(viewModel.runningCountdownInterval == start...start.addingTimeInterval(75))
        clock.advance(by: .seconds(30))
        await viewModel.refresh()
        #expect(viewModel.displayText == "0:45")
    }

    @Test func splitFlapDropsSecondsBeforeSchedulingAndRestoringTheTimer() async {
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let store = InMemoryTimerStateStore()
        let scheduler = TestTimerAlarmScheduler()
        let liveActivity = TestTimerLiveActivityManager()
        let viewModel = TimerViewModel(
            selectedDuration: .seconds(125),
            clock: clock,
            timerStateStore: store,
            alarmScheduler: scheduler,
            liveActivityManager: liveActivity
        )

        viewModel.setStyle(.splitFlap)
        #expect(viewModel.selectedDuration == .seconds(120))
        #expect(viewModel.displayText == "00:02")

        let linkResult = await viewModel.applyTimerLink(.init(duration: .seconds(185)))
        #expect(linkResult == .configured)
        await viewModel.enableRepeatAndStart()

        #expect(viewModel.state == .running(deadline: Date(timeIntervalSinceReferenceDate: 180)))
        #expect(store.snapshot?.loopAlarmSession?.durationSeconds == 180)
        clock.advance(by: .seconds(60))
        await viewModel.refresh()
        #expect(viewModel.displayText == "00:02")

        await viewModel.reset()
        await viewModel.configure(duration: .seconds(59))
        viewModel.saveSelectedDurationAsPreset()
        await viewModel.start()
        await viewModel.enableRepeatAndStart()
        #expect(viewModel.state == .ready)
        #expect(viewModel.displayText == "00:00")
        #expect(viewModel.presets == [.defaultPreset])
        #expect(scheduler.scheduledAlarms.isEmpty)

        let restored = TimerViewModel(
            style: .splitFlap,
            clock: clock,
            timerStateStore: store,
            alarmScheduler: scheduler,
            liveActivityManager: liveActivity
        )
        #expect(restored.selectedDuration == .zero)
        restored.setStyle(.classic)
        await restored.configure(duration: .seconds(59))
        await restored.start()
        #expect(restored.state == .running(deadline: Date(timeIntervalSinceReferenceDate: 119)))
    }

    @Test func restoringAnActiveTimerKeepsItsScheduledDeadlineWhenUsingSplitFlap() async {
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let store = InMemoryTimerStateStore()
        let scheduler = TestTimerAlarmScheduler()
        let liveActivity = TestTimerLiveActivityManager()
        let classic = TimerViewModel(
            selectedDuration: .seconds(90),
            clock: clock,
            timerStateStore: store,
            alarmScheduler: scheduler,
            liveActivityManager: liveActivity
        )
        await classic.start()

        let restored = TimerViewModel(
            style: .splitFlap,
            clock: clock,
            timerStateStore: store,
            alarmScheduler: scheduler,
            liveActivityManager: liveActivity
        )
        #expect(restored.state == .running(deadline: Date(timeIntervalSinceReferenceDate: 90)))
        #expect(restored.selectedDuration == .seconds(90))

        await restored.reset()
        #expect(restored.selectedDuration == .seconds(60))
    }

    @Test func inAppSplitFlapPlaysFortyPosesAtSixtyFramesPerSecond() throws {
        let deadline = Date(timeIntervalSinceReferenceDate: 500_000)
        let start = deadline - 99 * 3_600
        let schedule = SplitFlapCountdownSchedule(deadline: deadline, animates: true)
        let entries = Array(schedule.entries(from: start, mode: .normal).prefix(3))
        try #require(entries.count == 3)
        let burstStart = entries[1]
        let minuteBoundary = entries[2]

        #expect(entries[0] == start)
        #expect(minuteBoundary == start + 60)
        #expect(schedule.pose(at: start).minutes == 99 * 60)
        #expect(schedule.pose(at: start).frame == nil)
        for slot in 0..<40 {
            let date = burstStart + (Double(slot) + 0.5) / 60
            #expect(schedule.pose(at: date).frame == slot + 1)
        }
        #expect(schedule.pose(at: minuteBoundary).minutes == 98 * 60 + 59)
        #expect(schedule.pose(at: minuteBoundary).frame == nil)
        #expect(schedule.pose(at: deadline - 1.0 / 120).frame == 40)
        #expect(schedule.pose(at: deadline).minutes == 0)
        #expect(schedule.pose(at: deadline - (100 * 3_600 - 1)).minutes == 99 * 60 + 59)

        let reducedMotion = SplitFlapCountdownSchedule(deadline: deadline, animates: false)
        #expect(Array(reducedMotion.entries(from: start, mode: .normal).prefix(2)) == [start, minuteBoundary])
        #expect(reducedMotion.pose(at: burstStart).frame == nil)
    }

    @Test func runningTimerUsesItsDeadlineForTheDisplayedRemainingTime() async {
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let viewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: InMemoryTimerStateStore(),
            alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager()
        )

        await viewModel.start()
        clock.advance(by: .seconds(10))
        await viewModel.refresh()

        #expect(viewModel.displayText == "0:20")
        #expect(viewModel.state == .running(deadline: Date(timeIntervalSinceReferenceDate: 30)))
    }

    @Test func resetWhileRunningReturnsToSingleTimerModeAtTheConfiguredDuration() async {
        let store = InMemoryTimerStateStore()
        let scheduler = TestTimerAlarmScheduler()
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let viewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: store,
            alarmScheduler: scheduler,
            liveActivityManager: TestTimerLiveActivityManager()
        )

        await viewModel.toggleRepeat()
        await viewModel.start()
        let alarmIDs = Set(store.snapshot?.loopAlarmSession?.entries.map(\.id) ?? [])
        clock.advance(by: .seconds(5))
        await viewModel.reset()

        #expect(viewModel.state == .ready)
        #expect(viewModel.displayText == "0:30")
        #expect(!viewModel.isRepeatEnabled)
        #expect(!viewModel.isAwaitingRepeatCycleAcknowledgement)
        #expect(store.snapshot == PersistedTimerSnapshot(selectedDurationSeconds: 30, state: .ready))
        #expect(scheduler.scheduledAlarms.isEmpty)
        #expect(scheduler.tornDownAlarmIDs == alarmIDs)

        let restoredViewModel = TimerViewModel(clock: clock, timerStateStore: store, alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())

        #expect(restoredViewModel.state == .ready)
        #expect(!restoredViewModel.isRepeatEnabled)
    }

    @Test func expiryTransitionsOnceAndRequiresAcknowledgementBeforeAnotherStart() async {
        let store = InMemoryTimerStateStore()
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let viewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: store,
            alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager()
        )

        await viewModel.start()
        clock.advance(by: .seconds(30))
        await viewModel.refresh()
        await viewModel.refresh()

        #expect(viewModel.state == .finished)
        #expect(viewModel.displayText == "0:00")
        #expect(viewModel.completionCount == 1)
        #expect(store.snapshot?.state == .finished)
        #expect(viewModel.isAwaitingCompletionAcknowledgement)
        #expect(!viewModel.shouldShowToolbarControls)

        await viewModel.start()

        #expect(viewModel.state == .finished)
        #expect(viewModel.displayText == "0:00")
    }

    @Test func acknowledgingAFinishedSingleTimerReturnsItToReadyAtItsConfiguredDuration() async {
        let store = InMemoryTimerStateStore()
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let viewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: store,
            alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager()
        )

        await viewModel.start()
        clock.advance(by: .seconds(30))
        await viewModel.refresh()

        #expect(viewModel.isAwaitingCompletionAcknowledgement)

        await viewModel.acknowledgeCompletion()

        #expect(viewModel.state == .ready)
        #expect(viewModel.displayText == "0:30")
        #expect(!viewModel.isRepeatEnabled)
        #expect(!viewModel.isAwaitingCompletionAcknowledgement)
        #expect(viewModel.shouldShowToolbarControls)
        #expect(store.snapshot == PersistedTimerSnapshot(selectedDurationSeconds: 30, state: .ready))
    }

    @Test func cancellingAFinishedSingleTimerMatchesAcknowledgement() async {
        let store = InMemoryTimerStateStore()
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let viewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: store,
            alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager()
        )

        await viewModel.start()
        clock.advance(by: .seconds(30))
        await viewModel.refresh()

        await viewModel.cancelAlarm()

        #expect(viewModel.state == .ready)
        #expect(viewModel.displayText == "0:30")
        #expect(!viewModel.isRepeatEnabled)
        #expect(!viewModel.isAwaitingCompletionAcknowledgement)
        #expect(store.snapshot == PersistedTimerSnapshot(selectedDurationSeconds: 30, state: .ready))
    }

    @Test func holdingAFinishedSingleTimerStartsAnAnchoredRepeatCycle() async throws {
        let store = InMemoryTimerStateStore()
        let scheduler = TestTimerAlarmScheduler()
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let viewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: store,
            alarmScheduler: scheduler,
            liveActivityManager: TestTimerLiveActivityManager()
        )

        await viewModel.start()
        let oneShotAlarmID = try #require(store.snapshot?.oneShotAlarmID)
        clock.advance(by: .seconds(30))
        await viewModel.refresh()
        clock.advance(by: .seconds(10))

        #expect(store.snapshot?.oneShotDeadline == Date(timeIntervalSinceReferenceDate: 30))

        await viewModel.enableRepeatFromFinishedOneShot()

        let session = try #require(store.snapshot?.loopAlarmSession)
        #expect(viewModel.isRepeatEnabled)
        #expect(viewModel.state == .running(deadline: Date(timeIntervalSinceReferenceDate: 60)))
        #expect(viewModel.displayText == "0:20")
        #expect(!viewModel.isAwaitingCompletionAcknowledgement)
        #expect(scheduler.stoppedAlarmIDs == [oneShotAlarmID])
        #expect(session.anchorDeadline == Date(timeIntervalSinceReferenceDate: 30))
        #expect(session.lastAcknowledgedCycleIndex == 1)
        #expect(session.entries.map(\.cycleIndex) == [2, 3, 4, 5])
        #expect(session.entries.map(\.fireDate) == [
            Date(timeIntervalSinceReferenceDate: 60),
            Date(timeIntervalSinceReferenceDate: 90),
            Date(timeIntervalSinceReferenceDate: 120),
            Date(timeIntervalSinceReferenceDate: 150)
        ])
        #expect(store.snapshot?.oneShotAlarmID == nil)
        #expect(store.snapshot?.oneShotDeadline == nil)
    }

    @Test func holdingAFinishedSingleTimerLateSkipsMissedCyclesAndKeepsTheOriginalCadence() async throws {
        let store = InMemoryTimerStateStore()
        let scheduler = TestTimerAlarmScheduler()
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let viewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: store,
            alarmScheduler: scheduler,
            liveActivityManager: TestTimerLiveActivityManager()
        )

        await viewModel.start()
        clock.advance(by: .seconds(30))
        await viewModel.refresh()
        clock.advance(by: .seconds(70))

        await viewModel.enableRepeatFromFinishedOneShot()

        let session = try #require(store.snapshot?.loopAlarmSession)
        #expect(viewModel.state == .running(deadline: Date(timeIntervalSinceReferenceDate: 120)))
        #expect(viewModel.displayText == "0:20")
        #expect(session.anchorDeadline == Date(timeIntervalSinceReferenceDate: 30))
        #expect(session.lastAcknowledgedCycleIndex == 3)
        #expect(session.entries.map(\.cycleIndex) == [4, 5, 6, 7])
    }

    @Test func aRestoredFinishedSingleTimerRetainsItsDeadlineForAnAnchoredRepeat() async throws {
        let store = InMemoryTimerStateStore()
        let scheduler = TestTimerAlarmScheduler()
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let firstViewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: store,
            alarmScheduler: scheduler,
            liveActivityManager: TestTimerLiveActivityManager()
        )

        await firstViewModel.start()
        clock.advance(by: .seconds(30))
        await firstViewModel.refresh()
        clock.advance(by: .seconds(10))

        let restoredViewModel = TimerViewModel(
            clock: clock,
            timerStateStore: store,
            alarmScheduler: scheduler,
            liveActivityManager: TestTimerLiveActivityManager()
        )

        await restoredViewModel.enableRepeatFromFinishedOneShot()

        let session = try #require(store.snapshot?.loopAlarmSession)
        #expect(restoredViewModel.state == .running(deadline: Date(timeIntervalSinceReferenceDate: 60)))
        #expect(restoredViewModel.displayText == "0:20")
        #expect(session.anchorDeadline == Date(timeIntervalSinceReferenceDate: 30))
    }

    @Test func missingSavedStateStartsWithTheDefaultTimer() async {
        let viewModel = TimerViewModel(timerStateStore: InMemoryTimerStateStore(), alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())

        #expect(viewModel.selectedDuration == .seconds(30))
        #expect(viewModel.state == .ready)
    }

    @Test func savedReadyTimerRestoresItsSelectedDuration() async {
        let store = InMemoryTimerStateStore()
        let firstViewModel = TimerViewModel(timerStateStore: store, alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())

        await firstViewModel.configure(duration: .seconds(75))

        let restoredViewModel = TimerViewModel(timerStateStore: store, alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())

        #expect(restoredViewModel.selectedDuration == .seconds(75))
        #expect(restoredViewModel.state == .ready)
        #expect(restoredViewModel.displayText == "1:15")
    }

    @Test func runningTimerRestoresItsRemainingTimeBeforeExpiry() async {
        let store = InMemoryTimerStateStore()
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let firstViewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: store,
            alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager()
        )

        await firstViewModel.start()
        clock.advance(by: .seconds(10))

        let restoredViewModel = TimerViewModel(clock: clock, timerStateStore: store, alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())

        #expect(restoredViewModel.state == .running(deadline: Date(timeIntervalSinceReferenceDate: 30)))
        #expect(restoredViewModel.displayText == "0:20")
    }

    @Test func expiredRunningTimerRestoresAsFinished() async {
        let store = InMemoryTimerStateStore()
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let firstViewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: store,
            alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager()
        )

        await firstViewModel.start()
        clock.advance(by: .seconds(30))

        let restoredViewModel = TimerViewModel(clock: clock, timerStateStore: store, alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())

        #expect(restoredViewModel.state == .finished)
        #expect(restoredViewModel.displayText == "0:00")
        #expect(store.snapshot?.state == .finished)
    }

    @Test func resetAndConfigurationReplaceTheSavedSnapshot() async {
        let store = InMemoryTimerStateStore()
        let viewModel = TimerViewModel(timerStateStore: store, alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())

        await viewModel.configure(duration: .seconds(75))

        #expect(store.snapshot == PersistedTimerSnapshot(selectedDurationSeconds: 75, state: .ready))

        await viewModel.start()
        await viewModel.reset()

        #expect(store.snapshot == PersistedTimerSnapshot(selectedDurationSeconds: 75, state: .ready))
    }

    @Test func presetsAreSavedOnceSortedAndPersisted() async {
        let store = InMemoryTimerStateStore()
        let viewModel = TimerViewModel(timerStateStore: store, alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())

        await viewModel.configure(duration: .seconds(75))
        viewModel.saveSelectedDurationAsPreset()
        await viewModel.configure(duration: .seconds(60))
        viewModel.saveSelectedDurationAsPreset()
        viewModel.saveSelectedDurationAsPreset()

        let savedPresets: [TimerPreset] = [
            .defaultPreset,
            TimerPreset(duration: .seconds(60)),
            TimerPreset(duration: .seconds(75))
        ]

        #expect(viewModel.presets == savedPresets)

        await viewModel.configure(duration: .seconds(75))

        #expect(viewModel.selectedDuration == .seconds(75))
        #expect(viewModel.presets == savedPresets)

        let selectedPresetViewModel = TimerViewModel(timerStateStore: store, alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())

        #expect(selectedPresetViewModel.selectedDuration == .seconds(75))
        #expect(selectedPresetViewModel.presets == savedPresets)

        viewModel.removePreset(TimerPreset(duration: .seconds(60)))

        let restoredViewModel = TimerViewModel(timerStateStore: store, alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())

        #expect(restoredViewModel.presets == [.defaultPreset, TimerPreset(duration: .seconds(75))])
        #expect(restoredViewModel.selectedDuration == .seconds(75))
    }

    @Test func repeatSettingIsPersisted() async {
        let store = InMemoryTimerStateStore()
        let viewModel = TimerViewModel(timerStateStore: store, alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())

        await viewModel.toggleRepeat()

        let restoredViewModel = TimerViewModel(timerStateStore: store, alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())

        #expect(restoredViewModel.isRepeatEnabled)
        #expect(store.snapshot?.isRepeatEnabled == true)

        await restoredViewModel.toggleRepeat()

        let disabledViewModel = TimerViewModel(timerStateStore: store, alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())

        #expect(!disabledViewModel.isRepeatEnabled)
        #expect(store.snapshot?.isRepeatEnabled == false)
    }

    @Test func enablingRepeatAndStartingStartsReadyAndFinishedTimersAtTheirConfiguredDuration() async {
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let viewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: InMemoryTimerStateStore(),
            alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager()
        )

        await viewModel.enableRepeatAndStart()

        #expect(viewModel.isRepeatEnabled)
        #expect(viewModel.state == .running(deadline: Date(timeIntervalSinceReferenceDate: 30)))

        clock.advance(by: .seconds(30))
        await viewModel.toggleRepeat()
        await viewModel.refresh()

        #expect(viewModel.state == .finished)

        await viewModel.enableRepeatAndStart()

        #expect(viewModel.isRepeatEnabled)
        #expect(viewModel.state == .running(deadline: Date(timeIntervalSinceReferenceDate: 60)))
        #expect(viewModel.displayText == "0:30")
    }

    @Test func foregroundRepeatShowsOneAcknowledgementWhileTheNextCycleRuns() async {
        let store = InMemoryTimerStateStore()
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let viewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: store,
            alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager()
        )

        await viewModel.applicationDidBecomeActive()
        await viewModel.toggleRepeat()
        await viewModel.start()
        clock.advance(by: .seconds(30))
        await viewModel.refresh()

        #expect(viewModel.state == .running(deadline: Date(timeIntervalSinceReferenceDate: 60)))
        #expect(viewModel.isAwaitingRepeatCycleAcknowledgement)
        #expect(!viewModel.shouldShowToolbarControls)
        #expect(viewModel.displayText == "0:30")
        #expect(viewModel.completedCycleDisplayText == "0:00")
        #expect(store.snapshot?.isAwaitingRepeatCycleAcknowledgement == true)

        clock.advance(by: .seconds(30))
        await viewModel.refresh()

        #expect(viewModel.state == .running(deadline: Date(timeIntervalSinceReferenceDate: 90)))
        #expect(viewModel.isAwaitingRepeatCycleAcknowledgement)
        #expect(viewModel.completionCount == 2)

        await viewModel.acknowledgeCompletion()

        #expect(!viewModel.isAwaitingRepeatCycleAcknowledgement)
        #expect(viewModel.shouldShowToolbarControls)
        #expect(viewModel.state == .running(deadline: Date(timeIntervalSinceReferenceDate: 90)))
        #expect(viewModel.completedCycleDisplayText == nil)
        #expect(store.snapshot?.isAwaitingRepeatCycleAcknowledgement == false)
    }

    @Test func cancellingARepeatingAlarmStopsTheCurrentAndFutureCycles() async throws {
        let store = InMemoryTimerStateStore()
        let scheduler = TestTimerAlarmScheduler()
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let viewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: store,
            alarmScheduler: scheduler,
            liveActivityManager: TestTimerLiveActivityManager()
        )

        await viewModel.applicationDidBecomeActive()
        await viewModel.enableRepeatAndStart()
        let session = try #require(store.snapshot?.loopAlarmSession)
        let currentAlarmID = try #require(session.entries.first?.id)
        scheduler.fire(id: currentAlarmID, sendsUpdate: false)
        clock.advance(by: .seconds(30))
        await viewModel.refresh()

        #expect(viewModel.state == .running(deadline: Date(timeIntervalSinceReferenceDate: 60)))
        #expect(viewModel.isAwaitingRepeatCycleAcknowledgement)

        await viewModel.cancelAlarm()

        #expect(viewModel.state == .ready)
        #expect(viewModel.displayText == "0:30")
        #expect(!viewModel.isRepeatEnabled)
        #expect(!viewModel.isAwaitingRepeatCycleAcknowledgement)
        #expect(!viewModel.isAwaitingCompletionAcknowledgement)
        #expect(store.snapshot == PersistedTimerSnapshot(selectedDurationSeconds: 30, state: .ready))
        #expect(scheduler.scheduledAlarms.isEmpty)
        #expect(scheduler.stoppedAlarmIDs.contains(currentAlarmID))
        #expect(Set(scheduler.cancelledAlarmIDs).isSuperset(of: Set(session.entries.dropFirst().map(\.id))))
    }

    @Test func elapsedRepeatTimerContinuesWhenTheAppReturns() async {
        let store = InMemoryTimerStateStore()
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let viewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: store,
            alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager()
        )

        await viewModel.applicationDidBecomeActive()
        await viewModel.toggleRepeat()
        await viewModel.start()
        viewModel.applicationDidBecomeInactive()
        clock.advance(by: .seconds(30))

        await viewModel.applicationDidBecomeActive()

        #expect(viewModel.state == .running(deadline: Date(timeIntervalSinceReferenceDate: 60)))
        #expect(viewModel.isRepeatEnabled)
        #expect(viewModel.isAwaitingRepeatCycleAcknowledgement)
        #expect(viewModel.displayText == "0:30")
    }

    @Test func elapsedRepeatTimerReconstructsTheLatestCycleAfterLaunch() async {
        let store = InMemoryTimerStateStore()
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let firstViewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: store,
            alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager()
        )

        await firstViewModel.applicationDidBecomeActive()
        await firstViewModel.toggleRepeat()
        await firstViewModel.start()
        firstViewModel.applicationDidBecomeInactive()
        clock.advance(by: .seconds(95))

        let restoredViewModel = TimerViewModel(clock: clock, timerStateStore: store, alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())

        #expect(restoredViewModel.state == .running(deadline: Date(timeIntervalSinceReferenceDate: 120)))
        #expect(restoredViewModel.isRepeatEnabled)
        #expect(restoredViewModel.isAwaitingRepeatCycleAcknowledgement)
        #expect(restoredViewModel.displayText == "0:25")
        #expect(restoredViewModel.completionCount == 1)
    }

    @Test func legacySnapshotDecodesWithMilestoneFourDefaults() async throws {
        let data = Data("""
        {
          "selectedDurationSeconds": 30,
          "state": { "kind": "ready" }
        }
        """.utf8)

        let snapshot = try JSONDecoder().decode(PersistedTimerSnapshot.self, from: data)

        #expect(!snapshot.isRepeatEnabled)
        #expect(snapshot.presets == [.defaultPreset])
        #expect(!snapshot.isAwaitingRepeatCycleAcknowledgement)
    }

    @Test func corruptUserDefaultsDataFallsBackToTheDefaultTimer() async throws {
        let suiteName = "TimerViewModelTests.corruptUserDefaultsData"
        let userDefaults = try #require(UserDefaults(suiteName: suiteName))
        userDefaults.removePersistentDomain(forName: suiteName)
        defer {
            userDefaults.removePersistentDomain(forName: suiteName)
        }
        userDefaults.set(Data("not a timer snapshot".utf8), forKey: UserDefaultsTimerStateStore.storageKey)

        let viewModel = TimerViewModel(timerStateStore: UserDefaultsTimerStateStore(userDefaults: userDefaults), alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())

        #expect(viewModel.selectedDuration == .seconds(30))
        #expect(viewModel.state == .ready)
        #expect(userDefaults.data(forKey: UserDefaultsTimerStateStore.storageKey) == nil)
    }

    @Test func timerLinkConfiguresAReadyTimerAndDisablesRepeat() async throws {
        let store = InMemoryTimerStateStore()
        let viewModel = TimerViewModel(timerStateStore: store, alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())
        let request = try TimerLinkParser.parse(try url("kitchenclock://timer?seconds=75"))

        await viewModel.toggleRepeat()
        let result = await viewModel.applyTimerLink(request)

        #expect(result == .configured)
        #expect(viewModel.selectedDuration == .seconds(75))
        #expect(viewModel.state == .ready)
        #expect(!viewModel.isRepeatEnabled)
        #expect(!viewModel.isAwaitingRepeatCycleAcknowledgement)
        #expect(store.snapshot == PersistedTimerSnapshot(selectedDurationSeconds: 75, state: .ready))
    }

    @Test func timerLinkConfiguresAFinishedTimer() async throws {
        let store = InMemoryTimerStateStore()
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let viewModel = TimerViewModel(clock: clock, timerStateStore: store, alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())
        let request = try TimerLinkParser.parse(try url("kitchenclock://timer?seconds=75"))

        await viewModel.start()
        clock.advance(by: .seconds(30))
        await viewModel.refresh()

        #expect(viewModel.state == .finished)

        let result = await viewModel.applyTimerLink(request)

        #expect(result == .configured)
        #expect(viewModel.selectedDuration == .seconds(75))
        #expect(viewModel.state == .ready)
        #expect(!viewModel.isRepeatEnabled)
        #expect(store.snapshot == PersistedTimerSnapshot(selectedDurationSeconds: 75, state: .ready))
    }

    @Test func timerLinkDoesNotReplaceARunningTimer() async throws {
        let store = InMemoryTimerStateStore()
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let viewModel = TimerViewModel(clock: clock, timerStateStore: store, alarmScheduler: TestTimerAlarmScheduler(), liveActivityManager: TestTimerLiveActivityManager())
        let request = try TimerLinkParser.parse(try url("kitchenclock://timer?seconds=75"))

        await viewModel.toggleRepeat()
        await viewModel.start()
        let originalState = viewModel.state
        let originalSnapshot = store.snapshot

        let result = await viewModel.applyTimerLink(request)

        #expect(result == .rejectedWhileTimerIsActive)
        #expect(viewModel.selectedDuration == .seconds(30))
        #expect(viewModel.state == originalState)
        #expect(viewModel.isRepeatEnabled)
        #expect(!viewModel.isAwaitingRepeatCycleAcknowledgement)
        #expect(store.snapshot == originalSnapshot)
    }

    private func url(_ string: String) throws -> URL {
        try #require(URL(string: string))
    }
}
