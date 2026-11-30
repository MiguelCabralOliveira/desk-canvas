import AppKit
import SwiftUI

struct RoundButton: View {
    var icon: String; var help: String; var action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: icon).size(11, .semibold).frame(width: 26, height: 26)
                .background(Circle().fill(.white.opacity(0.1)))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(help)
    }
}

struct Note: View {
    var label: String; var text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label.uppercased()).size(10, .semibold).kerning(1.3).dim(0.5)
            Text(text).size(13).lineSpacing(3).dim(0.92).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct PaintingCard: View {
    var store: Store
    @State private var open = false

    var body: some View {
        if let p = store.d.painting {
            VStack(alignment: .leading, spacing: open ? 14 : 6) {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(p.title).font(.system(size: open ? 19 : 15, weight: .medium, design: .serif)).lineLimit(open ? 2 : 1)
                        Text([[p.artist, p.year].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", "),
                              open ? (p.where ?? "") : ""].filter { !$0.isEmpty }.joined(separator: " · "))
                            .size(12).dim(0.62).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    HStack(spacing: 6) {
                        RoundButton(icon: "chevron.left", help: "Previous painting") { paint("--prev") }
                        RoundButton(icon: p.paused == true ? "play.fill" : "pause.fill",
                                    help: p.paused == true ? "Resume rotation" : "Keep this painting") { paint("--pause") }
                        RoundButton(icon: "chevron.right", help: "Next painting") { paint("--next") }
                    }
                }
                if let hook = p.hook {
                    Text(hook).size(13).lineSpacing(2).dim(0.85).lineLimit(open ? nil : 2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if open, let story = p.story {
                    Rule()
                    Note(label: "The story", text: story)
                    HStack(alignment: .top, spacing: 20) {
                        if let look = p.look { Note(label: "Look for", text: look) }
                        if let why = p.why { Note(label: "Why it matters", text: why) }
                    }
                    if let word = p.term?.word, let meaning = p.term?.meaning {
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text(word).font(.system(size: 13, design: .serif).italic()).fixedSize()
                            Text(meaning).size(12).dim(0.75).fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.horizontal, 12).padding(.vertical, 9)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.07)))
                    }
                    if let note = p.artist_note {
                        Note(label: p.artist.map { "About \($0)" } ?? "The artist", text: note)
                    }
                    HStack {
                        Text(p.movement ?? "").dim(0.5)
                        Spacer()
                        if let link = p.link, let url = URL(string: link) {
                            Button { NSWorkspace.shared.open(url) } label: {
                                HStack(spacing: 5) { Text("Read more"); Image(systemName: "arrow.up.right") }.dim(0.75)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .size(11)
                }
            }
            .overlay(alignment: .bottom) {
                if p.paused != true && !open {
                    TimelineView(.periodic(from: .now, by: 5)) { ctx in
                        let left = max(0, 1 - (ctx.date.timeIntervalSince1970 - p.since) / store.d.paintingEvery)
                        GeometryReader { g in
                            Capsule().fill(.white.opacity(0.06))
                            Capsule().fill(.white.opacity(0.35)).frame(width: g.size.width * left)
                        }
                        .frame(height: 2)
                    }
                    .offset(y: 13)
                }
            }
            .padding(open ? EdgeInsets(top: 20, leading: 24, bottom: 18, trailing: 24)
                          : EdgeInsets(top: 14, leading: 20, bottom: 14, trailing: 18))
            .frame(width: open ? 660 : 560, alignment: .leading)
            .glassEffect(.regular.tint(.black.opacity(open ? 0.55 : 0.2)), in: .rect(cornerRadius: 26))
            .contentShape(RoundedRectangle(cornerRadius: 26))
            .onTapGesture { toggle() }
            .animation(.spring(duration: 0.35), value: open)
            .onChange(of: p.file) { if open { toggle() } }   // a new painting arrived (Next/Prev): start closed
        }
    }

    private func paint(_ args: String) { store.run(.paintings, arguments: [args]) }
    private func toggle() {
        store.setPaintingHold(!open)
        open.toggle()
    }
}
