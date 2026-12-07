import SwiftUI

/// The four Feedom modes. Wording comes from Shuai's v0.2 extension (Role C's UI copy).
enum Mode: String, CaseIterable, Codable, Identifiable, Hashable {
    case relax, discover, accessibility, guest

    var id: String { rawValue }

    var label: String {
        switch self {
        case .relax: "Relax"
        case .discover: "Discover"
        case .accessibility: "Accessibility"
        case .guest: "Guest"
        }
    }

    var letter: String { String(label.prefix(1)) }

    var tagline: String {
        switch self {
        case .relax: "Wind down without the pull."
        case .discover: "Step outside your usual feed."
        case .accessibility: "Captions, always on."
        case .guest: "A clean slate for a friend."
        }
    }

    var changes: [String] {
        switch self {
        case .relax: ["Shorts hidden", "Comments hidden", "Autoplay off"]
        case .discover: ["Home feed replaced with topics you don't usually watch",
                         "Each topic opens search results"]
        case .accessibility: ["Captions on for every video", "Larger caption text"]
        case .guest: ["Opens a private YouTube window",
                      "Signed out, with no mode applied",
                      "Your history and recommendations stay unchanged"]
        }
    }

    var symbol: String {
        switch self {
        case .relax: "moon.stars.fill"
        case .discover: "safari.fill"
        case .accessibility: "captions.bubble.fill"
        case .guest: "person.badge.plus"
        }
    }

    var isTimed: Bool { self != .guest }

    /// Main accent (Role D palette, every pair passes WCAG AA with white text).
    var accent: Color {
        switch self {
        case .relax: Color(hex: 0x2F5FD0)
        case .discover: Color(hex: 0xA84B00)
        case .accessibility: Color(hex: 0x0B7560)
        case .guest: Color(hex: 0x6B46C1)
        }
    }

    /// Second gradient stop (Shuai's v0.2 glass style).
    var accent2: Color {
        switch self {
        case .relax: Color(hex: 0x5535A0)
        case .discover: Color(hex: 0xA8323A)
        case .accessibility: Color(hex: 0x1D5FA0)
        case .guest: Color(hex: 0xA0306E)
        }
    }

    /// Soft background mesh colors.
    var mesh: [Color] {
        switch self {
        case .relax: [Color(hex: 0xC7D7FF), Color(hex: 0xDDD2FF), Color(hex: 0xEEF3FF)]
        case .discover: [Color(hex: 0xFFD9B8), Color(hex: 0xFFD0D4), Color(hex: 0xFFF3E8)]
        case .accessibility: [Color(hex: 0xBFEEE0), Color(hex: 0xCFE3FF), Color(hex: 0xE8F6F2)]
        case .guest: [Color(hex: 0xE2D4FF), Color(hex: 0xFFD3E8), Color(hex: 0xF4EFFF)]
        }
    }

    var gradient: LinearGradient {
        LinearGradient(colors: [accent, accent2], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

/// Neutral colors for screens with no mode.
enum Neutral {
    static let ink = Color(hex: 0x0F1728)
    static let muted = Color(hex: 0x44506A)
    static let accent = Color(hex: 0x3B3F9E)
    static let accent2 = Color(hex: 0x6B46C1)
    static let mesh = [Color(hex: 0xC9D6FF), Color(hex: 0xF6D5F7), Color(hex: 0xD4F3EA)]
    static let end = Color(hex: 0xB42318)
    static let endDark = Color(hex: 0x8F1C13)
    static let base = Color(hex: 0xF3F5FC)
}

enum DurationChoice: String, CaseIterable, Codable, Identifiable, Hashable {
    case demo = "1", halfHour = "30", hour = "60", twoHours = "120", midnight

    var id: String { rawValue }

    var label: String {
        switch self {
        case .demo: "1 min (demo)"
        case .halfHour: "30 min"
        case .hour: "1 hour"
        case .twoHours: "2 hours"
        case .midnight: "Until midnight"
        }
    }

    /// "for 30 min" / "until midnight", used in titles.
    var phrase: String {
        switch self {
        case .demo: "for 1 min"
        case .halfHour: "for 30 min"
        case .hour: "for 1 hour"
        case .twoHours: "for 2 hours"
        case .midnight: "until midnight"
        }
    }

    func expiry(from start: Date = .now) -> Date {
        switch self {
        case .demo: start.addingTimeInterval(60)
        case .halfHour: start.addingTimeInterval(30 * 60)
        case .hour: start.addingTimeInterval(60 * 60)
        case .twoHours: start.addingTimeInterval(120 * 60)
        case .midnight:
            Calendar.current.nextDate(after: start, matching: DateComponents(hour: 0, minute: 0, second: 0),
                                      matchingPolicy: .nextTime) ?? start.addingTimeInterval(3600)
        }
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}
