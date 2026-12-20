import Foundation

/// Contas sobre o histórico de um exercício: recordes e 1RM estimado.
/// Funções puras (recebem números, devolvem números), por isso são fáceis de testar.
enum Recordes {
    /// 1RM estimado pela fórmula de Epley: peso × (1 + reps / 30).
    /// É uma aproximação: acima de ~10 repetições erra cada vez mais, por isso
    /// só conta séries até 12. Uma repetição devolve o próprio peso.
    static func umRM(peso: Double, reps: Int) -> Double? {
        guard peso > 0, reps > 0, reps <= 12 else { return nil }
        return reps == 1 ? peso : peso * (1 + Double(reps) / 30)
    }

    /// Uma série feita, já sem ligação à base de dados.
    struct Serie: Equatable {
        let data: Date
        let pesoKg: Double
        let reps: Int
        let segundos: Int
    }

    /// Um ponto do gráfico: o melhor de um treino.
    struct Ponto: Identifiable, Equatable {
        let data: Date
        let valor: Double
        var id: Date { data }
    }

    struct Resumo: Equatable {
        var pesoMaximo: Serie?
        var melhor1RM: Double?
        /// A série com mais peso × repetições.
        var melhorVolume: Serie?
        var maisTempo: Int?
        var treinos: Int
    }

    static func resumo(_ series: [Serie]) -> Resumo {
        let comPeso = series.filter { $0.pesoKg > 0 }
        return Resumo(
            pesoMaximo: comPeso.max { ($0.pesoKg, $0.reps) < ($1.pesoKg, $1.reps) },
            melhor1RM: comPeso.compactMap { umRM(peso: $0.pesoKg, reps: $0.reps) }.max(),
            melhorVolume: comPeso.max { $0.pesoKg * Double($0.reps) < $1.pesoKg * Double($1.reps) },
            maisTempo: series.map(\.segundos).filter { $0 > 0 }.max(),
            treinos: Set(series.map(\.data)).count
        )
    }

    /// Para o gráfico: em cada treino, o melhor 1RM estimado (ou o maior número de
    /// repetições / segundos, nos exercícios sem peso).
    static func evolucao(_ series: [Serie]) -> [Ponto] {
        Dictionary(grouping: series, by: \.data)
            .compactMap { data, doDia -> Ponto? in
                let rm = doDia.compactMap { umRM(peso: $0.pesoKg, reps: $0.reps) }.max()
                let alternativa = doDia.map { $0.segundos > 0 ? Double($0.segundos) : Double($0.reps) }.max()
                guard let valor = rm ?? alternativa, valor > 0 else { return nil }
                return Ponto(data: data, valor: valor)
            }
            .sorted { $0.data < $1.data }
    }
}
