import AppKit
import SwiftUI

struct LeftColumn: View {
    var store: Store
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Clock(store: store)
            WeatherCard(w: store.d.weather)
            CalendarCard(a: store.d.agenda)
            SystemCard(s: store.d.sys)
        }
    }
}

struct RightColumn: View {
    var store: Store
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SpradleyCard(s: store.d.spradley, error: store.d.errors["spradley"])
            GitHubCard(g: store.d.github)
            AICard(a: store.d.ai)
        }
    }
}
