import Foundation
import SwiftData

/// O que acontece na app quando tocas num botão da Live Activity.
///
/// Usa o mesmo `mainContext` que os ecrãs: se a app estiver aberta por trás,
/// a série aparece logo marcada, sem dois sítios a escrever na base de dados.
@MainActor
enum AcoesAtividade {
    /// Liga os botões à base de dados. Corre no arranque, também quando é o
    /// próprio botão a acordar a app.
    static func ligar(_ container: ModelContainer) {
        let context = container.mainContext
        BotoesAtividade.marcar = { exercicio, serie in
            try marcar(exercicio: exercicio, serie: serie, em: context)
            try await avisar(context)
        }
        BotoesAtividade.maisDescanso = {
            try maisDescanso(em: context)
            try await avisar(context)
        }
    }

    /// Marca a série como feita e começa o descanso, como o ✓ do ecrã do treino.
    /// Só se ela ainda for a próxima: um toque repetido ou atrasado não faz nada.
    static func marcar(exercicio: Int, serie: Int, em context: ModelContext) throws {
        guard let treino = try treinoAberto(em: context),
              let atual = treino.serieAtual,
              atual.exerciseOrder == exercicio, atual.order == serie,
              let grupo = treino.groups.first(where: { $0.id == exercicio }) else { return }
        _ = try GestorTreino(context: context).alternar(atual, em: grupo)
        let d = UserDefaults.standard
        let automatico = d.object(forKey: Preferencias.descansoAutomatico) as? Bool ?? true
        let segundos = grupo.segundosDescanso(padrao: d.object(forKey: Preferencias.descanso) as? Int ?? 90)
        treino.restEndsAt = automatico ? .now.addingTimeInterval(Double(segundos)) : nil
        try context.save()
    }

    /// Mais 30 segundos. Se o descanso já acabou, são 30 a contar de agora.
    static func maisDescanso(em context: ModelContext) throws {
        guard let treino = try treinoAberto(em: context), let fim = treino.restEndsAt else { return }
        treino.restEndsAt = max(fim, .now).addingTimeInterval(30)
        try context.save()
    }

    /// Acerta a notificação e a Live Activity com o que ficou guardado. Espera que
    /// acabem: depois de `perform()` devolver, o iOS pode suspender a app.
    private static func avisar(_ context: ModelContext) async throws {
        guard let treino = try treinoAberto(em: context) else {
            AtividadeTreino.terminar()
            return
        }
        let unidade = UserDefaults.standard.string(forKey: Preferencias.unidade).flatMap(UnidadePeso.init) ?? .kg
        let proxima = treino.textoSerieAtual(unidade)
        await AtividadeTreino.refrescar(treino, proxima: proxima)
        if let fim = treino.restEndsAt, fim > .now {
            await AvisoDescanso.agendarEEsperar(fim: fim, proximo: proxima)
        } else {
            AvisoDescanso.cancelar()
        }
    }

    private static func treinoAberto(em context: ModelContext) throws -> Workout? {
        var consulta = FetchDescriptor<Workout>(
            predicate: #Predicate { $0.endedAt == nil },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
        consulta.fetchLimit = 1
        return try context.fetch(consulta).first
    }
}
