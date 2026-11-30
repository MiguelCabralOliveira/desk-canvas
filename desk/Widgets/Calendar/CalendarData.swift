import Foundation

struct Agenda: Decodable {
    struct Event: Decodable { var start: Double; var end: Double; var account: String; var title: String; var join: String?; var color: String? }
    var todayLeft: Int; var events: [Event]
}
