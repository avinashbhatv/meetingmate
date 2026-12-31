import SwiftUI

// MARK: - AgendaView (day at a glance)

struct AgendaView: View {
    @ObservedObject var viewModel: MeetingViewModel
    var onSettings: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            content
            Divider()
            footer
            copyright
        }
        .frame(width: 390, height: 540)
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(Date.now.formatted(.dateTime.weekday(.wide).month().day()))
                .font(.system(size: 16, weight: .bold))
            HStack(spacing: 6) {
                Text(viewModel.summary)
                if let free = viewModel.freeText { Text("· \(free)").foregroundColor(.green) }
            }
            .font(.system(size: 11))
            .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
    }

    // MARK: Content

    @ViewBuilder private var content: some View {
        switch viewModel.access {
        case .granted: agenda
        case .notDetermined: permission(message: "MeetingMate reads your Mac's calendar (locally, nothing leaves your Mac) to show your next meeting.", button: "Allow Calendar Access")
        case .denied: permission(message: "Calendar access is turned off. Enable MeetingMate under Privacy & Security → Calendars.", button: "Open Settings")
        }
    }

    private func permission(message: String, button: String) -> some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "calendar.badge.exclamationmark").font(.system(size: 36)).foregroundColor(.secondary)
            Text(message).multilineTextAlignment(.center).font(.callout).padding(.horizontal, 24)
            Button(button) { viewModel.requestAccess() }.buttonStyle(.borderedProminent)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var agenda: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if !viewModel.allDay.isEmpty {
                    ForEach(viewModel.allDay) { m in
                        HStack(spacing: 6) {
                            Image(systemName: "sun.max").foregroundColor(.secondary)
                            Text(m.title).font(.system(size: 11)).lineLimit(1)
                            Spacer()
                        }
                        .padding(.horizontal, 12).padding(.vertical, 3)
                    }
                    Divider().padding(.vertical, 4)
                }

                if viewModel.today.isEmpty {
                    Text("Nothing scheduled today 🎉").foregroundColor(.secondary).padding(12)
                }
                ForEach(viewModel.today) { m in
                    MeetingRow(meeting: m, now: viewModel.now, isJoinTarget: viewModel.joinTarget?.id == m.id,
                               onJoin: { viewModel.join(m) })
                }

                if !viewModel.tomorrow.isEmpty {
                    Text("TOMORROW").font(.system(size: 10, weight: .bold)).foregroundColor(.secondary)
                        .padding(.horizontal, 12).padding(.top, 12).padding(.bottom, 2)
                    ForEach(viewModel.tomorrow.prefix(5)) { m in
                        MeetingRow(meeting: m, now: viewModel.now, isJoinTarget: viewModel.joinTarget?.id == m.id,
                                   onJoin: { viewModel.join(m) })
                    }
                }
            }
            .padding(.vertical, 6)
        }
    }

    // MARK: Footer

    private var copyright: some View {
        Text("© 2026 - Avinash Bhat")
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 3)
            .background(Capsule().fill(Color(red: 0, green: 0.35, blue: 0.85)))
            .frame(maxWidth: .infinity)
            .padding(.bottom, 8)
    }

    private var footer: some View {
        HStack {
            if let target = viewModel.joinTarget, let link = target.link {
                Button { viewModel.join(target) } label: {
                    Label("Join \(link.service.rawValue)", systemImage: "video.fill")
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut("j", modifiers: [])
                .help("Press J — or ⌥⌘J from anywhere")
                Text("J").font(.system(size: 10, weight: .bold, design: .rounded))
                    .padding(.horizontal, 5).background(Color.secondary.opacity(0.2)).clipShape(RoundedRectangle(cornerRadius: 3))
            } else {
                Text("⌥⌘J joins your next meeting").font(.caption).foregroundColor(.secondary)
            }
            Spacer()
            Button("Settings", action: onSettings).buttonStyle(.link).font(.caption)
            Button("Quit") { NSApplication.shared.terminate(nil) }.buttonStyle(.link).font(.caption)
        }
        .padding(10)
    }
}

// MARK: - MeetingRow

struct MeetingRow: View {
    let meeting: Meeting
    let now: Date
    let isJoinTarget: Bool
    let onJoin: () -> Void

    private var isOngoing: Bool { meeting.isOngoing(at: now) }
    private var isPast: Bool { meeting.end <= now }
    private var color: Color { Color(red: meeting.colorRGB.r, green: meeting.colorRGB.g, blue: meeting.colorRGB.b) }

    private var timeText: String {
        let f = Date.FormatStyle(date: .omitted, time: .shortened)
        return "\(meeting.start.formatted(f)) – \(meeting.end.formatted(f))"
    }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 4)
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(meeting.title).font(.system(size: 13, weight: .semibold)).lineLimit(2)
                    if isOngoing {
                        Text("NOW").font(.system(size: 9, weight: .bold)).foregroundColor(.white)
                            .padding(.horizontal, 5).padding(.vertical, 1).background(Color.red).clipShape(Capsule())
                    }
                }
                Text(timeText + " · " + Countdown.shortDuration(meeting.duration))
                    .font(.system(size: 11)).foregroundColor(.secondary)
                HStack(spacing: 6) {
                    Text(meeting.calendarName)
                    if meeting.attendeeCount > 1 { Text("· \(meeting.attendeeCount) people") }
                    if let loc = meeting.location, meeting.link == nil, !loc.isEmpty { Text("· " + loc).lineLimit(1) }
                }
                .font(.system(size: 10)).foregroundColor(.secondary.opacity(0.8))

                if isOngoing {
                    ProgressView(value: min(max(now.timeIntervalSince(meeting.start) / meeting.duration, 0), 1))
                        .progressViewStyle(.linear).tint(color).padding(.top, 2)
                }
            }
            Spacer(minLength: 4)
            if let link = meeting.link, !isPast {
                Button(action: onJoin) {
                    Text(link.service.rawValue).font(.system(size: 11, weight: .medium))
                }
                .buttonStyle(.bordered).controlSize(.small)
                .tint(isJoinTarget ? .accentColor : nil)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 6)
        .opacity(isPast ? 0.45 : 1)
        .background(isOngoing ? color.opacity(0.10) : Color.clear)
    }
}
