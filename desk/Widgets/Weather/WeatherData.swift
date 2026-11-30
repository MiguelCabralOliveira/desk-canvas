import Foundation

struct Weather: Decodable {
    struct Hour: Decodable { var h: String; var kind: String; var temp: Double }
    struct Day: Decodable { var day: String; var kind: String; var max: Double; var min: Double; var rain: Double? }
    var temp: Double; var feels: Double; var now: String; var nowKind: String
    var wind: Double; var windDir: String; var hi: Double; var lo: Double
    var sunrise: String; var sunset: String; var outlook: String
    var hourly: [Hour]; var days: [Day]
}
