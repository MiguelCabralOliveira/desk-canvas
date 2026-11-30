import Foundation

struct AIUsage: Decodable {
    struct Limits: Decodable { var five: Double?; var week: Double?; var fiveReset: String?; var weekReset: String? }
    struct Agent: Decodable { var tool: String; var dir: String; var since: Double? }
    var claude: Limits?; var codex: Limits?; var agents: [Agent]?
}
