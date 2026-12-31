import Foundation
import EventKit
import AppKit

// MARK: - CalendarService (reads the local Calendar database via EventKit — no network, no accounts)

@MainActor
final class CalendarService {
    let store = EKEventStore()

    enum Access { case notDetermined, granted, denied }

    var access: Access {
        // 3 == fullAccess (macOS 14) / authorized (macOS 13)
        switch EKEventStore.authorizationStatus(for: .event).rawValue {
        case 0: return .notDetermined
        case 3: return .granted
        default: return .denied
        }
    }

    func requestAccess() async -> Bool {
        do {
            if #available(macOS 14.0, *) { return try await store.requestFullAccessToEvents() }
            return try await store.requestAccess(to: .event)
        } catch { return false }
    }

    func calendars() -> [EKCalendar] {
        store.calendars(for: .event).sorted { ($0.source.title, $0.title) < ($1.source.title, $1.title) }
    }

    /// Meetings between `start` and `end`, filtered by the user's preferences.
    func meetings(from start: Date, to end: Date, prefs: Preferences) -> [Meeting] {
        guard access == .granted else { return [] }
        let cals = calendars().filter { prefs.enabledCalendarIDs?.contains($0.calendarIdentifier) ?? true }
        guard !cals.isEmpty else { return [] }

        let events = store.events(matching: store.predicateForEvents(withStart: start, end: end, calendars: cals))
        return events.compactMap { e -> Meeting? in
            if e.status == .canceled { return nil }
            if !prefs.includeDeclined,
               e.attendees?.first(where: { $0.isCurrentUser })?.participantStatus == .declined { return nil }

            let link = MeetingLink.find(in: [e.url?.absoluteString, e.location, e.notes])
            let guests = e.attendees?.count ?? 0
            if prefs.onlyMeetingsWithGuestsOrLink, !e.isAllDay, link == nil, guests == 0 { return nil }

            let c = (e.calendar.color ?? .systemBlue).usingColorSpace(.sRGB) ?? .systemBlue
            return Meeting(
                id: (e.eventIdentifier ?? UUID().uuidString) + "@\(e.startDate.timeIntervalSince1970)",
                title: e.title ?? "(No title)",
                start: e.startDate, end: e.endDate, isAllDay: e.isAllDay,
                calendarName: e.calendar.title,
                colorRGB: (Double(c.redComponent), Double(c.greenComponent), Double(c.blueComponent)),
                link: link, location: e.location, attendeeCount: guests)
        }
        .sorted { ($0.start, $0.end) < ($1.start, $1.end) }
    }

    static func openCalendarPrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
            NSWorkspace.shared.open(url)
        }
    }
}
