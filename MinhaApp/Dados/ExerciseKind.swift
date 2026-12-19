import Foundation

/// Como se regista uma série deste exercício.
///
/// Fica guardado no Exercise como texto (`kindRaw`) e não como enum direto:
/// texto funciona em `#Predicate` e no CloudKit sem surpresas, e se um dia
/// acrescentares um caso novo, os dados antigos continuam a ler-se.
enum ExerciseKind: String, Codable, CaseIterable, Identifiable {
    /// Peso + repetições (supino, agachamento...). O caso normal.
    case weightReps
    /// Repetições com o peso do corpo; peso extra opcional (elevações com cinto).
    case bodyweightReps
    /// Duração em segundos; peso opcional (prancha, farmer's walk).
    case time

    var id: String { rawValue }

    var nome: String {
        switch self {
        case .weightReps: "Peso e repetições"
        case .bodyweightReps: "Peso do corpo"
        case .time: "Tempo"
        }
    }
}
