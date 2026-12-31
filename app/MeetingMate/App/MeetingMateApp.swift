import SwiftUI
import AppKit
import Combine

// MARK: - MeetingMate

@main
struct MeetingMateApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    var body: some Scene { Settings { EmptyView() } }
}

// MARK: - AppDelegate (menu-bar item + popover)

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private let popover = NSPopover()
    private let viewModel = MeetingViewModel()
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "calendar", accessibilityDescription: "MeetingMate")
            button.imagePosition = .imageLeading
            button.title = " MeetingMate"
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        let hosting = NSHostingController(rootView: AgendaView(viewModel: viewModel, onSettings: { [weak self] in
            self?.popover.performClose(nil)
            SettingsWindowController.shared.show()
        }))
        hosting.sizingOptions = []   // fixed-size popover; avoids AppKit constraint-loop crashes
        popover.contentViewController = hosting
        popover.contentSize = NSSize(width: 390, height: 540)
        popover.behavior = .transient

        viewModel.$statusText
            .receive(on: RunLoop.main)
            .sink { [weak self] text in self?.statusItem.button?.title = " " + text }
            .store(in: &cancellables)

        HotkeyManager.shared.onPressed = { [weak self] in self?.viewModel.joinNext() }
        HotkeyManager.shared.register()

        Task { await viewModel.start() }
    }

    func applicationWillTerminate(_ notification: Notification) {
        HotkeyManager.shared.unregister()
    }

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        if NSApp.currentEvent?.type == .rightMouseUp {
            showContextMenu()
        } else if popover.isShown {
            popover.performClose(nil)
        } else {
            viewModel.refresh()
            popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    private func showContextMenu() {
        let menu = NSMenu()
        let join = NSMenuItem(title: viewModel.joinTarget.map { "Join “\($0.title)”" } ?? "No meeting to join",
                              action: #selector(joinNext), keyEquivalent: "")
        join.target = self
        join.isEnabled = viewModel.joinTarget != nil
        menu.addItem(join)
        menu.addItem(.separator())
        let settings = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)
        menu.addItem(NSMenuItem(title: "Quit MeetingMate", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil   // restore left-click → popover behaviour
    }

    @objc private func joinNext() { viewModel.joinNext() }
    @objc private func openSettings() { SettingsWindowController.shared.show() }
}
