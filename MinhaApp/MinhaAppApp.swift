import SwiftUI
import SwiftData

/// Ponto de entrada da app. Abre a base de dados e mostra os separadores.
@main
struct MinhaAppApp: App {
    private let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(for: Exercise.self, Routine.self, Workout.self)
            try ExerciciosIniciais.carregarSeNecessario(em: container.mainContext)
        } catch {
            fatalError("Não foi possível abrir os dados da app: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            EscolherExercicioView { _ in }
        }
        .modelContainer(container)
    }
}
