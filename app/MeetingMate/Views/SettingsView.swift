import SwiftUI
import AppKit
import EventKit
import ServiceManagement

// MARK: - Settings

struct SettingsView: View {
    @ObservedObject private var prefs = Preferences.shared
    @State private var calendars: [EKCalendar] = []
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    private let service = CalendarService()

    var body: some View {
        Form {
            Section("Menu bar") {
                Toggle("Show meeting title", isOn: $prefs.showTitle)
                Stepper("Title length: \(prefs.maxTitleLength) characters", value: $prefs.maxTitleLength, in: 10...50, step: 2)
                Picker("Count down when within", selection: $prefs.showWithinMinutes) {
                    Text("30 min").tag(30); Text("1 hour").tag(60); Text("2 hours").tag(120); Text("4 hours").tag(240); Text("All day").tag(1440)
                }
                Text("Later meetings show their start time instead (e.g. “Standup at 3:30 PM”).")
                    .font(.caption).foregroundColor(.secondary)
            }

            Section("Which events count") {
                Toggle("Only events with guests or a call link", isOn: $prefs.onlyMeetingsWithGuestsOrLink)
                Toggle("Include events I declined", isOn: $prefs.includeDeclined)
            }

            Section("Calendars") {
                if calendars.isEmpty { Text("No calendars (grant access first).").foregroundColor(.secondary) }
                ForEach(calendars, id: \.calendarIdentifier) { cal in
                    Toggle(isOn: binding(for: cal)) {
                        HStack {
                            Circle().fill(Color(nsColor: cal.color ?? .systemBlue)).frame(width: 8, height: 8)
                            Text(cal.title)
                            Text(cal.source.title).font(.caption).foregroundColor(.secondary)
                        }
                    }
                }
            }

            Section("General") {
                Toggle("Remind me 1 minute before (click to join)", isOn: $prefs.remindOneMinuteBefore)
                    .onChange(of: prefs.remindOneMinuteBefore) { on in if on { Notifier.shared.requestPermission() } }
                Toggle("Launch at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { on in
                        do { if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } }
                        catch { launchAtLogin = SMAppService.mainApp.status == .enabled }
                    }
                Text("Global shortcut: ⌥⌘J joins the meeting in progress or starting within 15 minutes.")
                    .font(.caption).foregroundColor(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 460, height: 560)
        .onAppear { calendars = service.access == .granted ? service.calendars() : [] }
    }

    private func binding(for cal: EKCalendar) -> Binding<Bool> {
        Binding(
            get: { prefs.enabledCalendarIDs?.contains(cal.calendarIdentifier) ?? true },
            set: { on in
                var set = prefs.enabledCalendarIDs ?? Set(calendars.map(\.calendarIdentifier))
                if on { set.insert(cal.calendarIdentifier) } else { set.remove(cal.calendarIdentifier) }
                prefs.enabledCalendarIDs = set
            })
    }
}

// MARK: - Window controller

@MainActor
final class SettingsWindowController {
    static let shared = SettingsWindowController()
    private var window: NSWindow?

    func show() {
        if let window { window.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true); return }
        let hosting = NSHostingController(rootView: SettingsView())
        hosting.sizingOptions = []
        let w = NSWindow(contentViewController: hosting)
        w.title = "MeetingMate Settings"
        w.styleMask = [.titled, .closable]
        w.setContentSize(NSSize(width: 460, height: 560))
        w.center()
        w.isReleasedWhenClosed = false
        w.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        window = w
    }
}
