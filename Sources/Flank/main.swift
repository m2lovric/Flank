import AppKit
import Foundation

let args = CommandLine.arguments

if let flagIndex = args.firstIndex(of: "--render-app-icns"), args.indices.contains(flagIndex + 1) {
    let outPath = args[flagIndex + 1]
    MainActor.assumeIsolated {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)
        do {
            try PreviewRenderer.renderAppICNS(to: outPath)
            exit(0)
        } catch {
            fputs("error: \(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }
}

if let flagIndex = args.firstIndex(of: "--render-app-icon"), args.indices.contains(flagIndex + 1) {
    let outDir = args[flagIndex + 1]
    MainActor.assumeIsolated {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)
        do {
            try PreviewRenderer.renderAppIconSet(to: outDir)
            exit(0)
        } catch {
            fputs("error: \(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }
}

if let flagIndex = args.firstIndex(of: "--render-previews"), args.indices.contains(flagIndex + 1) {
    let outDir = args[flagIndex + 1]
    MainActor.assumeIsolated {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)
        do {
            try PreviewRenderer.renderDocumentationPreviews(to: outDir)
            exit(0)
        } catch {
            fputs("error: \(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }
}

let app = NSApplication.shared
let delegate = MainActor.assumeIsolated { AppDelegate() }
app.delegate = delegate
app.run()
