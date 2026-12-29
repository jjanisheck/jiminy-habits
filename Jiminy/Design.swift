import SwiftUI

extension Color {
    init(hex: Int) {
        self.init(red: Double(hex >> 16) / 255, green: Double((hex >> 8) & 255) / 255,
                  blue: Double(hex & 255) / 255)
    }

    static let midnight = Color(hex: 0x070919)
    static let panel = Color(hex: 0x22243E)
    static let ink = Color(hex: 0xF9F8FF)
    static let accent = Color(hex: 0xB388FF)
    static let muted = Color(hex: 0xC5C6DD)
    static let columnLabel = Color(hex: 0x9295A7)
    static let rule = Color(hex: 0x353855)
    static let warning = Color(hex: 0xFF919A)
    static let action = LinearGradient(colors: [Color(hex: 0xA564FF), Color(hex: 0x7842E7)],
                                       startPoint: .top, endPoint: .bottom)
    static let selection = LinearGradient(colors: [Color(hex: 0x7133D3).opacity(0.52),
                                                  Color(hex: 0x9758FF).opacity(0.48)],
                                          startPoint: .leading, endPoint: .trailing)
}

extension EnvironmentValues {
    @Entry var columnTitleHeight: CGFloat = 14
}

struct ColumnHeading: View {
    @Environment(\.columnTitleHeight) private var titleHeight
    @Environment(\.journalTypeface) private var typeface
    let title: String
    var weight: CGFloat = 600
    var availableWidth: CGFloat = .infinity

    var body: some View {
        let size = titleHeight * 2 / 3
        // Keep RATING on one line by tightening the spacing on narrow plots.
        let spacing = min(size * 0.2, max(0, (availableWidth - 4 * size) / 7))
        Text(verbatim: title)
            .font(typeface.text(size, weight: weight))
            .tracking(spacing)
            .foregroundStyle(Color.columnLabel)
            .lineLimit(1)
    }
}

struct PanelBackground: View {
    var body: some View {
        LinearGradient(colors: [Color(hex: 0x191B35), .midnight], startPoint: .topLeading, endPoint: .bottom)
            .ignoresSafeArea()
    }
}

// A transparent mark keeps the sky visible through the logo.
struct JiminyMark: View {
    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 52, y: size.height / 52)
            let frame = Path(roundedRect: CGRect(x: 3.5, y: 3.5, width: 45, height: 45), cornerRadius: 11)
            let colors = [0xFFAD17, 0xFE4567, 0xCE53F4, 0x735CFA, 0x00B8FF, 0x00ECD4, 0xFFE728, 0xFFAC15, 0xFFAD17]
            context.stroke(frame, with: .conicGradient(Gradient(colors: colors.map(Color.init(hex:))),
                                                       center: CGPoint(x: 26, y: 26), angle: .degrees(-45)), lineWidth: 6.5)
            let tick = Path { $0.addLines([.init(x: 14, y: 26), .init(x: 23, y: 35), .init(x: 40, y: 18)]) }
            context.stroke(tick, with: .color(.white), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
        }
        .accessibilityElement().accessibilityLabel("Jiminy").accessibilityAddTraits(.isImage)
    }
}

extension Habit {
    static let palette: [(name: String, hue: Double, saturation: Double, brightness: Double)] = [
        ("Aqua",   187, 1.00, 0.92),
        ("Coral",    9, 0.65, 1.00),
        ("Lime",    99, 0.70, 0.88),
        ("Gold",    47, 1.00, 1.00),
        ("Blue",   214, 0.80, 1.00),
        ("Violet", 267, 0.60, 1.00),
        ("Pink",   326, 0.62, 1.00),
        ("Mint",   159, 0.76, 0.91)
    ]

    static func tint(for color: Int) -> Color {
        let index = max(0, color)
        let swatch = palette[index % palette.count]
        let shift = (Double(index / palette.count) * 0.61803399).truncatingRemainder(dividingBy: 1) * 24
        return Color(hue: (swatch.hue + shift) / 360, saturation: swatch.saturation, brightness: swatch.brightness)
    }

