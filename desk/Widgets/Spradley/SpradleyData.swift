import Foundation

struct Spradley: Decodable {
    struct Day: Decodable { var date: String; var started: Double; var completed: Double }
    var assigned: Double; var completed: Double; var participation: Double?
    var substantive: Double?; var substantiveTarget: Double?
    var companies: Double; var activeCompanies: Double; var employees: Double
    var aiSuccess: Double?; var latency: Double?; var costEur: Double?
    var daily: [Day]; var stalled: Double?; var failedAi: Double?
}
