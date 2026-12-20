import SwiftUI

/// Os separadores da app, e por cima deles, no arranque, o ecrã de abertura.
struct ContentView: View {
    enum Separador: Hashable { case treinar, rotinas, historico }

    @State private var separador = Separador.treinar
    @AppStorage(Preferencias.abertura) private var mostrarAbertura = true
    @AppStorage(Preferencias.aparencia) private var aparencia = Aparencia.sistema
    /// Lido só uma vez: mudar a definição não faz a abertura aparecer a meio.
    @State private var aAbrir: Bool?

    var body: some View {
        ZStack {
            TabView(selection: $separador) {
                TreinarView(verHistorico: { separador = .historico })
                    .tabItem { Label("Treinar", systemImage: "dumbbell.fill") }
                    .tag(Separador.treinar)
                RotinasView()
                    .tabItem { Label("Rotinas", systemImage: "list.bullet.rectangle") }
                    .tag(Separador.rotinas)
                HistoricoView()
                    .tabItem { Label("Histórico", systemImage: "clock.arrow.circlepath") }
                    .tag(Separador.historico)
            }
            if aAbrir ?? mostrarAbertura {
                AberturaView {
                    withAnimation(.easeOut(duration: 0.25)) { aAbrir = false }
                }
                .transition(.opacity)
                .zIndex(1)
            }
        }
        .preferredColorScheme(aparencia.esquema)
    }
}
