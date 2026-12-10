import XCTest
@testable import iOS_FakeNFT_Extended

@MainActor
final class OnboardingViewModelTests: XCTestCase {
    private let start = Date(timeIntervalSinceReferenceDate: 0)

    private func makeViewModel() -> OnboardingViewModel {
        OnboardingViewModel(pageDuration: 5, now: start)
    }

    private func time(_ seconds: TimeInterval) -> Date {
        start.addingTimeInterval(seconds)
    }

    // MARK: - Progress

    func testProgressGrowsWithTime() {
        let viewModel = makeViewModel()

        XCTAssertEqual(viewModel.progress(at: time(0)), 0)
        XCTAssertEqual(viewModel.progress(at: time(2.5)), 0.5, accuracy: 0.001)
        XCTAssertEqual(viewModel.progress(at: time(10)), 1)
    }

    func testSegmentsBeforeCurrentAreFilledAndAfterAreEmpty() {
        let viewModel = makeViewModel()
        viewModel.next(at: time(1))

        XCTAssertEqual(viewModel.segmentProgress(0, at: time(2)), 1)
        XCTAssertEqual(viewModel.segmentProgress(1, at: time(2)), 0.2, accuracy: 0.001)
        XCTAssertEqual(viewModel.segmentProgress(2, at: time(2)), 0)
    }

    // MARK: - Auto advance

    func testTimerAdvancesOnlyWhenSegmentEnded() {
        let viewModel = makeViewModel()

        viewModel.timerFired(at: time(4))
        XCTAssertEqual(viewModel.index, 0, "Рано — страница ещё идёт")

        viewModel.timerFired(at: time(5))
        XCTAssertEqual(viewModel.index, 1)
        XCTAssertEqual(viewModel.progress(at: time(5)), 0, "Новая страница начинается с нуля")
    }

    func testLastPageStaysUntilUserFinishes() {
        let viewModel = makeViewModel()
        viewModel.next(at: time(0))
        viewModel.next(at: time(0))

        viewModel.timerFired(at: time(100))
        viewModel.next(at: time(100))

        XCTAssertEqual(viewModel.index, 2)
        XCTAssertTrue(viewModel.isLastPage)
        XCTAssertFalse(viewModel.isFinished)
    }

    // MARK: - Pause

    func testPauseFreezesProgressAndResumeContinues() {
        let viewModel = makeViewModel()

        viewModel.pause(at: time(2))
        XCTAssertEqual(viewModel.progress(at: time(30)), 0.4, accuracy: 0.001, "На паузе время не идёт")
        viewModel.timerFired(at: time(30))
        XCTAssertEqual(viewModel.index, 0)

        viewModel.resume(at: time(30))
        XCTAssertEqual(viewModel.progress(at: time(31)), 0.6, accuracy: 0.001)
        XCTAssertEqual(viewModel.remainingTime(at: time(31)), 2, accuracy: 0.001)
    }

    // MARK: - Navigation

    func testPreviousOnFirstPageRestartsIt() {
        let viewModel = makeViewModel()

        viewModel.previous(at: time(3))

        XCTAssertEqual(viewModel.index, 0)
        XCTAssertEqual(viewModel.progress(at: time(3)), 0)
    }

    func testPreviousGoesBackAndRestartsSegment() {
        let viewModel = makeViewModel()
        viewModel.next(at: time(1))

        viewModel.previous(at: time(2))

        XCTAssertEqual(viewModel.index, 0)
        XCTAssertEqual(viewModel.progress(at: time(2)), 0)
    }

    // MARK: - Accessibility

    func testWithoutAutoAdvancePagesDoNotMoveByThemselves() {
        let viewModel = makeViewModel()

        viewModel.setAutoAdvances(false, at: time(0))
        viewModel.timerFired(at: time(100))

        XCTAssertEqual(viewModel.index, 0)
        XCTAssertEqual(viewModel.progress(at: time(0)), 1, "Текущая полоска сразу заполнена")
    }

    func testFinish() {
        let viewModel = makeViewModel()

        viewModel.finish()

        XCTAssertTrue(viewModel.isFinished)
    }

    // MARK: - Start

    func testNothingRunsUntilStarted() {
        let viewModel = OnboardingViewModel(pageDuration: 5, hasStarted: false, now: start)

        XCTAssertEqual(viewModel.progress(at: time(30)), 0, "Под заставкой таймер стоит")
        viewModel.timerFired(at: time(30))
        XCTAssertEqual(viewModel.index, 0)

        viewModel.start(at: time(30))
        XCTAssertEqual(viewModel.progress(at: time(32.5)), 0.5, accuracy: 0.001, "Отсчёт — с момента старта")
        viewModel.timerFired(at: time(35))
        XCTAssertEqual(viewModel.index, 1)
    }
}
