import Foundation

struct DeskPaths {
    enum Command: String {
        case refresh = "desk-all"
        case focus = "desk-focus"
        case paintings = "desk-paintings"
    }

    private struct Configuration: Decodable {
        var paintingsDir: String?
        var weatherLatitude: Double?
        var weatherLongitude: Double?
        var spradleyEnvFile: String?
    }

    private let home = FileManager.default.homeDirectoryForCurrentUser
    private let bin = Bundle.main.bundleURL.appendingPathComponent("Contents/Resources/bin", isDirectory: true)
    var state: URL { home.appendingPathComponent(".local/state/desk-canvas", isDirectory: true) }
    private var config: URL { home.appendingPathComponent(".config/desk-canvas", isDirectory: true) }
    var dataFile: URL { state.appendingPathComponent("desk-app.json") }
    var paintingHold: URL { state.appendingPathComponent("painting-hold") }
    var paintingCurrent: URL { state.appendingPathComponent("painting-current") }

    func executable(_ command: Command) -> URL {
        bin.appendingPathComponent(command.rawValue)
    }

    var environment: [String: String] {
        let file = config.appendingPathComponent("config.json")
        let settings = (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(Configuration.self, from: $0) }
        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = ([bin.path, "/opt/homebrew/bin", "/usr/local/bin", home.appendingPathComponent(".local/bin").path]
            + [environment["PATH"] ?? "/usr/bin:/bin:/usr/sbin:/sbin"]).joined(separator: ":")
        environment["DESK_STATE_DIR"] = state.path
        environment["DESK_CONFIG_DIR"] = config.path
        if let path = settings?.paintingsDir {
            environment["DESK_PAINTINGS_DIR"] = (path as NSString).expandingTildeInPath
        }
        if let path = settings?.spradleyEnvFile {
            environment["DESK_SPRADLEY_ENV_FILE"] = (path as NSString).expandingTildeInPath
        }
        if let latitude = settings?.weatherLatitude { environment["DESK_WEATHER_LATITUDE"] = String(latitude) }
        if let longitude = settings?.weatherLongitude { environment["DESK_WEATHER_LONGITUDE"] = String(longitude) }
        return environment
    }
}
