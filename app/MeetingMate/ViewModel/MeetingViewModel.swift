import SwiftUI
import AppKit
import EventKit
import Combine

// MARK: - MeetingViewModel

@MainActor
final class MeetingViewModel: ObservableObject {

    @Published var now = Date()
    @Published var allDay: [Meeting] = []
    @Published var today: [Meeting] = []
    @Published var tomorrow: [Meeting] = []
    @Published var access: CalendarService.Access = .notDetermined
    @Published var statusText = "MeetingMate"

    let service = CalendarService()
    let prefs = Preferences.shared
    private var timer: Timer?
    private var cancellables = Set<AnyCancellable>()

    func start() async {
        Notifier.shared.setUp()
        access = service.access
        if access == .notDetermined {
            _ = await service.requestAccess()
            access = service.access
        }
        refresh()

        timer = Timer.scheduledTimer(withTimeInterval: 15, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        NotificationCenter.default.publisher(for: .EKEventStoreChanged)
            .sink { [weak self] _ in Task { @MainActor in self?.refresh() } }
            .store(in: &cancellables)
        prefs.objectWillChange
            .debounce(for: .milliseconds(150), scheduler: RunLoop.main)
            .sink { [weak self] _ in self?.refresh() }
            .store(in: &cancellables)
        if prefs.remindOneMinuteBefore { Notifier.shared.requestPermission() }
    }

    func refresh() {
        now = Date()
        access = service.access
        guard access == .granted else {
            allDay = []; today = []; tomorrow = []
            statusText = access == .notDetermined ? "MeetingMate" : "Calendar access needed"
            return
        }

        let cal = Calendar.current
        let startOfToday = cal.startOfDay(for: now)
        let startOfTomorrow = cal.date(byAdding: .day, value: 1, to: startOfToday)!
        let endOfTomorrow = cal.date(byAdding: .day, value: 2, to: startOfToday)!
        let all = service.meetings(from: startOfToday, to: endOfTomorrow, prefs: prefs)

        allDay = all.filter { $0.isAllDay && $0.start < startOfTomorrow }
        today = all.filter { !$0.isAllDay && $0.start < startOfTomorrow && $0.end > startOfToday }
        tomorrow = all.filter { !$0.isAllDay && $0.start >= startOfTomorrow }

        statusText = Countdown.menuBarText(now: now, meetings: today, options: prefs.countdownOptions)
        Notifier.shared.schedule(today + tomorrow, enabled: prefs.remindOneMinuteBefore, now: now)
    }

    // MARK: Derived

    /// The meeting the one-key join opens.
    var joinTarget: Meeting? { Countdown.meetingToJoin(now: now, meetings: today + tomorrow) }

    var summary: String {
        let booked = today.reduce(0) { $0 + $1.duration }
        guard !today.isEmpty else { return "No meetings today" }
        return "\(today.count) meeting\(today.count == 1 ? "" : "s") today · \(Countdown.shortDuration(booked)) booked"
    }

    /// "Free until 2:00 PM" / "Free for 1h 20m" — the gap before the next meeting, if you're not in one.
    var freeText: String? {
        guard today.first(where: { $0.isOngoing(at: now) }) == nil,
              let next = today.first(where: { $0.start > now }) else { return nil }
        return "Free for \(Countdown.shortDuration(next.start.timeIntervalSince(now)))"
    }

    // MARK: Actions

    func join(_ meeting: Meeting) {
        guard let url = meeting.link?.url else { return }
        NSWorkspace.shared.open(url)
    }

    func joinNext() {
        refresh()
        if let m = joinTarget { join(m) } else { NSSound.beep() }
    }

    func requestAccess() {
        Task {
            _ = await service.requestAccess()
            refresh()
            if access == .denied { CalendarService.openCalendarPrivacySettings() }
        }
    }
}
