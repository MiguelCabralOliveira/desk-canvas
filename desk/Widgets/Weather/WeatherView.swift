import AppKit
import SwiftUI

struct WeatherIcon: View {
    var kind: String; var size: CGFloat = 16
    static let symbols = ["clear": "sun.max", "partly": "cloud.sun", "cloudy": "cloud", "rain": "cloud.rain",
                          "storm": "cloud.bolt.rain", "snow": "cloud.snow"]
    static let colors: [String: Color] = ["clear": C.sun, "partly": C.sun, "rain": C.rain, "storm": C.rain, "snow": C.snow]
    var body: some View {
        Image(systemName: Self.symbols[kind] ?? "cloud")
            .font(.system(size: size, weight: .light))
            .foregroundStyle(Self.colors[kind] ?? .white)
            .frame(width: size * 1.25, height: size * 1.1)
    }
}

struct WeatherCard: View {
    var w: Weather?
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Header(left: "Weather", right: "Lyngby")
            if let w {
                let lo = w.days.map(\.min).min() ?? 0, hi = w.days.map(\.max).max() ?? 1
                HStack(spacing: 12) {
                    WeatherIcon(kind: w.nowKind, size: 30)
                    Text("\(int(w.temp))°").font(.system(size: 40, weight: .ultraLight))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(w.now.capitalized)
                        Text("Feels \(int(w.feels))° · H \(int(w.hi))° L \(int(w.lo))°").dim()
                    }
                    .size(12)
                }
                Text(w.outlook).size(13).lineSpacing(2)
                HStack {
                    ForEach(Array(w.hourly.enumerated()), id: \.offset) { i, h in
                        if i > 0 { Spacer(minLength: 0) }
                        VStack(spacing: 4) {
                            Text(h.h).dim()
                            WeatherIcon(kind: h.kind, size: 14)
                            Text("\(int(h.temp))°")
                        }
                        .size(11)
                    }
                }
                Rule()
                VStack(spacing: 7) {
                    ForEach(w.days, id: \.day) { d in
                        HStack(spacing: 8) {
                            Text(d.day).frame(width: 34, alignment: .leading)
                            WeatherIcon(kind: d.kind, size: 14).frame(width: 18)
                            Text((d.rain ?? 0) >= 30 ? "\(int(d.rain!))%" : "").size(10).foregroundStyle(C.rain).frame(width: 30, alignment: .leading)
                            Text("\(int(d.min))°").dim().frame(width: 24, alignment: .trailing)
                            GeometryReader { g in
                                let span = max(1, hi - lo)
                                Capsule().fill(C.line)
                                Capsule().fill(.white.opacity(0.75))
                                    .frame(width: g.size.width * (d.max - d.min) / span)
                                    .offset(x: g.size.width * (d.min - lo) / span)
                            }
                            .frame(height: 4)
                            Text("\(int(d.max))°").frame(width: 24, alignment: .trailing)
                        }
                        .size(12)
                    }
                }
                HStack {
                    HStack(spacing: 5) { Image(systemName: "sunrise").foregroundStyle(C.sun); Text(w.sunrise) }
                    Spacer()
                    HStack(spacing: 5) { Image(systemName: "sunset").foregroundStyle(C.sun); Text(w.sunset) }
                    Spacer()
                    HStack(spacing: 5) { Image(systemName: "wind"); Text("\(int(w.wind)) m/s \(w.windDir)") }
                }
                .size(12)
            } else {
                Text("…").dim()
            }
        }
        .card()
    }
}
