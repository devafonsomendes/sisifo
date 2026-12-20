import ActivityKit
import Foundation

/// Liga o treino à Live Activity (ecrã bloqueado e Dynamic Island).
///
/// Só há uma atividade de cada vez. A app atualiza-a quando marcas uma série ou
/// o descanso muda; a contagem decrescente anda sozinha, sem a app acordar.
@MainActor
enum AtividadeTreino {
    static func atualizar(_ treino: Workout, proxima: String?) {
        // A pessoa pode ter desligado as Live Activities nas Definições do iPhone.
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let estado = TreinoAtividade.ContentState(
            fimDescanso: treino.restEndsAt.flatMap { $0 > .now ? $0 : nil },
            proxima: proxima,
            feitas: treino.doneSets.count,
            total: treino.allSets.count
        )
        // O iOS deixa de mostrar a atividade se a app não a atualizar em 8 horas.
        let conteudo = ActivityContent(state: estado, staleDate: .now.addingTimeInterval(8 * 3600))
        if let atual = Activity<TreinoAtividade>.activities.first {
            Task { await atual.update(conteudo) }
        } else {
            _ = try? Activity.request(
                attributes: TreinoAtividade(titulo: treino.title, inicio: treino.startedAt),
                content: conteudo
            )
        }
    }

    static func terminar() {
        for atividade in Activity<TreinoAtividade>.activities {
            Task { await atividade.end(nil, dismissalPolicy: .immediate) }
        }
    }
}
