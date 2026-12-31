import XCTest
@testable import MeetingMate

final class CountdownTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_000_000)

    private func meeting(_ title: String, _ startMin: Double, _ endMin: Double, link: String? = nil) -> Meeting {
        Meeting(id: title, title: title, start: now.addingTimeInterval(startMin * 60), end: now.addingTimeInterval(endMin * 60),
                isAllDay: false, calendarName: "Work", colorRGB: (0, 0, 1),
                link: link.flatMap { MeetingLink.find(in: [$0]) }, location: nil, attendeeCount: 2)
    }

    func testUpcoming() {
        XCTAssertEqual(Countdown.menuBarText(now: now, meetings: [meeting("Standup", 4, 34)]), "Standup in 4m")
    }

    func testOngoingThenNextTakesOver() {
        let current = meeting("Review", -10, 20)
        XCTAssertEqual(Countdown.menuBarText(now: now, meetings: [current]), "Review · 20m left")
        XCTAssertEqual(Countdown.menuBarText(now: now, meetings: [current, meeting("Sync", 3, 30)]), "Sync in 3m")
    }

    func testNoMeetings() {
        XCTAssertEqual(Countdown.menuBarText(now: now, meetings: []), "No more meetings")
    }

    func testJoinTarget() {
        let a = meeting("A", 10, 20, link: "https://zoom.us/j/1")
        let b = meeting("B", 60, 90, link: "https://zoom.us/j/2")
        XCTAssertEqual(Countdown.meetingToJoin(now: now, meetings: [a, b])?.title, "A")
    }

    func testLinks() {
        XCTAssertEqual(MeetingLink.find(in: ["https://meet.google.com/abc-defg-hij)."])?.service, .meet)
        XCTAssertEqual(MeetingLink.find(in: ["https://x.safelinks.protection.outlook.com/?url=https%3A%2F%2Fa.zoom.us%2Fj%2F9&data=1"])?.url.host, "a.zoom.us")
        XCTAssertNil(MeetingLink.find(in: ["nothing"]))
    }
}
