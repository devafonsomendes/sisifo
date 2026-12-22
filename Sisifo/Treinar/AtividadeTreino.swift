import ActivityKit
import Foundation
import SwiftData

/// Liga o treino à Live Activity (ecrã bloqueado e Dynamic Island).
///
/// Só há uma atividade de cada vez. A app atualiza-a quando marcas uma série ou
/// o descanso muda; a contagem decrescente anda sozinha, sem a app acordar.
@MainActor
enum AtividadeTreino {
    static func atualizar(_ treino: Workout, proxima: String?) {
        // A pessoa pode ter desligado as Live Activities nas Definições do iPhone.
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        // Um treino terminado ou apagado nunca volta a acender a atividade.
        guard treino.endedAt == nil, !treino.isDeleted, treino.modelContext != nil else {
            terminar()
            return
        }
        let conteudo = conteudo(treino, proxima: proxima)
        if let atual = Activity<TreinoAtividade>.activities.first(where: { mesmo($0, treino) }) {
            Task { await atual.update(conteudo) }
        } else {
            _ = try? Activity.request(
                attributes: TreinoAtividade(titulo: treino.title, inicio: treino.startedAt),
                content: conteudo
            )
        }
    }

    /// Atualiza a atividade deste treino, se houver uma; nunca cria outra.
    /// Só devolve quando o iOS já recebeu os dados novos.
    static func refrescar(_ treino: Workout, proxima: String?) async {
        guard let atual = Activity<TreinoAtividade>.activities.first(where: { mesmo($0, treino) }) else { return }
        await atual.update(conteudo(treino, proxima: proxima))
    }

    private static func conteudo(_ treino: Workout, proxima: String?) -> ActivityContent<TreinoAtividade.ContentState> {
        let atual = treino.serieAtual
        let estado = TreinoAtividade.ContentState(
            fimDescanso: treino.restEndsAt.flatMap { $0 > .now ? $0 : nil },
            proxima: proxima,
            exercicio: atual?.exerciseOrder,
            serie: atual?.order,
            feitas: treino.doneSets.count,
            total: treino.allSets.count
        )
        // A app não acorda no fim do descanso. O staleDate pede ao iOS para redesenhar a
        // atividade a essa hora; sem ele, a contagem ficava parada em 0:00.
        return ActivityContent(state: estado, staleDate: estado.fimDescanso ?? .now.addingTimeInterval(8 * 3600))
    }

    static func terminar() {
        for atividade in Activity<TreinoAtividade>.activities {
            Task { await atividade.end(nil, dismissalPolicy: .immediate) }
        }
    }

    /// A atividade é deste treino? Compara a hora de início (com margem de um segundo,
    /// porque o iOS guarda a data num formato com menos precisão).
    private static func mesmo(_ atividade: Activity<TreinoAtividade>, _ treino: Workout) -> Bool {
        abs(atividade.attributes.inicio.timeIntervalSince(treino.startedAt)) < 1
    }

    /// Arruma as atividades que ficaram para trás.
    ///
    /// Corre ao abrir a app e sempre que ela volta ao ecrã ou sai dele. Se não há
    /// treino a decorrer, apaga todas; se há, apaga as que são de outro treino.
    /// Sem isto, uma atividade podia ficar na Dynamic Island depois de o treino
    /// acabar (por exemplo, se a app foi fechada a meio de a terminar).
    static func arrumar(emCurso: Workout?) {
        for atividade in Activity<TreinoAtividade>.activities
        where emCurso.map({ !mesmo(atividade, $0) }) ?? true {
            Task { await atividade.end(nil, dismissalPolicy: .immediate) }
        }
    }
}
