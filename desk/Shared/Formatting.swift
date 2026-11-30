import AppKit
import SwiftUI

func pad(_ n: Int) -> String { String(format: "%02d", n) }
func hm(_ d: Date) -> String { let c = Calendar.current.dateComponents([.hour, .minute], from: d); return "\(pad(c.hour!)):\(pad(c.minute!))" }
func span(_ s: Double) -> String {
    let m = Int((s / 60).rounded())
    if m < 60 { return "\(max(m, 0))m" }
    if m < 48 * 60 { return "\(m / 60)h \(pad(m % 60))m" }
    return "\(Int((Double(m) / 1440).rounded()))d"
}
func until(_ t: Double) -> String { t <= Date().timeIntervalSince1970 ? "now" : "in \(span(t - Date().timeIntervalSince1970))" }
func dayTime(_ t: Double) -> String {
    let d = Date(timeIntervalSince1970: t), cal = Calendar.current
    if cal.isDateInToday(d) { return hm(d) }
    if cal.isDateInTomorrow(d) { return "Tomorrow \(hm(d))" }
    return "\(d.formatted(.dateTime.weekday(.abbreviated).locale(Locale(identifier: "en_GB")))) \(hm(d))"
}
func iso(_ s: String?) -> Date? { s.flatMap { try? Date($0, strategy: .iso8601) } }
func ago(_ s: String) -> String {
    guard let d = iso(s) else { return "" }
    let x = Date().timeIntervalSince(d)
    return x < 3600 ? "\(Int(x / 60))m" : x < 86400 ? "\(Int((x / 3600).rounded()))h" : "\(Int((x / 86400).rounded()))d"
}
func resetIn(_ s: String?) -> String {
    guard let d = iso(s) else { return "" }
    let h = d.timeIntervalSinceNow / 3600
    return h < 1 ? "\(max(0, Int((h * 60).rounded())))m" : h < 24 ? "\(Int(h.rounded()))h" : "\(Int((h / 24).rounded()))d"
}
func level(_ p: Double) -> Color { p >= 85 ? C.red : p >= 60 ? C.amber : C.green }
func int(_ v: Double) -> String { String(Int(v.rounded())) }
