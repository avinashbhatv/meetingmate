import Foundation

// MARK: - Meeting

struct Meeting: Identifiable, Equatable {
    let id: String
    let title: String
    let start: Date
    let end: Date
    let isAllDay: Bool
    let calendarName: String
    /// sRGB components of the calendar colour.
    let colorRGB: (r: Double, g: Double, b: Double)
    let link: MeetingLink?
    let location: String?
    let attendeeCount: Int

    static func == (l: Meeting, r: Meeting) -> Bool { l.id == r.id && l.start == r.start && l.end == r.end && l.title == r.title }

    func isOngoing(at now: Date) -> Bool { start <= now && now < end }
    var duration: TimeInterval { end.timeIntervalSince(start) }
}
