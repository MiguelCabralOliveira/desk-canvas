import AppKit
import SwiftUI

extension Color {
    init(hex: UInt32, _ a: Double = 1) {
        self.init(.sRGB, red: Double(hex >> 16 & 0xff) / 255, green: Double(hex >> 8 & 0xff) / 255,
                  blue: Double(hex & 0xff) / 255, opacity: a)
    }
}

enum C {
    static let sun = Color(hex: 0xffd36b), rain = Color(hex: 0x7cc4ff), snow = Color(hex: 0xe6f2ff)
    static let green = Color(hex: 0x5fd38d), amber = Color(hex: 0xffc04d), red = Color(hex: 0xff7b72)
    static let heat = Color(hex: 0x58d68d)
    static let line = Color.white.opacity(0.14)
}

let cardWidth: CGFloat = 300
let inner: CGFloat = cardWidth - 40

struct CardStyle: ViewModifier {
    var width: CGFloat = cardWidth
    var tint: Color? = nil
    var padding = EdgeInsets(top: 18, leading: 20, bottom: 18, trailing: 20)
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(width: width, alignment: .leading)
            .glassEffect(tint.map { Glass.regular.tint($0) } ?? .regular, in: .rect(cornerRadius: 26))
    }
}

extension View {
    func card(width: CGFloat = cardWidth, tint: Color? = nil) -> some View { modifier(CardStyle(width: width, tint: tint)) }
    func dim(_ o: Double = 0.6) -> some View { opacity(o) }
    func size(_ s: CGFloat, _ w: Font.Weight = .regular) -> some View { font(.system(size: s, weight: w)) }
}

struct Rule: View { var body: some View { Rectangle().fill(C.line).frame(height: 1) } }

struct Header: View {
    var left: String; var right: String = ""
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(left.uppercased()).size(11, .semibold).kerning(1.4).dim(0.65)
            Spacer()
            Text(right).size(12).dim(0.6)
        }
    }
}

struct Stat<V: View>: View {
    var label: String; var color: Color = .white; var sub: String? = nil
    @ViewBuilder var value: V
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label).size(11).dim(0.6)
            value.size(20, .light).foregroundStyle(color)
            if let sub { Text(sub).size(10).dim(0.5) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
