import AppKit
import SwiftUI

struct Clock: View {
    var store: Store
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let d = ctx.date
            let focus = store.d.focus
            let left = focus.map { $0.left - Int(d.timeIntervalSince(store.fetched)) } ?? -1
            let running = (focus?.left ?? -1) >= 0
            VStack(alignment: .leading, spacing: 4) {
                Text(hm(d)).font(.system(size: 64, weight: .ultraLight)).kerning(-2.5)
                Text("\(d.formatted(.dateTime.weekday(.wide).locale(Locale(identifier: "en_GB")))), \(d.formatted(.dateTime.day().month(.wide).locale(Locale(identifier: "en_GB"))))")
                    .size(15).dim(0.8)
                HStack(spacing: 14) {
                    Button { store.run(.focus, arguments: ["toggle"]) } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "timer").size(12)
                            Text(running ? "\(pad(max(left, 0) / 60)):\(pad(max(left, 0) % 60))" : "Focus 25:00")
                            if let n = focus?.done, n > 0 { Text("· \(n) today").dim(0.55) }
                        }
                        .foregroundStyle(running ? C.red : .white)
                    }
                    .buttonStyle(.plain)
                    if let song = store.d.spotify, !song.isEmpty {
                        HStack(spacing: 6) {
                            Image(systemName: "music.note").size(12).foregroundStyle(C.green)
                            Text(song).lineLimit(1)
                        }
                        .frame(maxWidth: 200, alignment: .leading).dim(0.8)
                    }
                }
                .size(12).padding(.top, 4)
            }
            .shadow(color: .black.opacity(0.3), radius: 12, y: 1)
            .padding(.bottom, 8)
        }
    }
}
