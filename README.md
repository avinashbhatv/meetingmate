# MeetingMate

> Website: https://avinashbhatv.github.io/meetingmate/ · Download: https://github.com/avinashbhatv/meetingmate/releases/latest
> Source code is in [`app/`](app/); the website files are at the repo root.


A tiny macOS **menu-bar app** that always tells you what's next on your calendar — **"Standup in 4m"** — and joins the call with one key. Separate from CopyBrain and PortPeek; no shared code.

## Features
- **Live countdown in the menu bar**
  - Next meeting: `Standup in 4m` · `Design review in 1h 5m` · `Offsite at 3:30 PM` (far away) · `Sync starting now`
  - In a meeting: `Design review · 20m left`. If the next one starts within 5 minutes it takes over.
  - Nothing left: `No more meetings`.
- **One-key join.** Global shortcut **⌥⌘J** opens the call for the meeting in progress or starting within 15 minutes (otherwise the next one with a link). In the popup press **J**. Right-click the menu-bar item for "Join …".
- **Day at a glance** (click the menu-bar item): today's agenda with calendar colours, "NOW" marker and progress bar, past meetings dimmed, all-day events, tomorrow's first meetings, "N meetings · 3h 30m booked" and "Free for 25m".
- **Call links detected automatically** from the event URL, location and notes: Zoom, Microsoft Teams, Google Meet, Webex, GoTo, Whereby, BlueJeans, Chime, Jitsi — including Outlook *SafeLinks*-wrapped URLs.
- **Optional reminder** 1 minute before (notification — click it to join).
- **Settings** (right-click → Settings…): title on/off and length, when to start counting down, only events with guests or a call link, include declined, pick which calendars count, launch at login.

## Privacy
Reads your calendar **locally through macOS Calendar (EventKit)** — Google, iCloud, Exchange/Outlook accounts you've added to Calendar.app all work. No network access, no accounts, nothing leaves your Mac. On first launch macOS asks for Calendar access (System Settings → Privacy & Security → Calendars to change it).

## Build & install
```bash
swift build            # dev build (notifications are disabled outside a .app bundle)
./scripts/build-app.sh # universal .app + MeetingMate-1.0.0.dmg
```
Drag **MeetingMate.app** from the DMG to Applications.

### First launch on another Mac
Builds are **ad-hoc signed, not notarized**, so macOS shows an "unidentified developer" warning: right-click → **Open**, or `xattr -dr com.apple.quarantine /Applications/MeetingMate.app`. Warning-free installs need an Apple Developer ID:
```bash
SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" NOTARY_PROFILE=<profile> ./scripts/build-app.sh
```
Because ad-hoc signatures change on every build, macOS may ask for Calendar access again after you reinstall a new build.

## Layout
`MeetingMate/Core` (EventKit service, link detection, countdown logic, hotkey, notifications) · `MeetingMate/ViewModel` · `MeetingMate/Views` (agenda popover, settings) · `MeetingMateTests` (run with `swift test` when Xcode is installed).
