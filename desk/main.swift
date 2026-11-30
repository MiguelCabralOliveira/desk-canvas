// Desk Canvas: native desktop widgets. Three borderless, transparent
// panels sit just above the desktop icons on every Space; clicks on their empty areas fall
// through to the desktop. The store refreshes the widget data every five seconds.
import AppKit
import SwiftUI

let side: CGFloat = 52, top: CGFloat = 64, bottom: CGFloat = 72

enum Anchor { case left, right, bottom }

final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = Store()
    var panels: [(NSPanel, Anchor)] = []

    func applicationDidFinishLaunching(_ n: Notification) {
        add(LeftColumn(store: store), .left)
        add(RightColumn(store: store), .right)
        add(PaintingCard(store: store), .bottom)
        layout()
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                               object: nil, queue: .main) { [weak self] _ in self?.layout() }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.store.applyCurrentPainting() }
        store.start()
    }

    func add<V: View>(_ view: V, _ anchor: Anchor) {
        let align: Alignment = anchor == .bottom ? .bottom : anchor == .left ? .topLeading : .topTrailing
        let p = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.isMovable = false
        p.level = NSWindow.Level(Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        p.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        p.appearance = NSAppearance(named: .darkAqua)
        let host = NSHostingView(rootView: view
            .foregroundStyle(.white)
            .environment(\.colorScheme, .dark)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: align))
        host.sizingOptions = []   // the panel's frame is ours, not the content's
        p.contentView = host
        p.orderFrontRegardless()
        panels.append((p, anchor))
    }

    private func displayID(for screen: NSScreen) -> CGDirectDisplayID {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        return (screen.deviceDescription[key] as? NSNumber)?.uint32Value ?? 0
    }

    func layout() {
        let screens = NSScreen.screens
        let mainDisplay = CGMainDisplayID()
        let screen = screens.first(where: { CGDisplayIsBuiltin(displayID(for: $0)) != 0 })
            ?? screens.first(where: { displayID(for: $0) == mainDisplay })
            ?? screens.first
        guard let s = screen?.frame else { return }
        for (p, anchor) in panels {
            let f: NSRect
            switch anchor {   // AppKit frames start at the bottom-left of the screen
            case .left: f = NSRect(x: s.minX + side, y: s.minY + 8, width: cardWidth + 40, height: s.height - top - 8)
            case .right: f = NSRect(x: s.maxX - side - cardWidth - 40, y: s.minY + 8, width: cardWidth + 40, height: s.height - top - 8)
            case .bottom: f = NSRect(x: s.midX - 360, y: s.minY + bottom, width: 720, height: s.height * 0.7)
            }
            p.setFrame(f, display: true)
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
