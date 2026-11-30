import Foundation

struct GitHub: Decodable {
    struct Commit: Decodable { var at: String; var msg: String; var repo: String }
    var weeks: [[Double]]; var today: Double; var week: Double; var streak: Double; var commits: [Commit]
}
