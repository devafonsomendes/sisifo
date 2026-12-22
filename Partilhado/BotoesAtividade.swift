import AppIntents

/// Os dois botões da Live Activity: "Marcar série" e "+30 s".
///
/// Este ficheiro está nos dois alvos. A extensão precisa destes tipos para desenhar
/// os botões, mas quem os executa é a app: por serem `LiveActivityIntent`, o iOS
/// acorda a app em segundo plano (sem a abrir) e chama `perform()` lá. É por isso
/// que chegam à base de dados sem ser preciso partilhá-la com a extensão.
struct MarcarSerieIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Marcar série"
    /// Só faz sentido no botão: não aparece na app Atalhos.
    static let isDiscoverable = false

    /// Que série estava escrita no botão. Se tocares duas vezes seguidas, o segundo
    /// toque ainda fala da mesma série, que já está feita, e não marca a seguinte.
    @Parameter(title: "Exercício") var exercicio: Int
    @Parameter(title: "Série") var serie: Int

    init() {}

    init(exercicio: Int, serie: Int) {
        self.exercicio = exercicio
        self.serie = serie
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        try await BotoesAtividade.marcar?(exercicio, serie)
        return .result()
    }
}

struct MaisDescansoIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Mais 30 segundos de descanso"
    static let isDiscoverable = false

    @MainActor
    func perform() async throws -> some IntentResult {
        try await BotoesAtividade.maisDescanso?()
        return .result()
    }
}

/// O que cada botão faz. A app preenche isto ao arrancar (ver AcoesAtividade);
/// na extensão fica vazio, porque lá o código da app não existe.
@MainActor
enum BotoesAtividade {
    static var marcar: ((_ exercicio: Int, _ serie: Int) async throws -> Void)?
    static var maisDescanso: (() async throws -> Void)?
}
