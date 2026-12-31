import Foundation

// MARK: - Countdown (pure logic for the menu-bar text and "which meeting to join")

enum Countdown {

    struct Options {
        /// Show "Title in 1h 5m" only when the meeting is within this many minutes; later → "Title at 3:30 PM".
        var showWithinMinutes = 120
        /// If the next meeting starts within this window it takes over from the one in progress.
        var switchToNextMinutes = 5
        var maxTitleLength = 22
        var showTitle = true
    }

    /// "4m", "1h 5m", "now".
    static func shortDuration(_ interval: TimeInterval) -> String {
        let minutes = Int((max(interval, 0) / 60).rounded(.up))
        if minutes <= 0 { return "now" }
        if minutes < 60 { return "\(minutes)m" }
        let h = minutes / 60, m = minutes % 60
        return m == 0 ? "\(h)h" : "\(h)h \(m)m"
    }

    static func truncated(_ title: String, max: Int) -> String {
        title.count <= max ? title : String(title.prefix(max - 1)).trimmingCharacters(in: .whitespaces) + "…"
    }

    /// Text for the menu bar. `meetings` must be sorted by start and exclude all-day events.
    static func menuBarText(now: Date, meetings: [Meeting], options: Options = Options(),
                            timeFormatter: (Date) -> String = defaultTime) -> String {
        let ongoing = meetings.last { $0.isOngoing(at: now) }
        let upcoming = meetings.first { $0.start > now }

        func name(_ m: Meeting) -> String { options.showTitle ? truncated(m.title, max: options.maxTitleLength) : "Meeting" }

        if let next = upcoming, next.start.timeIntervalSince(now) <= Double(options.switchToNextMinutes * 60) {
            let delta = next.start.timeIntervalSince(now)
            return delta < 60 ? "\(name(next)) starting now" : "\(name(next)) in \(shortDuration(delta))"
        }
        if let current = ongoing {
            return "\(name(current)) · \(shortDuration(current.end.timeIntervalSince(now))) left"
        }
        if let next = upcoming {
            let delta = next.start.timeIntervalSince(now)
            if delta <= Double(options.showWithinMinutes * 60) { return "\(name(next)) in \(shortDuration(delta))" }
            return "\(name(next)) at \(timeFormatter(next.start))"
        }
        return "No more meetings"
    }

    static func defaultTime(_ d: Date) -> String {
        let f = DateFormatter(); f.timeStyle = .short; f.dateStyle = .none
        return f.string(from: d)
    }

    /// The meeting a "join" shortcut should open: the one in progress or starting within 15 min that
    /// has a link; otherwise the next upcoming one with a link.
    static func meetingToJoin(now: Date, meetings: [Meeting]) -> Meeting? {
        let withLink = meetings.filter { $0.link != nil && !$0.isAllDay }
        if let soon = withLink.first(where: { $0.isOngoing(at: now) || ($0.start > now && $0.start.timeIntervalSince(now) <= 15 * 60) }) {
            return soon
        }
        return withLink.first { $0.start > now }
    }
}
