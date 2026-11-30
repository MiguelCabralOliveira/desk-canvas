import AppKit
import SwiftUI

struct CalendarCard: View {
    var a: Agenda?
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Header(left: "Calendar", right: a.map { "\($0.todayLeft) left today" } ?? "")
            let events = Array((a?.events ?? []).prefix(3))
            if events.isEmpty { Text("Nothing scheduled").size(13).dim(0.8) }
            ForEach(Array(events.enumerated()), id: \.offset) { i, e in
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 2).fill(e.color.flatMap { UInt32($0.dropFirst(), radix: 16) }.map { Color(hex: $0) } ?? .white).frame(width: 3)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(e.title.trimmingCharacters(in: .whitespaces)).size(i == 0 ? 15 : 13, i == 0 ? .medium : .regular).lineLimit(1)
                        Text("\(dayTime(e.start))–\(hm(Date(timeIntervalSince1970: e.end))) · \(e.account)\(i == 0 ? " · \(until(e.start))" : "")")
                            .size(11).dim().lineLimit(1).minimumScaleFactor(0.85)
                    }
                    Spacer(minLength: 0)
                    if let join = e.join, let url = URL(string: join) {
                        Button { NSWorkspace.shared.open(url) } label: {
                            Text("Join").size(11, .medium).padding(.horizontal, 10).padding(.vertical, 4)
                                .background(Capsule().fill(i == 0 ? C.green : .white.opacity(0.14)))
                                .foregroundStyle(i == 0 ? Color(hex: 0x0b2414) : .white)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .card()
    }
}
