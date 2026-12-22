import Foundation

/// Qual é a próxima série e quanto se descansa depois dela. Está fora do ecrã porque
/// o ecrã do treino e os botões da Live Activity têm de dar a mesma resposta.
extension Workout {
    /// A primeira série por fazer, pela ordem do treino. nil = estão todas feitas.
    var serieAtual: WorkoutSet? {
        groups.lazy.flatMap(\.sets).first { !$0.isDone }
    }

    /// "Supino plano com barra, 62,5 kg × 8"
    func textoSerieAtual(_ unidade: UnidadePeso) -> String? {
        guard let serie = serieAtual else { return nil }
        let nome = serie.exercise?.name ?? serie.exerciseName
        if serie.exercise?.kind == .time { return "\(nome), \(serie.durationSeconds) s" }
        return serie.weightKg > 0 ? "\(nome), \(unidade.texto(serie.weightKg)) × \(serie.reps)" : "\(nome), \(serie.reps) reps"
    }
}

extension ExerciseGroup {
    /// Descanso do exercício, se tiver um; senão o das Definições.
    func segundosDescanso(padrao: Int) -> Int {
        let proprio = exercise?.restSeconds ?? 0
        return proprio > 0 ? proprio : padrao
    }
}
