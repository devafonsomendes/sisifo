import Foundation
import SwiftData

/// Acertos aos dados guardados por versões antigas da app. Corre em cada arranque
/// e é idempotente: só mexe no que ainda está por preencher.
///
/// O SwiftData acrescenta sozinho os campos novos, mas com o valor por defeito
/// (nil ou vazio). Os valores certos (um UUID diferente para cada rotina, a ligação
/// de cada treino à sua rotina) só se podem calcular aqui.
enum Manutencao {
    static func preencher(em context: ModelContext) throws {
        var mudou = false

        let rotinas = try context.fetch(FetchDescriptor<Routine>())
        for rotina in rotinas where rotina.uuid == nil {
            rotina.uuid = UUID()
            mudou = true
        }
        // Antes da v0.4 os treinos só guardavam o nome da rotina. Liga-os pelo nome, uma vez.
        let porNome = Dictionary(rotinas.map { ($0.name, $0) }, uniquingKeysWith: { primeira, _ in primeira })
        for treino in try context.fetch(FetchDescriptor<Workout>()) {
            if treino.uuid == nil {
                treino.uuid = UUID()
                mudou = true
            }
            if treino.routineID == nil, let nome = treino.routineName, let rotina = porNome[nome] {
                treino.routineID = rotina.uuid
                mudou = true
            }
        }
        // Antes da v0.5 as repetições eram um número fixo: passa a ser um intervalo de um só valor.
        let semMaximo = FetchDescriptor<RoutineItem>(predicate: #Predicate { $0.targetRepsMax == 0 })
        for item in try context.fetch(semMaximo) {
            item.targetRepsMax = item.targetReps
            mudou = true
        }
        let semNome = FetchDescriptor<WorkoutSet>(predicate: #Predicate { $0.exerciseName == "" })
        for serie in try context.fetch(semNome) {
            if let nome = serie.exercise?.name {
                serie.exerciseName = nome
                mudou = true
            }
        }
        // Até à v0.5, apagar um exercício deixava linhas vazias nas rotinas.
        for item in try context.fetch(FetchDescriptor<RoutineItem>()) where item.exercise == nil {
            context.delete(item)
            mudou = true
        }
        if mudou { try context.save() }
    }
}
