import AppKit
import SwiftUI

struct UsageBar: View {
    var v: Double?; var reset: String?
    var body: some View {
        let v = v ?? 0
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text("\(int(v))%").size(12).fixedSize()
                Spacer(minLength: 4)
                if reset != nil { Text("resets in \(resetIn(reset))").size(10).dim(0.5).lineLimit(1).minimumScaleFactor(0.7) }
            }
            GeometryReader { g in
                Capsule().fill(C.line)
                Capsule().fill(level(v)).frame(width: g.size.width * max(v, 1) / 100)
            }
            .frame(height: 5)
        }
    }
}

struct AICard: View {
    var a: AIUsage?
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Header(left: "AI usage", right: "5 hours · week")
            ForEach([("Claude", a?.claude), ("Codex", a?.codex)], id: \.0) { name, u in
                HStack(alignment: .bottom, spacing: 12) {
                    Text(name).size(13, .medium).frame(width: 56, alignment: .leading)
                    UsageBar(v: u?.five, reset: u?.fiveReset)
                    UsageBar(v: u?.week, reset: u?.weekReset)
                }
            }
            Rule()
            VStack(alignment: .leading, spacing: 6) {
                let agents = a?.agents ?? []
                if agents.isEmpty { Text("No agents running").dim() }
                ForEach(Array(agents.enumerated()), id: \.offset) { _, g in
                    HStack(spacing: 8) {
                        Circle().fill(C.green).frame(width: 7, height: 7)
                        Text("\(g.tool == "claude" ? "Claude Code" : "Codex") · \(g.dir)").lineLimit(1)
                        Spacer()
                        Text(g.since.map { span(Date().timeIntervalSince1970 - $0) } ?? "").dim(0.55)
                    }
                }
            }
            .size(12)
        }
        .card()
    }
}
