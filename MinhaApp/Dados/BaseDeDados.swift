import Foundation
import SwiftData

/// Versão 1 do modelo de dados. Quando o modelo mudar, cria-se uma EsquemaV2
/// e acrescenta-se ao plano abaixo a forma de passar de uma para a outra.
enum EsquemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] {
        [Exercise.self, Routine.self, RoutineItem.self, Workout.self, WorkoutSet.self]
    }
}

enum PlanoMigracao: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [EsquemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

enum BaseDeDados {
    @MainActor
    static func abrir() throws -> ModelContainer {
        let container = try ModelContainer(
            for: Schema(versionedSchema: EsquemaV1.self),
            migrationPlan: PlanoMigracao.self
        )
        try ExerciciosIniciais.carregarSeNecessario(em: container.mainContext)
        return container
    }
}
