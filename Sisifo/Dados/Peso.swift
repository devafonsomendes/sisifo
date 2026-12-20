import Foundation

/// Unidade escolhida pela pessoa. Os dados ficam sempre guardados em kg.
enum UnidadePeso: String, CaseIterable, Identifiable {
    case kg, lb

    var id: String { rawValue }

    private var porKg: Double { self == .kg ? 1 : 2.2046226218 }

    func deKg(_ kg: Double) -> Double { kg * porKg }
    func paraKg(_ valor: Double) -> Double { valor / porKg }

    /// Ex.: "62,5"
    func numero(_ kg: Double) -> String {
        deKg(kg).formatted(.number.precision(.fractionLength(0...2)).grouping(.never))
    }

    /// Ex.: "62,5 kg"
    func texto(_ kg: Double) -> String { "\(numero(kg)) \(rawValue)" }

    /// Ex.: "4 350 kg", sem casas decimais, para volumes.
    func volume(_ kg: Double) -> String {
        "\(deKg(kg).formatted(.number.precision(.fractionLength(0)))) \(rawValue)"
    }
}

/// Nomes das preferências guardadas com @AppStorage.
enum Preferencias {
    static let unidade = "unidadePeso"
    static let descanso = "segundosDescanso"
    static let descansoAutomatico = "descansoAutomatico"
    static let vibrar = "vibrarFimDescanso"
    static let aparencia = "aparencia"
    static let abertura = "mostrarAbertura"
    static let ecraLigado = "ecraLigadoNoTreino"
    static let progressao = "progressaoAtiva"
    static let incremento = "incrementoKg"
    static let barraKg = "pesoBarraKg"
    /// Posto pelo atalho "Começar treino"; o separador Treinar lê-o e apaga-o.
    static let pedidoComecar = "pedidoComecarTreino"
}

