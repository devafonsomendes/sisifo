import Foundation
import SwiftData

/// Versão 1 do modelo de dados.
///
/// Acrescentar campos com valor por defeito não precisa de mais nada: o SwiftData
/// atualiza sozinho os dados já guardados. Só para mudanças que ele não adivinha
/// (mudar o significado de um campo, por exemplo) é preciso criar uma EsquemaV2
/// e um SchemaMigrationPlan que diga como passar de uma para a outra.
enum EsquemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] {
        [Exercise.self, Routine.self, RoutineItem.self, Workout.self, WorkoutSet.self]
    }
}

/// Abre a base de dados, garante que o catálogo de exercícios está completo
/// e acerta os dados de versões antigas (ver Manutencao).
enum BaseDeDados {
    @MainActor
    static func abrir() throws -> ModelContainer {
        let container = try ModelContainer(for: Schema(versionedSchema: EsquemaV1.self))
        try ExerciciosIniciais.carregarSeNecessario(em: container.mainContext)
        try Manutencao.preencher(em: container.mainContext)
        return container
    }
}
