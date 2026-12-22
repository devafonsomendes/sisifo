import Foundation
#if canImport(ActivityKit)
import ActivityKit

/// Os dados da Live Activity do treino (ecrã bloqueado e Dynamic Island).
///
/// Este ficheiro está em dois alvos: na app, que inicia e atualiza a atividade,
/// e na extensão SisifoWidgets, que a desenha. Os dois têm de concordar no formato.
struct TreinoAtividade: ActivityAttributes {
    /// O que muda durante o treino.
    struct ContentState: Codable, Hashable {
        /// Fim do descanso a decorrer; nil = sem descanso (mostra a próxima série).
        var fimDescanso: Date?
        /// "Supino plano com barra, 62,5 kg × 8"
        var proxima: String?
        /// Que série é essa (posição do exercício e da série), para o botão ✓ saber
        /// o que marcar; nil = estão todas feitas e o botão não aparece.
        var exercicio: Int?
        var serie: Int?
        var feitas: Int
        var total: Int
    }

    /// O que não muda: o nome do treino e quando começou.
    var titulo: String
    var inicio: Date
}
#endif
