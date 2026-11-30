import AppKit
import SwiftUI

struct DailyBars: View {
    var daily: [Spradley.Day]
    var body: some View {
        Canvas { ctx, size in
            guard !daily.isEmpty else { return }
            let mx = max(1, daily.map(\.started).max() ?? 1), bw = size.width / CGFloat(daily.count), h = size.height
            for (i, d) in daily.enumerated() {
                let x = CGFloat(i) * bw + 1
                ctx.fill(Path(CGRect(x: x, y: h - 1, width: bw - 2, height: 1)), with: .color(.white.opacity(0.2)))
                let sh = d.started / mx * (h - 2), ch = d.completed / mx * (h - 2)
                if d.started > 0 { ctx.fill(Path(roundedRect: CGRect(x: x, y: h - sh, width: bw - 2, height: sh), cornerRadius: 1.5), with: .color(.white.opacity(0.3))) }
                if d.completed > 0 { ctx.fill(Path(roundedRect: CGRect(x: x, y: h - ch, width: bw - 2, height: ch), cornerRadius: 1.5), with: .color(.white)) }
            }
        }
        .frame(width: inner, height: 64)
    }
}

struct Swatch: View {
    var color: Color; var label: String
    var body: some View {
        HStack(spacing: 4) { RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 7, height: 7); Text(label) }
    }
}

struct SpradleyCard: View {
    var s: Spradley?
    var error: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Header(left: "Spradley", right: "30 days")
            if let s {
                let total = s.daily.reduce(0) { $0 + $1.started }
                let substantiveColor: Color = if let score = s.substantive, let target = s.substantiveTarget {
                    score < target ? C.red : C.green
                } else {
                    .white
                }
                Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 10) {
                    GridRow {
                        Stat(label: "Completed") { Text("\(int(s.completed))") + Text(" / \(int(s.assigned))").font(.system(size: 13)).foregroundColor(.white.opacity(0.55)) }
                        Stat(label: "Participation") { Text(percent(s.participation)) }
                        Stat(label: "Substantive", color: substantiveColor,
                             sub: s.substantiveTarget.map { "target \(percent($0))" }) { Text(percent(s.substantive)) }
                    }
                    GridRow {
                        Stat(label: "Employees") { Text(int(s.employees)) }
                        Stat(label: "Companies") { Text("\(int(s.activeCompanies))") + Text(" / \(int(s.companies)) active").font(.system(size: 13)).foregroundColor(.white.opacity(0.55)) }
                        Stat(label: "Cost") { Text(s.costEur.map { "€\(int($0))" } ?? "—") }
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Interviews per day").dim(0.65)
                        Spacer()
                        Swatch(color: .white, label: "completed")
                        Swatch(color: .white.opacity(0.3), label: "\(int(total)) started")
                    }
                    .size(11)
                    DailyBars(daily: s.daily)
                    HStack {
                        Text(short(s.daily.first?.date)); Spacer()
                        Text(short(s.daily.dropFirst(s.daily.count / 2).first?.date)); Spacer()
                        Text("Today")
                    }
                    .size(10).dim(0.5)
                }
                Rule()
                HStack {
                    (Text("AI ").foregroundColor(.white.opacity(0.6))
                     + Text(percent(s.aiSuccess)).foregroundColor(s.aiSuccess.map { $0 >= 98 ? C.green : C.amber } ?? .white)
                     + Text(s.latency.map { " · \(String(format: "%.1f", $0)) s" } ?? "").foregroundColor(.white.opacity(0.6)))
                    Spacer()
                    Text("\(int(s.failedAi ?? 0)) failed").foregroundStyle((s.failedAi ?? 0) > 0 ? C.red : .white)
                    Spacer()
                    Text("\(int(s.stalled ?? 0)) stalled").foregroundStyle((s.stalled ?? 0) > 0 ? C.amber : .white)
                }
                .size(12)
            } else {
                Text(error.map(errorMessage) ?? "…").dim()
            }
        }
        .card()
    }
    private func percent(_ value: Double?) -> String {
        value.map { "\(int($0))%" } ?? "—"
    }

    private func errorMessage(_ error: String) -> String {
        switch error {
        case "no key": return "API key not configured"
        case "unauthorized": return "API key rejected"
        case "forbidden": return "API key lacks admin access"
        default: return "Unavailable"
        }
    }

    func short(_ s: String?) -> String {
        guard let s, let d = try? Date(s, strategy: .iso8601.year().month().day()) else { return "" }
        return d.formatted(.dateTime.day().month(.abbreviated).locale(Locale(identifier: "en_GB")))
    }
}
