import AppIntents
import Foundation

/// "Começar treino" para a Siri, o Spotlight, os Atalhos e o botão de Ação.
/// Abre a app e começa a próxima rotina (a feita há mais tempo), como o botão grande.
///
/// A ação corre antes de a app estar pronta, por isso só deixa um pedido em
/// UserDefaults; o separador Treinar vê-o e começa o treino.
struct ComecarTreinoIntent: AppIntent {
    static let title: LocalizedStringResource = "Começar treino"
    static let description = IntentDescription("Abre o Sísifo e começa a próxima rotina.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        UserDefaults.standard.set(true, forKey: Preferencias.pedidoComecar)
        return .result()
    }
}

struct AtalhosSisifo: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ComecarTreinoIntent(),
            phrases: ["Começar treino no \(.applicationName)", "Treinar com o \(.applicationName)"],
            shortTitle: "Começar treino",
            systemImageName: "dumbbell.fill"
        )
    }
}