    static let symbols = ["leaf", "drop", "book", "figure.walk", "sun.max", "moon.stars", "pencil",
                          "heart", "dumbbell", "cup.and.saucer", "music.note", "fork.knife", "house",
                          "brain.head.profile", "dollarsign.circle", "star", "bicycle", "bed.double",
                          "apple", "lotus", "figure.run", "paintbrush", "lungs", "pills"]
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
         Habit(name: "Cycle", symbol: "bicycle", color: 1),
         Habit(name: "Lift", symbol: "dumbbell", color: 2),
         Habit(name: "Fruit", symbol: "apple", color: 3),
         Habit(name: "Read", symbol: "book", color: 4),
         Habit(name: "Meditate", symbol: "lotus", color: 5)]
    }

    var tint: Color { Self.tint(for: color) }
}

struct HabitSymbol: View {
    let name: String
    let size: CGFloat

    var body: some View {
        if name == "apple" || name == "lotus" {
            Canvas { context, _ in
                context.scaleBy(x: size / 24, y: size / 24)
                var p = Path()
                if name == "apple" {
                    p.move(to: .init(x: 12, y: 7))
                    p.addCurve(to: .init(x: 5, y: 19), control1: .init(x: 4, y: 2), control2: .init(x: 0, y: 11))
                    p.addCurve(to: .init(x: 12, y: 21), control1: .init(x: 8, y: 24), control2: .init(x: 9, y: 21))
                    p.addCurve(to: .init(x: 19, y: 19), control1: .init(x: 15, y: 21), control2: .init(x: 16, y: 24))
                    p.addCurve(to: .init(x: 12, y: 7), control1: .init(x: 24, y: 11), control2: .init(x: 20, y: 2))
                    p.addLines([.init(x: 12, y: 4), .init(x: 10, y: 2)])
                    p.move(to: .init(x: 12, y: 5))
                    p.addQuadCurve(to: .init(x: 16, y: 2), control: .init(x: 13, y: 2))
                } else {
                    for side in [CGFloat(1), -1] {
                        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { .init(x: 12 + x * side, y: y) }
                        p.move(to: pt(0, 2))
                        p.addCurve(to: pt(0, 21), control1: pt(5.5, 8), control2: pt(5.5, 14))
                        p.move(to: pt(3.6, 10))
                        p.addQuadCurve(to: pt(10, 7), control: pt(7, 7))
                        p.addQuadCurve(to: pt(0, 21), control: pt(10, 17))
                        p.move(to: pt(0, 21))
                        p.addQuadCurve(to: pt(10, 18), control: pt(7, 22))
                    }
                }
                context.stroke(p, with: .foreground, style: StrokeStyle(lineWidth: 1.9, lineCap: .round, lineJoin: .round))
            }.frame(width: size, height: size)
        } else {
            Image(systemName: name)
                .resizable().scaledToFit()
                .fontWeight(.semibold)
                .frame(width: size, height: size)
        }
    }
}

struct HabitIcon: View {
    let habit: Habit
    var size: CGFloat = 32
    var width: CGFloat?

    var body: some View {
        let tile = RoundedRectangle(cornerRadius: min(size, width ?? size) * 0.26, style: .continuous)
        HabitSymbol(name: habit.symbol, size: min(size * 0.59, (width ?? size) * 0.75))
            .foregroundStyle(habit.color % 8 == 0 ? Color.cyan : Color.white)
            .frame(width: width ?? size, height: size)
            .background(tile.fill(LinearGradient(colors: [habit.tint.opacity(0.38), habit.tint.opacity(0.72)],
                                                   startPoint: .top, endPoint: .bottom)))
            .overlay { tile.strokeBorder(habit.tint.opacity(0.7), lineWidth: 0.9) }
    }
}

struct Caption: View {
    @Environment(\.journalTypeface) private var typeface
    var text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(typeface.text(17, weight: 600)).foregroundStyle(Color.ink)
    }
}

struct ActionStyle: ButtonStyle {
    @Environment(\.journalTypeface) private var typeface
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(typeface.text(18, weight: 600))
            .padding(.horizontal, 17).frame(height: 42)
            .foregroundStyle(Color.white)
            .background(Color.action, in: Capsule())
            .opacity(configuration.isPressed ? 0.75 : 1)
            .contentShape(Capsule())
    }
}
