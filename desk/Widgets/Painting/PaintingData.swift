import Foundation

struct Painting: Decodable {
    struct Term: Decodable { var word: String?; var meaning: String? }
    var file: String; var title: String; var artist: String?; var year: String?
    var `where`: String?; var movement: String?; var hook: String?; var story: String?
    var look: String?; var why: String?; var artist_note: String?; var term: Term?
    var link: String?; var paused: Bool?; var since: Double
}
