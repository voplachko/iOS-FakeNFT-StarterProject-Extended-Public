import Foundation
import Observation

@MainActor
@Observable
final class OnboardingViewModel {
    struct TimerKey: Hashable {
        let index: Int
        let hasStarted: Bool
        let startedAt: Date
        let isPaused: Bool
        let autoAdvances: Bool
    }

    // MARK: - State

    let pages: [OnboardingPage]
    let pageDuration: TimeInterval
    private(set) var index = 0
    private(set) var hasStarted: Bool
    private(set) var isPaused = false
    private(set) var isFinished = false
    private(set) var autoAdvances = true

    private var startedAt: Date
    private var elapsedBeforePause: TimeInterval = 0

    var currentPage: OnboardingPage {
        pages[index]
    }

    var isLastPage: Bool {
        index == pages.count - 1
    }

    var timerKey: TimerKey {
        TimerKey(
            index: index,
            hasStarted: hasStarted,
            startedAt: startedAt,
            isPaused: isPaused,
            autoAdvances: autoAdvances
        )
    }

    // MARK: - Init

    init(
        pages: [OnboardingPage] = OnboardingPage.all,
        pageDuration: TimeInterval = OnboardingViewModel.defaultPageDuration,
        hasStarted: Bool = true,
        now: Date = .now
    ) {
        self.pages = pages
        self.pageDuration = pageDuration
        self.hasStarted = hasStarted
        startedAt = now
    }

    static let defaultPageDuration: TimeInterval = 5

    // MARK: - Progress

    func progress(at date: Date) -> Double {
        guard autoAdvances else { return 1 }
        guard hasStarted else { return 0 }
        let elapsed = isPaused
            ? elapsedBeforePause
            : elapsedBeforePause + date.timeIntervalSince(startedAt)
        return min(1, max(0, elapsed / pageDuration))
    }

    func segmentProgress(_ segment: Int, at date: Date) -> Double {
        if segment < index { return 1 }
        if segment > index { return 0 }
        return progress(at: date)
    }

    func remainingTime(at date: Date) -> TimeInterval {
        pageDuration * (1 - progress(at: date))
    }

    // MARK: - Navigation

    func next(at date: Date = .now) {
        guard !isLastPage else { return }
        index += 1
        restartSegment(at: date)
    }

    func previous(at date: Date = .now) {
        if index > 0 {
            index -= 1
        }
        restartSegment(at: date)
    }

    func timerFired(at date: Date = .now) {
        guard hasStarted, autoAdvances, !isPaused, !isLastPage, progress(at: date) >= 1 else { return }
        next(at: date)
    }

    func finish() {
        isFinished = true
    }

    // MARK: - Playback

    func start(at date: Date = .now) {
        guard !hasStarted else { return }
        hasStarted = true
        restartSegment(at: date)
    }

    func pause(at date: Date = .now) {
        guard !isPaused else { return }
        elapsedBeforePause += date.timeIntervalSince(startedAt)
        isPaused = true
    }

    func resume(at date: Date = .now) {
        guard isPaused else { return }
        startedAt = date
        isPaused = false
    }

    func setAutoAdvances(_ value: Bool, at date: Date = .now) {
        guard autoAdvances != value else { return }
        autoAdvances = value
        restartSegment(at: date)
    }

    // MARK: - Private

    private func restartSegment(at date: Date) {
        startedAt = date
        elapsedBeforePause = 0
    }
}
