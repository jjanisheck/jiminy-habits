import SwiftUI
import AppKit

// Compile with the native MonthArt file so the browser edition uses the same scenes.
extension Color {
    init(hex: Int) {
        self.init(red: Double(hex >> 16) / 255, green: Double((hex >> 8) & 255) / 255,
                  blue: Double(hex & 255) / 255)
    }
}

@main
struct Export {
    @MainActor static func main() throws {
        let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        for month in 1...12 {
            for (size, width) in [("narrow", 1160), ("wide", 2800)] {
                let view = MonthArt(month: month, compact: size == "narrow")
                    .frame(width: CGFloat(width), height: 170)
                    .background(Color(hex: 0x070919))
                let renderer = ImageRenderer(content: view)
                renderer.scale = 1
                renderer.isOpaque = true
                guard let image = renderer.cgImage,
                    let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
                else { throw CocoaError(.fileWriteUnknown) }
                try png.write(to: folder.appendingPathComponent("\(month)-\(size).png"))
            }
        }
    }
}
