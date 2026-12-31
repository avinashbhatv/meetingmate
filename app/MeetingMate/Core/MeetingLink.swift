import Foundation

// MARK: - MeetingLink

/// A video-call link found in an event's URL, location or notes.
struct MeetingLink: Equatable {
    enum Service: String {
        case zoom = "Zoom", teams = "Teams", meet = "Google Meet", webex = "Webex"
        case goto = "GoTo", whereby = "Whereby", bluejeans = "BlueJeans", chime = "Chime", jitsi = "Jitsi"
    }
    let service: Service
    let url: URL

    private static let patterns: [(Service, String)] = [
        (.zoom,      #"https?://[\w.-]*zoom\.(?:us|com)/(?:j|my|wc/join|s)/[^\s"'<>)\]]+"#),
        (.teams,     #"https://teams\.(?:microsoft|live)\.com/(?:l/meetup-join|meet)/[^\s"'<>)\]]+"#),
        (.meet,      #"https://meet\.google\.com/[a-z0-9\-]+[^\s"'<>)\]]*"#),
        (.webex,     #"https://[\w.-]*\.webex\.com/[^\s"'<>)\]]*(?:meet|join|j\.php)[^\s"'<>)\]]*"#),
        (.goto,      #"https://(?:global\.gotomeeting\.com/join|meet\.goto\.com|gotomeet\.me)/[^\s"'<>)\]]+"#),
        (.whereby,   #"https://whereby\.com/[^\s"'<>)\]]+"#),
        (.bluejeans, #"https://(?:[\w.-]+\.)?bluejeans\.com/\d+[^\s"'<>)\]]*"#),
        (.chime,     #"https://chime\.aws/\d+"#),
        (.jitsi,     #"https://meet\.jit\.si/[^\s"'<>)\]]+"#),
    ]

    /// Find the first meeting link in any of the given texts (earlier texts win).
    static func find(in texts: [String?]) -> MeetingLink? {
        for raw in texts.compactMap({ $0 }) where !raw.isEmpty {
            let text = unwrapSafeLinks(raw).replacingOccurrences(of: "&amp;", with: "&")
            for (service, pattern) in patterns {
                guard let range = text.range(of: pattern, options: [.regularExpression, .caseInsensitive]) else { continue }
                let cleaned = String(text[range]).trimmingCharacters(in: CharacterSet(charactersIn: ".,;:!?>"))
                if let url = URL(string: cleaned) { return MeetingLink(service: service, url: url) }
            }
        }
        return nil
    }

    /// Outlook "SafeLinks" wrap real URLs: https://xx.safelinks.protection.outlook.com/?url=<encoded>&data=…
    static func unwrapSafeLinks(_ text: String) -> String {
        guard text.contains("safelinks.protection.outlook.com") else { return text }
        var result = text
        let pattern = #"https://[\w.-]*safelinks\.protection\.outlook\.com/\?[^\s"'<>]*"#
        while let range = result.range(of: pattern, options: .regularExpression) {
            let link = String(result[range])
            var replacement = ""
            if let comps = URLComponents(string: link.replacingOccurrences(of: "&amp;", with: "&")),
               let inner = comps.queryItems?.first(where: { $0.name == "url" })?.value {
                replacement = inner
            }
            result.replaceSubrange(range, with: replacement)
        }
        return result
    }
}
