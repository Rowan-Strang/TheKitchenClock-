import Foundation
import SwiftUI
import Testing
@testable import TheKitchenClock

@MainActor
struct TimerLiveActivityIntegrationTests {
    @Test(arguments: [0, 11 * 60 + 59, 12 * 60 + 59, 23 * 60 + 59], [false, true])
    func widgetClockAnchorsTheFaceAndShuttersToLocalTime(minute: Int, twelveHour: Bool) throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Pacific/Auckland"))
        let midnight = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 9)))
        let start = midnight.addingTimeInterval(Double(minute * 60))
        let timing = SplitFlapTiming(wallClockAt: start.addingTimeInterval(37), calendar: calendar, twelveHour: twelveHour)
        let next = start.addingTimeInterval(60)
        let codeDuration = Double((twelveHour ? 3000 : 1000) + minute + 1) * 60

        #expect(next.timeIntervalSince(timing.clockInterval.lowerBound) == codeDuration)
        #expect(timing.frameCount == 40)
        #expect(timing.gateInterval(0).lowerBound.addingTimeInterval(codeDuration) == next.addingTimeInterval(-0.5))
        #expect(timing.gateInterval(30).lowerBound.addingTimeInterval(codeDuration) == next)
        #expect(abs(timing.gateInterval(40).lowerBound.addingTimeInterval(codeDuration).timeIntervalSince(next) - 10.0 / 60) < 0.000_001)
    }

    @Test(arguments: [1, 30, 60, 90, 3_601, 28_800, 36_000])
    func splitFlapFollowsTheDeadlineIncludingPartialMinutes(seconds: Int) {
        let start = Date(timeIntervalSinceReferenceDate: 17.25)
        let deadline = start.addingTimeInterval(Double(seconds))
        let timing = SplitFlapTiming(start: start, deadline: deadline)
        let firstFlip = start.addingTimeInterval(Double((seconds - 1) % 60 + 1))

        #expect(timing.supportsAnimation)
        #expect(timing.clockInterval.upperBound == deadline)
        #expect(timing.clockInterval.lowerBound == deadline.addingTimeInterval(-700 * 60))
        #expect(timing.gateInterval(30).lowerBound.addingTimeInterval(60) == firstFlip)
        #expect(timing.gateInterval(0).upperBound == deadline.addingTimeInterval(-0.5))
        #expect(timing.gateInterval(30).upperBound == deadline)
        #expect(timing.gateInterval(40).upperBound == deadline.addingTimeInterval(10.0 / 60))
        #expect(timing.artworkInterval.upperBound == deadline.addingTimeInterval(1))
    }

    @Test func expandedIslandSamplesEveryOtherPoseWithoutShiftingTheFlip() {
        let start = Date(timeIntervalSinceReferenceDate: 17.25)
        let deadline = start.addingTimeInterval(90)
        let lockScreen = SplitFlapTiming(start: start, deadline: deadline)
        let island = SplitFlapTiming(start: start, deadline: deadline, playback: .expanded)

        #expect(lockScreen.frameCount == 40)
        #expect(island.frameCount == 20)
        #expect(island.clockInterval == lockScreen.clockInterval)
        #expect(island.artworkInterval == lockScreen.artworkInterval)
        for frame in 0...island.frameCount {
            #expect(island.artworkFrame(frame) == frame * 2)
            #expect(island.gateInterval(frame) == lockScreen.gateInterval(frame * 2))
        }
    }

    @Test func compactIslandLandsOnTheMinuteAndSettlesAfterTwoMoreFrames() {
        let start = Date(timeIntervalSinceReferenceDate: 17.25)
        let deadline = start.addingTimeInterval(90)
        let timing = SplitFlapTiming(start: start, deadline: deadline, playback: .compact)

        #expect(timing.frameCount == 10)
        #expect(timing.artworkFrame(0) == 0)
        #expect(timing.artworkFrame(8) == 30)
        #expect(timing.artworkFrame(9) == 35)
        #expect(timing.artworkFrame(10) == 40)
        #expect(timing.gateInterval(8).lowerBound.addingTimeInterval(60) == start.addingTimeInterval(30))
        for boundary in 0...timing.frameCount {
            let offset = Double(boundary - 8) / 20
            #expect(timing.gateInterval(boundary).upperBound == deadline.addingTimeInterval(offset))
        }
    }

    @Test func compactHoursUseTheRoundedMinuteCount() {
        let start = Date(timeIntervalSinceReferenceDate: 0)
        let hour = start.addingTimeInterval(3_600)
        let shorter = SplitFlapTiming(start: start, deadline: hour.addingTimeInterval(-60), playback: .compact)
        let longer = SplitFlapTiming(start: start, deadline: hour.addingTimeInterval(-59), playback: .compact)
        #expect(!shorter.hoursCanChange)
        #expect(longer.hoursCanChange)
    }

    @Test(arguments: [0, 36_001, 359_999])
    func splitFlapAvoidsUnmappedMinuteCodes(seconds: Int) {
        let start = Date(timeIntervalSinceReferenceDate: 0)
        let timing = SplitFlapTiming(start: start, deadline: start.addingTimeInterval(Double(seconds)))
        #expect(!timing.supportsAnimation)
    }

    @Test(arguments: [TimerLiveActivityStyle.splitFlap, .kitchenTimer])
    func activityStyleDefaultsToClassicAndStaysWithItsSession(style: TimerLiveActivityStyle) throws {
        let suite = "TimerLiveActivityStyle.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        #expect(TimerLiveActivityStyle.preference(in: defaults) == .classic)
        defaults.set(style.rawValue, forKey: TimerLiveActivityStyle.storageKey)
        let attributes = TimerLiveActivityAttributes(sessionID: UUID(), style: .preference(in: defaults))
        defaults.set("unknown", forKey: TimerLiveActivityStyle.storageKey)

        let data = try JSONEncoder().encode(attributes)
        let restored = try JSONDecoder().decode(TimerLiveActivityAttributes.self, from: data)
        #expect(restored.style == style)
        #expect(TimerLiveActivityStyle.preference(in: defaults) == .classic)
    }

    @Test func activityCreatedBeforeStyleSelectionStillDecodes() throws {
        let id = UUID()
        let data = try JSONEncoder().encode(["sessionID": id])
        let attributes = try JSONDecoder().decode(TimerLiveActivityAttributes.self, from: data)
        #expect(attributes.sessionID == id)
        #expect(attributes.style == nil)
    }

    @Test(arguments: [1, 2, 9, 28_800])
    func systemDigitsChangeOnHalfSecondsAndTheAlarmKeepsItsDeadline(seconds: Int) async throws {
        let start = Date(timeIntervalSinceReferenceDate: 0)
        let deadline = start.addingTimeInterval(Double(seconds))
        let clock = TestTimerClock(start)
        let scheduler = TestTimerAlarmScheduler()
        let activity = TestTimerLiveActivityManager()
        let viewModel = TimerViewModel(
            selectedDuration: .seconds(seconds),
            clock: clock,
            timerStateStore: InMemoryTimerStateStore(),
            alarmScheduler: scheduler,
            liveActivityManager: activity
        )

        await viewModel.start()
        let alarm = try #require(scheduler.scheduledAlarms.values.first)
        let interval = try #require(viewModel.runningCountdownInterval)
        #expect(alarm.deadline == deadline)
        #expect(activity.currentState == .countdown(sessionID: alarm.id, startDate: start, deadline: deadline))
        #expect(interval == start...deadline)

        let format = TimerDisplayTiming.format(start: interval.lowerBound, deadline: interval.upperBound)
        #expect(String(format.format(start.addingTimeInterval(0.49)).characters)
            == TimerDurationFormatter.string(for: .seconds(seconds)))
        #expect(String(format.format(start.addingTimeInterval(0.5)).characters)
            == TimerDurationFormatter.string(for: .seconds(seconds - 1)))

        clock.advance(by: .seconds(Double(seconds) - 0.5))
        await viewModel.refresh()
        #expect(String(format.format(clock.now()).characters) == "0:00")
        #expect(viewModel.displayText == "0:00")
        #expect(viewModel.state == .running(deadline: deadline))
        #expect(activity.currentState == .countdown(sessionID: alarm.id, startDate: start, deadline: deadline))

        clock.advance(by: .milliseconds(500))
        await viewModel.refresh()
        #expect(viewModel.state == .finished)
    }

    @Test func oneShotActivityCountsDownThenEndsOnAcknowledgement() async throws {
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let scheduler = TestTimerAlarmScheduler()
        let activity = TestTimerLiveActivityManager()
        let viewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: InMemoryTimerStateStore(),
            alarmScheduler: scheduler,
            liveActivityManager: activity
        )

        await viewModel.start()
        let alarmID = try #require(scheduler.scheduledAlarms.keys.first)
        #expect(activity.currentState == .countdown(
            sessionID: alarmID,
            startDate: Date(timeIntervalSinceReferenceDate: 0),
            deadline: Date(timeIntervalSinceReferenceDate: 30)
        ))

        clock.advance(by: .seconds(30))
        await viewModel.refresh()
        #expect(activity.currentState == .finished(
            sessionID: alarmID,
            startDate: Date(timeIntervalSinceReferenceDate: 0),
            deadline: Date(timeIntervalSinceReferenceDate: 30)
        ))

        await viewModel.acknowledgeCompletion()
        #expect(activity.currentState == .inactive)
    }

    @Test func activityUnavailabilityDoesNotBlockAnAlarm() async {
        let scheduler = TestTimerAlarmScheduler()
        let activity = TestTimerLiveActivityManager()
        activity.canStart = false
        let viewModel = TimerViewModel(
            timerStateStore: InMemoryTimerStateStore(),
            alarmScheduler: scheduler,
            liveActivityManager: activity
        )

        await viewModel.start()

        #expect(viewModel.isRunning)
        #expect(scheduler.scheduledAlarms.count == 1)
        #expect(activity.currentState == .inactive)
    }

    @Test func schedulingFailureNeverStartsAnActivity() async {
        let scheduler = TestTimerAlarmScheduler()
        scheduler.failingScheduleAttempts = [1]
        let activity = TestTimerLiveActivityManager()
        let viewModel = TimerViewModel(
            timerStateStore: InMemoryTimerStateStore(),
            alarmScheduler: scheduler,
            liveActivityManager: activity
        )

        await viewModel.start()

        #expect(viewModel.state == .ready)
        #expect(activity.updates.isEmpty)
    }

    @Test func resetEndsTheActivity() async {
        let activity = TestTimerLiveActivityManager()
        let viewModel = TimerViewModel(
            timerStateStore: InMemoryTimerStateStore(),
            alarmScheduler: TestTimerAlarmScheduler(),
            liveActivityManager: activity
        )

        await viewModel.start()
        await viewModel.reset()

        #expect(activity.currentState == .inactive)
    }

    @Test func alertingRepeatAlarmAdvancesTheSameActivityBeforeDismissal() async throws {
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let scheduler = TestTimerAlarmScheduler()
        let store = InMemoryTimerStateStore()
        let activity = TestTimerLiveActivityManager()
        let viewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: store,
            alarmScheduler: scheduler,
            liveActivityManager: activity
        )

        await viewModel.applicationDidBecomeActive()
        await viewModel.enableRepeatAndStart()
        let session = try #require(store.snapshot?.loopAlarmSession)
        let firstID = try #require(session.entries.first?.id)

        clock.advance(by: .seconds(30))
        scheduler.fire(id: firstID)
        await viewModel.applicationDidBecomeActive()

        let nextCycle = TimerLiveActivityState.countdown(
            sessionID: session.id,
            startDate: Date(timeIntervalSinceReferenceDate: 30),
            deadline: Date(timeIntervalSinceReferenceDate: 60)
        )
        #expect(activity.currentState == nextCycle)
        #expect(viewModel.isAwaitingRepeatCycleAcknowledgement)

        await viewModel.acknowledgeCompletion()
        #expect(activity.currentState == nextCycle)
    }

    @Test func missedRepeatCyclesCatchUpOnAppReturn() async throws {
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let scheduler = TestTimerAlarmScheduler()
        let store = InMemoryTimerStateStore()
        let activity = TestTimerLiveActivityManager()
        let firstViewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: store,
            alarmScheduler: scheduler,
            liveActivityManager: activity
        )

        await firstViewModel.applicationDidBecomeActive()
        await firstViewModel.enableRepeatAndStart()
        let sessionID = try #require(store.snapshot?.loopAlarmSession?.id)
        firstViewModel.applicationDidBecomeInactive()
        clock.advance(by: .seconds(95))

        let restoredViewModel = TimerViewModel(
            clock: clock,
            timerStateStore: store,
            alarmScheduler: scheduler,
            liveActivityManager: activity
        )
        await restoredViewModel.applicationDidBecomeActive()

        #expect(activity.currentState == .countdown(
            sessionID: sessionID,
            startDate: Date(timeIntervalSinceReferenceDate: 90),
            deadline: Date(timeIntervalSinceReferenceDate: 120)
        ))
    }

    @Test func changingRepeatModeKeepsTheActivityOnTheScheduledDeadline() async throws {
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let scheduler = TestTimerAlarmScheduler()
        let store = InMemoryTimerStateStore()
        let activity = TestTimerLiveActivityManager()
        let viewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: store,
            alarmScheduler: scheduler,
            liveActivityManager: activity
        )

        await viewModel.start()
        await viewModel.toggleRepeat()
        let sessionID = try #require(store.snapshot?.loopAlarmSession?.id)
        #expect(activity.currentState == .countdown(
            sessionID: sessionID,
            startDate: Date(timeIntervalSinceReferenceDate: 0),
            deadline: Date(timeIntervalSinceReferenceDate: 30)
        ))

        await viewModel.toggleRepeat()
        let keptAlarmID = try #require(store.snapshot?.oneShotAlarmID)
        #expect(activity.currentState == .countdown(
            sessionID: keptAlarmID,
            startDate: Date(timeIntervalSinceReferenceDate: 0),
            deadline: Date(timeIntervalSinceReferenceDate: 30)
        ))
    }

    @Test func stoppingARepeatingTimerEndsTheActivity() async {
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let activity = TestTimerLiveActivityManager()
        let viewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: InMemoryTimerStateStore(),
            alarmScheduler: TestTimerAlarmScheduler(),
            liveActivityManager: activity
        )

        await viewModel.applicationDidBecomeActive()
        await viewModel.enableRepeatAndStart()
        clock.advance(by: .seconds(30))
        await viewModel.refresh()
        await viewModel.cancelAlarm()

        #expect(activity.currentState == .inactive)
    }

    @Test func systemDismissalEndsOnlyTheMatchingOneShotActivity() async throws {
        let scheduler = TestTimerAlarmScheduler()
        let store = InMemoryTimerStateStore()
        let activity = TestTimerLiveActivityManager()
        let viewModel = TimerViewModel(
            timerStateStore: store,
            alarmScheduler: scheduler,
            liveActivityManager: activity
        )

        await viewModel.start()
        let alarmID = try #require(store.snapshot?.oneShotAlarmID)
        await OneShotAlarmCoordinator.handleSystemDismissal(
            alarmID: UUID(),
            store: store,
            liveActivityManager: activity
        )
        #expect(activity.currentState != .inactive)

        try scheduler.stop(id: alarmID)
        await OneShotAlarmCoordinator.handleSystemDismissal(
            alarmID: alarmID,
            store: store,
            liveActivityManager: activity
        )
        #expect(activity.currentState == .inactive)
        #expect(store.snapshot?.state == .ready)

        await viewModel.applicationDidBecomeActive()
        #expect(viewModel.state == .ready)
        #expect(activity.currentState == .inactive)
    }

    @Test func systemDismissalOfRepeatAlarmShowsTheNextCycle() async throws {
        let clock = TestTimerClock(Date(timeIntervalSinceReferenceDate: 0))
        let scheduler = TestTimerAlarmScheduler()
        let store = InMemoryTimerStateStore()
        let activity = TestTimerLiveActivityManager()
        let viewModel = TimerViewModel(
            selectedDuration: .seconds(30),
            clock: clock,
            timerStateStore: store,
            alarmScheduler: scheduler,
            liveActivityManager: activity
        )

        await viewModel.enableRepeatAndStart()
        let session = try #require(store.snapshot?.loopAlarmSession)
        let firstID = try #require(session.entries.first?.id)
        clock.advance(by: .seconds(31))

        await LoopAlarmQueueCoordinator.handleSystemDismissal(
            alarmID: firstID,
            sessionID: session.id,
            cycleIndex: 1,
            now: clock.now(),
            scheduler: scheduler,
            store: store,
            liveActivityManager: activity
        )

        #expect(activity.currentState == .countdown(
            sessionID: session.id,
            startDate: Date(timeIntervalSinceReferenceDate: 30),
            deadline: Date(timeIntervalSinceReferenceDate: 60)
        ))
    }
}
