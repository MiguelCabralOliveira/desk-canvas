import Foundation

struct Sys: Decodable {
    struct Mem: Decodable { var used: Double; var total: Double; var pressure: String }
    struct Disk: Decodable { var free: Double; var total: Double }
    struct Battery: Decodable { var pct: Double; var state: String }
    struct App: Decodable { var name: String; var cpu: Double; var mem: Double }
    var cpu: Double; var cores: Int; var load: Double
    var mem: Mem; var disk: Disk; var battery: Battery?; var apps: [App]
}
