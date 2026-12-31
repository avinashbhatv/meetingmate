import Foundation
import Combine

// MARK: - Preferences

final class Preferences: ObservableObject {
    static let shared = Preferences()
    private let d = UserDefaults.standard

    /// nil = all calendars. Otherwise the identifiers that are switched ON.
    @Published var enabledCalendarIDs: Set<String>? { didSet { d.set(enabledCalendarIDs.map { Array($0) }, forKey: "enabledCalendarIDs") } }
    @Published var showTitle: Bool { didSet { d.set(showTitle, forKey: "showTitle") } }
    @Published var maxTitleLength: Int { didSet { d.set(maxTitleLength, forKey: "maxTitleLength") } }
    @Published var showWithinMinutes: Int { didSet { d.set(showWithinMinutes, forKey: "showWithinMinutes") } }
    @Published var onlyMeetingsWithGuestsOrLink: Bool { didSet { d.set(onlyMeetingsWithGuestsOrLink, forKey: "onlyWithGuestsOrLink") } }
    @Published var includeDeclined: Bool { didSet { d.set(includeDeclined, forKey: "includeDeclined") } }
    @Published var remindOneMinuteBefore: Bool { didSet { d.set(remindOneMinuteBefore, forKey: "remind1m") } }

    private init() {
        d.register(defaults: ["showTitle": true, "maxTitleLength": 22, "showWithinMinutes": 120,
                              "onlyWithGuestsOrLink": false, "includeDeclined": false, "remind1m": false])
        enabledCalendarIDs = (d.array(forKey: "enabledCalendarIDs") as? [String]).map(Set.init)
        showTitle = d.bool(forKey: "showTitle")
        maxTitleLength = d.integer(forKey: "maxTitleLength")
        showWithinMinutes = d.integer(forKey: "showWithinMinutes")
        onlyMeetingsWithGuestsOrLink = d.bool(forKey: "onlyWithGuestsOrLink")
        includeDeclined = d.bool(forKey: "includeDeclined")
        remindOneMinuteBefore = d.bool(forKey: "remind1m")
    }

    var countdownOptions: Countdown.Options {
        Countdown.Options(showWithinMinutes: showWithinMinutes, switchToNextMinutes: 5,
                          maxTitleLength: maxTitleLength, showTitle: showTitle)
    }
}
