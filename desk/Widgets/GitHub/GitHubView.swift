import AppKit
import SwiftUI

struct Heatmap: View {
    var weeks: [[Double]]
    var body: some View {
        let wk = Array(weeks.suffix(23)), cell = inner / 23
        // Shade by quantiles of non-zero days so one huge day doesn't wash out the rest.
        let nz = wk.flatMap { $0 }.filter { $0 > 0 }.sorted()
        let q = { (f: Double) in nz.isEmpty ? 1 : nz[Int(f * Double(nz.count - 1))] }
        Canvas { ctx, _ in
            for (x, col) in wk.enumerated() {
                for (y, v) in col.enumerated() {
                    let op = v <= q(0.33) ? 0.3 : v <= q(0.66) ? 0.55 : v <= q(0.9) ? 0.8 : 1
                    let r = CGRect(x: CGFloat(x) * cell, y: CGFloat(y) * cell, width: cell - 2, height: cell - 2)
                    ctx.fill(Path(roundedRect: r, cornerRadius: 2), with: .color(v == 0 ? .white.opacity(0.1) : C.heat.opacity(op)))
                }
            }
        }
        .frame(width: inner, height: (cell * 7).rounded(.up))
    }
}

struct GitHubCard: View {
    var g: GitHub?
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Header(left: "GitHub", right: g.map { "\(int($0.week)) this week" } ?? "")
            Heatmap(weeks: g?.weeks ?? [])
            HStack(alignment: .firstTextBaseline) {
                Text(g.map { int($0.today) } ?? "…").font(.system(size: 18, weight: .light)) + Text(" today").foregroundColor(.white.opacity(0.6))
                Spacer()
                Text(g.map { $0.streak >= 150 ? "150+" : int($0.streak) } ?? "…").font(.system(size: 18, weight: .light)) + Text(" day streak").foregroundColor(.white.opacity(0.6))
            }
            .size(12)
            Rule()
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array((g?.commits ?? []).prefix(2).enumerated()), id: \.offset) { _, c in
                    VStack(alignment: .leading, spacing: 1) {
                        Text(c.msg).size(12).lineLimit(1)
                        Text("\(c.repo) · \(ago(c.at)) ago").size(10).dim(0.55)
                    }
                }
            }
        }
        .card()
    }
}
