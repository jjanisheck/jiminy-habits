import CoreText
import SwiftUI

// Read the bundled variable fonts directly. This keeps them private to the
// app and uses the same weights as the browser, even if other fonts are installed.
struct JournalFont {
    static let atkinson = JournalFont("AtkinsonHyperlegibleNext")
    static let lora = JournalFont("Lora")

    private let descriptor: CTFontDescriptor?

    private init(_ resource: String) {
        descriptor = Bundle.main.url(forResource: resource, withExtension: "ttf")
            .flatMap { CTFontManagerCreateFontDescriptorsFromURL($0 as CFURL) as? [CTFontDescriptor] }?.first
    }

    func ctFont(size: CGFloat, weight: CGFloat) -> CTFont? {
        guard let descriptor else { return nil }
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

extension Font {
    static func reader(_ size: CGFloat, weight: CGFloat = 450) -> Font {
        .system(size: size, weight: weight >= 700 ? .bold : weight >= 600 ? .semibold : weight >= 500 ? .medium : .regular)
    }

    static func journalHeading(_ size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }
}

enum JournalTypeface: String, CaseIterable {
    case system = "System"
    case atkinson = "Atkinson"
    case lora = "Lora"
    case handwriting = "Handwriting"

    func text(_ size: CGFloat, weight: CGFloat = 450) -> Font {
        switch self {
        case .system: .reader(size, weight: weight)
        case .atkinson: JournalFont.atkinson.font(size, weight: weight)
        case .lora: JournalFont.lora.font(size, weight: weight)
        case .handwriting: .custom("BradleyHandITCTT-Bold", fixedSize: size)
        }
    }

    func month(_ size: CGFloat) -> Font {
        switch self {
        case .system: .journalHeading(size)
        case .atkinson, .lora: JournalTypeface.lora.text(size, weight: 600)
        case .handwriting: .custom("SnellRoundhand-Bold", fixedSize: size)
        }
    }
}

extension EnvironmentValues {
    @Entry var journalTypeface: JournalTypeface = .system
}
