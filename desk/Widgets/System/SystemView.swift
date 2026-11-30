import AppKit
import SwiftUI

struct Meter: View {
    var label: String; var value: String; var pct: Double; var color: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) { Text(label).dim().fixedSize(); Spacer(minLength: 0); Text(value).lineLimit(1).minimumScaleFactor(0.75) }.size(11)
            GeometryReader { g in
                Capsule().fill(C.line)
                Capsule().fill(color).frame(width: g.size.width * min(1, max(pct, 1) / 100))
            }
            .frame(height: 4)
        }
    }
}

struct SystemCard: View {
    var s: Sys?
    var body: some View {
        if let s {
            let memPct = s.mem.used / s.mem.total * 100
            let memColor = s.mem.pressure == "critical" ? C.red : s.mem.pressure == "warning" ? C.amber : C.green
            let diskPct = 100 - s.disk.free / s.disk.total * 100
            VStack(alignment: .leading, spacing: 14) {
                Header(left: "System", right: "load \(String(format: "%.1f", s.load)) · \(s.cores) cores")
                Grid(horizontalSpacing: 16, verticalSpacing: 10) {
                    GridRow {
                        Meter(label: "CPU", value: "\(int(s.cpu))%", pct: s.cpu, color: level(s.cpu))
                        Meter(label: "Memory", value: "\(int(s.mem.used)) / \(int(s.mem.total)) GB", pct: memPct, color: memColor)
                    }
                    GridRow {
                        Meter(label: "Disk", value: "\(int(s.disk.free)) GB free", pct: diskPct, color: level(diskPct))
                        if let b = s.battery {
                            let charging = b.state == "charging" || b.state == "charged"
                            Meter(label: "Battery", value: "\(int(b.pct))% · \(b.state)", pct: b.pct,
                                  color: charging ? C.green : b.pct <= 20 ? C.red : .white)
                        } else { Color.clear }
                    }
                }
                Rule()
                Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 6) {
                    GridRow {
                        Text("Top programs")
                        Text("CPU").gridColumnAlignment(.trailing)
                        Text("Memory").gridColumnAlignment(.trailing)
                    }
                    .size(10).dim(0.5)
                    ForEach(s.apps.prefix(3), id: \.name) { a in
                        GridRow {
                            Text(a.name).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                            Text("\(int(a.cpu))%").foregroundStyle(a.cpu >= 80 ? C.amber : .white).frame(width: 44, alignment: .trailing)
                            Text(a.mem >= 1024 ? String(format: "%.1f GB", a.mem / 1024) : "\(int(a.mem)) MB").dim(0.7).frame(width: 56, alignment: .trailing)
                        }
                        .size(12)
                    }
                }
            }
            .card()
        }
    }
}
