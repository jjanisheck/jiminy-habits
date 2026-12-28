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
            for (size, width) in [("narrow", 740), ("wide", 1960)] {
                let view = MonthArt(month: month)
                    .frame(width: CGFloat(width), height: 170)
                    .grayscale(1).colorInvert().contrast(1.08).opacity(0.82)
                    .background(Color.white)
                let renderer = ImageRenderer(content: view)
                renderer.scale = size == "narrow" ? 1.5 : 1
                renderer.isOpaque = true
                guard let image = renderer.cgImage,
                    let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
                else { throw CocoaError(.fileWriteUnknown) }
                try png.write(to: folder.appendingPathComponent("\(month)-\(size).png"))
            }
        }
    }
}
