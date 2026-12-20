import Foundation
import SwiftData

/// As regras de um treino, separadas dos ecrãs: iniciar, acrescentar séries, terminar.
struct GestorTreino {
    let context: ModelContext

    /// Cria um treino. Com rotina, já traz as séries todas preenchidas.
    func iniciar(rotina: Routine? = nil) throws -> Workout {
        let treino = Workout(routineName: rotina?.name)
        context.insert(treino)
        for item in rotina?.sortedItems ?? [] {
            guard let exercicio = item.exercise else { continue }
            try adicionar(
                exercicio, a: treino,
                series: item.targetSets, repeticoes: item.targetReps, segundos: item.targetSeconds
            )
        }
        try guardar()
        return treino
    }

    /// Acrescenta um exercício, preenchido com os valores da última vez que o fizeste.
    func adicionar(
        _ exercicio: Exercise, a treino: Workout,
        series: Int = 3, repeticoes: Int = 10, segundos: Int = 30
    ) throws {
        let porTempo = exercicio.kind == .time
        let anteriores = try ultimasSeries(de: exercicio)
        let posicao = (treino.groups.last?.id ?? -1) + 1
        for i in 0..<series {
            // Se hoje há mais séries do que da última vez, repete a última que existir.
            let anterior = i < anteriores.count ? anteriores[i] : anteriores.last
            let serie = WorkoutSet(
                exerciseOrder: posicao, order: i,
                weightKg: anterior?.weightKg ?? 0,
                reps: anterior?.reps ?? (porTempo ? 0 : repeticoes),
                durationSeconds: anterior?.durationSeconds ?? (porTempo ? segundos : 0),
                exercise: exercicio
            )
            context.insert(serie)
            serie.workout = treino
        }
    }

    /// Mais uma série no fim de um exercício, igual à anterior.
    func adicionarSerie(a grupo: ExerciseGroup, em treino: Workout) {
        guard let ultima = grupo.sets.last else { return }
        let serie = WorkoutSet(
            exerciseOrder: grupo.id, order: ultima.order + 1,
            weightKg: ultima.weightKg, reps: ultima.reps, durationSeconds: ultima.durationSeconds,
            exercise: ultima.exercise
        )
        context.insert(serie)
        serie.workout = treino
    }

    /// Marca ou desmarca uma série. Devolve true se ficou feita.
    func alternar(_ serie: WorkoutSet, em grupo: ExerciseGroup) throws -> Bool {
        serie.isDone.toggle()
        if serie.isDone {
            // Primeira vez num exercício: as séries seguintes ainda estão a 0, copia o peso.
            for seguinte in grupo.sets
            where seguinte.order > serie.order && !seguinte.isDone && seguinte.weightKg == 0 {
                seguinte.weightKg = serie.weightKg
            }
        }
        try guardar()
        return serie.isDone
    }

    /// Fecha o treino e deita fora as séries que ficaram por fazer.
    func terminar(_ treino: Workout) throws {
        for serie in treino.allSets where !serie.isDone { context.delete(serie) }
        treino.endedAt = .now
        try guardar()
    }

    /// Apaga o treino e, por cascata, as suas séries.
    func descartar(_ treino: Workout) throws {
        context.delete(treino)
        try guardar()
    }

    /// Se guardar falhar, desfaz as alterações por guardar: o treino continua aberto
    /// e o que está no ecrã volta a ser igual ao que está na base de dados.
    private func guardar() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    /// As séries feitas no treino terminado mais recente que inclui este exercício.
    /// É uma consulta e não um campo guardado, para nunca haver dois valores a discordar.
    private func ultimasSeries(de exercicio: Exercise) throws -> [WorkoutSet] {
        let terminados = FetchDescriptor<Workout>(
            predicate: #Predicate { $0.endedAt != nil },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
        for treino in try context.fetch(terminados) {
            let series = treino.doneSets
                .filter { $0.exercise == exercicio }
                .sorted { ($0.exerciseOrder, $0.order) < ($1.exerciseOrder, $1.order) }
            if !series.isEmpty { return series }
        }
        return []
    }
}
