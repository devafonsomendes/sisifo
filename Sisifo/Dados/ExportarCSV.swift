import Foundation

/// Converte os treinos num CSV: uma linha por série feita. Serve para folhas de cálculo;
/// a cópia de segurança que volta a entrar na app é a CopiaSeguranca (JSON).
/// É uma função pura (só recebe dados e devolve texto) para ser fácil de testar.
enum ExportarCSV {
    static let cabecalho = "data,treino,exercicio,serie,peso_kg,repeticoes,segundos,aquecimento"

    static func texto(_ treinos: [Workout]) -> String {
        var linhas = [cabecalho]
        // Data em formato ISO (2026-12-20T16:23:00Z): qualquer folha de cálculo a lê.
        let data = ISO8601DateFormatter()
        for treino in treinos {
            for grupo in treino.groups {
                for (i, serie) in grupo.sets.filter(\.isDone).enumerated() {
                    linhas.append([
                        data.string(from: treino.startedAt),
                        campo(treino.title),
                        campo(grupo.name),
                        "\(i + 1)",
                        // Ponto decimal, como manda o formato CSV, mesmo em português.
                        serie.weightKg.formatted(.number.precision(.fractionLength(0...2)).grouping(.never).locale(Locale(identifier: "en_US_POSIX"))),
                        "\(serie.reps)",
                        "\(serie.durationSeconds)",
                        serie.isWarmup ? "sim" : "nao",
                    ].joined(separator: ","))
                }
            }
        }
        return linhas.joined(separator: "\n") + "\n"
    }

    /// Texto entre aspas se tiver vírgulas, aspas ou mudanças de linha (regra do CSV).
    static func campo(_ texto: String) -> String {
        guard texto.contains(where: { ",\"\n".contains($0) }) else { return texto }
        return "\"" + texto.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
