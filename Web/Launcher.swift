import AppKit

// Finder opens this helper without a Terminal window. Chrome reuses its
// regular browser profile, so opening this HTML file in that profile shares data.
let file = Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("Jiminy.html")
let browsers = ["com.google.Chrome", "com.brave.Browser", "com.microsoft.edgemac"]
let installed = browsers.compactMap { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) }

func stop(_ message: String) -> Never {
    let alert = NSAlert()
    alert.messageText = "Jiminy Web"
    alert.informativeText = message
    NSApplication.shared.activate()
    alert.runModal()
    exit(1)
}

guard FileManager.default.isReadableFile(atPath: file.path) else {
    stop("Keep Jiminy.html beside Jiminy Web.app, then open the app again.")
}
guard let browser = installed.first else {
    stop("For an app window, install Chrome, Brave or Edge. You can also open Jiminy.html in your browser.")
}

let open = Process()
open.executableURL = URL(fileURLWithPath: "/usr/bin/open")
open.arguments = ["-na", browser.path, "--args", "--app=" + file.absoluteString]
do {
    try open.run()
    open.waitUntilExit()
    if open.terminationStatus != 0 { stop("Couldn’t open the app window. Open Jiminy.html in your browser.") }
} catch { stop(error.localizedDescription) }
