import AppKit
import Foundation
import Observation

@Observable final class Store {
    var d = DeskData()
    var fetched = Date()
    @ObservationIgnored private var busy = false
    @ObservationIgnored private let paths = DeskPaths()
    @ObservationIgnored private var paintingFile: String?

    func start() {
        refresh()
        Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in self?.refresh() }
    }

    func refresh() {
        guard !busy else { return }
        busy = true
        DispatchQueue.global(qos: .utility).async { [paths] in
            let result = Self.readData(paths)
            DispatchQueue.main.async {
                if let result {
                    self.d = result
                    self.fetched = Date()
                    if result.painting?.file != self.paintingFile {
                        self.paintingFile = result.painting?.file
                        self.applyCurrentPainting()
                    }
                }
                self.busy = false
            }
        }
    }

    private static func readData(_ paths: DeskPaths) -> DeskData? {
        do {
            // Background collectors inherit stdout. Writing to a file avoids waiting for their pipes.
            let files = FileManager.default
            try files.createDirectory(at: paths.state, withIntermediateDirectories: true)
            guard files.createFile(atPath: paths.dataFile.path, contents: nil) else { return nil }
            let output = try FileHandle(forWritingTo: paths.dataFile)
            defer { try? output.close() }
            let process = Process()
            process.executableURL = paths.executable(.refresh)
            process.environment = paths.environment
            process.standardOutput = output
            process.standardError = FileHandle.nullDevice
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { return nil }
            return DeskData(json: try Data(contentsOf: paths.dataFile))
        } catch {
            return nil
        }
    }

    func run(_ command: DeskPaths.Command, arguments: [String]) {
        let process = Process()
        process.executableURL = paths.executable(command)
        process.arguments = arguments
        process.environment = paths.environment
        process.terminationHandler = { [weak self] _ in
            DispatchQueue.main.async { self?.refresh() }
        }
        try? process.run()
    }

    func applyCurrentPainting() {
        guard let pointer = try? String(contentsOf: paths.paintingCurrent, encoding: .utf8) else { return }
        let path = pointer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !path.isEmpty, FileManager.default.fileExists(atPath: path) else { return }
        let image = URL(fileURLWithPath: path)
        let workspace = NSWorkspace.shared
        for screen in NSScreen.screens where workspace.desktopImageURL(for: screen) != image {
            try? workspace.setDesktopImageURL(image, for: screen, options: [
                .imageScaling: NSImageScaling.scaleProportionallyUpOrDown.rawValue,
                .allowClipping: true,
            ])
        }
    }

    func setPaintingHold(_ enabled: Bool) {
        if enabled {
            try? Data().write(to: paths.paintingHold, options: .atomic)
        } else {
            try? FileManager.default.removeItem(at: paths.paintingHold)
        }
    }
}
