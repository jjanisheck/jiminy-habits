import SwiftUI

extension Color {
    init(hex: Int) {
        self.init(red: Double(hex >> 16) / 255, green: Double((hex >> 8) & 255) / 255,
                  blue: Double(hex & 255) / 255)
    }

    static let paper = Color(hex: 0xF5E4BF)
    static let panel = Color(hex: 0xFFF7E8).opacity(0.56)
    static let ink = Color(hex: 0x302921)
    static let sepia = Color(hex: 0x714224)
    static let muted = Color(hex: 0x554734)
    static let rule = Color(hex: 0x604932).opacity(0.42)
    static let wash = Color(hex: 0xAE651B).opacity(0.19)
}

extension Font {
    static func pencil(_ size: CGFloat) -> Font {
        .custom("BradleyHandITCTT-Bold", fixedSize: size)
    }

    static func script(_ size: CGFloat) -> Font {
        .custom("SnellRoundhand-Bold", fixedSize: size)
    }
}

struct Parchment: View {
    var body: some View {
        Color.paper
            .overlay { Image("Parchment").resizable().interpolation(.high).saturation(0.65).opacity(0.84) }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

extension Habit {
    // Colored pencil shades. Use deeper pigments for lettering on the page.
    static let palette: [(name: String, hue: Double, saturation: Double, brightness: Double)] = [
        ("Coral",      355, 0.74, 0.86),
        ("Tangerine",   25, 0.86, 0.92),
        ("Sunflower",   46, 0.92, 0.90),
        ("Leaf",        98, 0.72, 0.64),
        ("Mint",       166, 0.86, 0.62),
        ("Sky",        201, 0.82, 0.77),
        ("Indigo",     238, 0.57, 0.73),
        ("Orchid",     284, 0.63, 0.72)
    ]

    static func tint(for color: Int, lettering: Bool = false) -> Color {
        let index = max(0, color)
        let swatch = palette[index % palette.count]
        // Give subsequent groups of eight their own variations of the spectrum.
        let group = index / palette.count
        let shift = (Double(group) * 0.61803399).truncatingRemainder(dividingBy: 1) * 24
        let hue = (swatch.hue + shift).truncatingRemainder(dividingBy: 360)
        return Color(hue: hue / 360, saturation: swatch.saturation, brightness: lettering ? min(swatch.brightness, 0.45) : swatch.brightness)
    }

    static let symbols = ["leaf", "drop", "book", "figure.walk", "sun.max", "moon.stars", "pencil",
                          "heart", "dumbbell", "cup.and.saucer", "music.note", "fork.knife", "house",
                          "brain.head.profile", "dollarsign.circle", "star", "bicycle", "bed.double"]
    // Preserve names synced from older versions while keeping each heading compact.
    var columnName: String {
        switch name.lowercased() {
        case "drink water": return "Water"
        case "walk outside": return "Walk"
        default:
            let words = name.split(whereSeparator: \.isWhitespace)
            return String(words.first ?? "") + words.dropFirst().map { $0.capitalized }.joined()
        }
    }

    static var suggestions: [Habit] {
        [Habit(name: "Water", symbol: "drop", color: 0),
         Habit(name: "Read", symbol: "book", color: 1),
         Habit(name: "Exercise", symbol: "dumbbell", color: 2),
         Habit(name: "Meditate", symbol: "sun.max", color: 3),
         Habit(name: "Journal", symbol: "pencil", color: 4),
         Habit(name: "Walk", symbol: "figure.walk", color: 5)]
    }
    var tint: Color { Self.tint(for: color) }
    var lettering: Color { Self.tint(for: color, lettering: true) }
}

struct HabitIcon: View {
    let habit: Habit
    var size: CGFloat = 32
    var body: some View {
        Image(systemName: habit.symbol)
            .font(.system(size: size * 0.51, weight: .semibold))
            .foregroundStyle(habit.lettering)
            .frame(width: size, height: size)
            .background(habit.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: size * 0.32))
    }
}

struct Caption: View {
    var text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(.pencil(17))
            .foregroundStyle(Color.ink)
    }
}

struct ActionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.pencil(18))
            .padding(.horizontal, 17).frame(height: 42)
            .foregroundStyle(Color.paper)
            .background(Color.sepia, in: Capsule())
            .opacity(configuration.isPressed ? 0.75 : 1)
            .contentShape(Capsule())
    }
}
