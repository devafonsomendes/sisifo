import Foundation
import UserNotifications

/// O aviso de fim de descanso quando o iPhone está bloqueado ou noutra app.
///
/// É uma notificação local agendada para a hora do fim: o iOS mostra-a mesmo
/// com a app suspensa, coisa que um temporizador dentro da app não consegue.
/// Com um modo de Foco ligado, o iOS cala-a, a não ser que ponhas o Sísifo nas apps
/// permitidas desse Foco. Furar o Foco (`.timeSensitive`) exige uma conta Apple paga.
/// Com a app aberta não aparece nada (a cápsula do descanso já vibra).
enum AvisoDescanso {
    private static let id = "fim-do-descanso"

    /// Pede autorização da primeira vez. Se a pessoa recusar, o descanso continua a
    /// funcionar dentro da app; só falta o aviso com o ecrã bloqueado.
    static func agendar(fim: Date, proximo: String?) {
        Task { await agendarEEsperar(fim: fim, proximo: proximo) }
    }

    /// O mesmo, mas só devolve quando a notificação está agendada. Os botões da Live
    /// Activity precisam disso: a app pode ser suspensa logo a seguir.
    static func agendarEEsperar(fim: Date, proximo: String?) async {
        let centro = UNUserNotificationCenter.current()
        guard (try? await centro.requestAuthorization(options: [.alert, .sound])) == true else { return }
        let conteudo = UNMutableNotificationContent()
        conteudo.title = "Descanso acabou"
        conteudo.body = proximo.map { "Próxima série: \($0)" } ?? "Vamos à próxima série."
        conteudo.sound = .default
        let segundos = fim.timeIntervalSinceNow
        guard segundos > 1 else { return }
        let pedido = UNNotificationRequest(
            identifier: id, content: conteudo,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: segundos, repeats: false)
        )
        // Mesmo identificador: um pedido novo substitui o anterior (+30 s, série seguinte).
        try? await centro.add(pedido)
    }

    /// Pede autorização logo ao abrir o treino, para a pergunta do iOS não
    /// aparecer por cima da primeira série. Só pergunta uma vez na vida da app.
    static func pedirAutorizacao() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    static func cancelar() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }
}
