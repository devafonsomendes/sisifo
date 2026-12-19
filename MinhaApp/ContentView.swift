import SwiftUI

/// Os separadores da app.
struct ContentView: View {
    var body: some View {
        TabView {
            TreinarView()
                .tabItem { Label("Treinar", systemImage: "dumbbell.fill") }
            RotinasView()
                .tabItem { Label("Rotinas", systemImage: "list.bullet.rectangle") }
            HistoricoView()
                .tabItem { Label("Histórico", systemImage: "clock.arrow.circlepath") }
        }
    }
}
