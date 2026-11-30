// Next timed events across all calendar accounts, as JSON for the desktop widget.
import EventKit
import Foundation

let store = EKEventStore()
let sem = DispatchSemaphore(value: 0)
store.requestFullAccessToEvents { _, _ in sem.signal() }
sem.wait()

let cals = store.calendars(for: .event)
let now = Date()
let pred = store.predicateForEvents(withStart: now, end: now.addingTimeInterval(4 * 86400), calendars: cals)
let events = store.events(matching: pred)
  .filter { !$0.isAllDay && $0.endDate > now }
  .sorted { $0.startDate < $1.startDate }
  .prefix(4)

func account(_ c: EKCalendar) -> String {
  return c.source.sourceType == .calDAV && c.source.title == "iCloud" ? "Personal" : c.source.title
}

func hex(_ c: CGColor?) -> String {
  guard let c = c?.converted(to: CGColorSpace(name: CGColorSpace.sRGB)!, intent: .defaultIntent, options: nil),
        let p = c.components, p.count >= 3 else { return "#ffffff" }
  return String(format: "#%02x%02x%02x", Int(p[0] * 255), Int(p[1] * 255), Int(p[2] * 255))
}

// Video-call link from the URL, location or notes, if any.
func joinURL(_ e: EKEvent) -> String? {
  let text = [e.url?.absoluteString, e.location, e.notes].compactMap { $0 }.joined(separator: " ")
  let re = try! NSRegularExpression(pattern: #"https://[^\s<>"]*(meet\.google\.com|zoom\.us|teams\.microsoft\.com|whereby\.com)[^\s<>"]*"#)
  guard let m = re.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
  return String(text[Range(m.range, in: text)!])
}

let endOfToday = Calendar.current.dateInterval(of: .day, for: now)?.end ?? now
let todayLeft = store.events(matching: store.predicateForEvents(withStart: now, end: endOfToday, calendars: cals))
  .filter { !$0.isAllDay }.count

let out = events.map { e -> [String: Any] in
  var o: [String: Any] = ["title": e.title ?? "", "start": e.startDate.timeIntervalSince1970,
    "end": e.endDate.timeIntervalSince1970, "account": account(e.calendar), "color": hex(e.calendar.cgColor)]
  if let u = joinURL(e) { o["join"] = u }
  return o
}
let data = try! JSONSerialization.data(withJSONObject: ["events": out, "todayLeft": todayLeft, "access": EKEventStore.authorizationStatus(for: .event) == .fullAccess])
print(String(data: data, encoding: .utf8)!)
