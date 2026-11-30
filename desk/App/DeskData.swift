import Foundation

struct DeskData {
    var weather: Weather?; var agenda: Agenda?; var spradley: Spradley?; var github: GitHub?
    var ai: AIUsage?; var sys: Sys?; var spotify: String?; var focus: Focus?
    var painting: Painting?; var paintingEvery: Double = 600
    var errors: [String: String] = [:]

    init() {}
    init?(json: Data) {
        guard let obj = (try? JSONSerialization.jsonObject(with: json)) as? [String: Any] else { return nil }
        func part<T: Decodable>(_ key: String) -> T? {
            guard let v = obj[key], !(v is NSNull), JSONSerialization.isValidJSONObject(v),
                  let data = try? JSONSerialization.data(withJSONObject: v) else { return nil }
            return try? JSONDecoder().decode(T.self, from: data)
        }
        for (key, value) in obj {
            if let source = value as? [String: Any], let error = source["error"] as? String {
                errors[key] = error
            }
        }
        weather = part("weather"); agenda = part("agenda"); spradley = part("spradley"); github = part("github")
        ai = part("ai"); sys = part("sys"); focus = part("focus"); painting = part("painting")
        spotify = obj["spotify"] as? String
        paintingEvery = obj["paintingEvery"] as? Double ?? 600
    }
}
