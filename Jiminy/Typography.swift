import CoreText
import SwiftUI

// Read the bundled fonts directly. This keeps them private to the
// app and uses the same weights as the browser, even if other fonts are installed.
struct JournalFont {
    static let fraunces = JournalFont("Fraunces")
    static let figtree = JournalFont("Figtree")
    static let bricolage = JournalFont("Bricolage Grotesque")
    static let geist = JournalFont("Geist")
    static let newsreader = JournalFont("Newsreader")
    static let instrument = JournalFont("Instrument Sans")
    static let caprasimo = JournalFont("Caprasimo", variableWeight: false)
    static let sometype = JournalFont("Sometype Mono")

    let name: String
    private let variableWeight: Bool
    private let descriptor: CTFontDescriptor?

    private init(_ name: String, variableWeight: Bool = true) {
        self.name = name
        self.variableWeight = variableWeight
        let resource = name.replacingOccurrences(of: " ", with: "")
        descriptor = Bundle.main.url(forResource: resource, withExtension: "ttf")
            .flatMap { CTFontManagerCreateFontDescriptorsFromURL($0 as CFURL) as? [CTFontDescriptor] }?.first
    }

    func ctFont(size: CGFloat, weight: CGFloat) -> CTFont? {
        guard let descriptor else { return nil }
        guard variableWeight else { return CTFontCreateWithFontDescriptor(descriptor, size, nil) }
        let weightAxis = 0x77676874 as CFNumber // OpenType “wght”
        let variant = CTFontDescriptorCreateCopyWithVariation(descriptor, weightAxis, weight)
        return CTFontCreateWithFontDescriptor(variant, size, nil)
    }

    func font(_ size: CGFloat, weight: CGFloat) -> Font {
        guard let face = ctFont(size: size, weight: weight) else {
            return .system(size: size, weight: weight >= 600 ? .semibold : .regular)
        }
        return Font(face)
    }
}

enum JournalTypeface: String, CaseIterable {
    case fraunces, bricolage, newsreader, caprasimo

    init?(rawValue: String) {
        // Keep the fourth option selected across the font change.
        let key = rawValue == "syne" ? "caprasimo" : rawValue
        guard let choice = Self.allCases.first(where: { $0.rawValue == key }) else { return nil }
        self = choice
    }

    var fonts: (display: JournalFont, body: JournalFont) {
        switch self {
        case .fraunces: (.fraunces, .figtree)
        case .bricolage: (.bricolage, .geist)
        case .newsreader: (.newsreader, .instrument)
        case .caprasimo: (.caprasimo, .sometype)
        }
    }

    var label: String { "\(fonts.display.name) + \(fonts.body.name)" }

    func text(_ size: CGFloat, weight: CGFloat = 450) -> Font {
        fonts.body.font(size, weight: weight)
    }

    func heading(_ size: CGFloat) -> Font {
        fonts.display.font(size, weight: 650)
    }
}

extension EnvironmentValues {
    @Entry var journalTypeface: JournalTypeface = .fraunces
}
