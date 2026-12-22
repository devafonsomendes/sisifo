import Foundation
import SwiftData

/// A regra de progressão (dupla progressão): com um intervalo de 8–12, vais
/// subindo as repetições com o mesmo peso. Quando chegas a 12 em todas as séries,
/// o peso sobe um degrau e voltas às 8.
struct Progressao {
    var ativa: Bool
    var incrementoKg: Double

    /// O que está nas Definições.
    static var definida: Progressao {
        let d = UserDefaults.standard
        return Progressao(
            ativa: d.object(forKey: Preferencias.progressao) as? Bool ?? true,
            incrementoKg: (d.object(forKey: Preferencias.incremento) as? Double) ?? 2.5
        )
    }

    static let desligada = Progressao(ativa: false, incrementoKg: 0)
}

/// As regras de um treino, separadas dos ecrãs: iniciar, acrescentar séries, terminar.
struct GestorTreino {
    let context: ModelContext
    var progressao: Progressao = .definida

    /// Cria um treino. Com rotina, já traz as séries todas preenchidas.
    func iniciar(rotina: Routine? = nil) throws -> Workout {
        let treino = Workout(routineName: rotina?.name, routineID: rotina?.uuid)
        context.insert(treino)
        for item in rotina?.sortedItems ?? [] {
            guard let exercicio = item.exercise else { continue }
            try adicionar(
                exercicio, a: treino,
                series: item.targetSets, repeticoes: item.targetReps, repeticoesMax: item.repsMax,
                segundos: item.targetSeconds, aquecimento: item.warmupSets, alvoDaRotina: true
            )
        }
        try guardar()
        return treino
    }

    /// Acrescenta um exercício, preenchido com os valores da última vez que o fizeste.
    /// `repeticoes...repeticoesMax` é o intervalo alvo; `posicao` nil = no fim.
    /// `alvoDaRotina`: o intervalo vem de uma rotina e serve à regra de progressão.
    func adicionar(
        _ exercicio: Exercise, a treino: Workout,
        series: Int = 3, repeticoes: Int = 10, repeticoesMax: Int? = nil, segundos: Int = 30,
        aquecimento: Int = 0, posicao: Int? = nil, alvoDaRotina: Bool = false
    ) throws {
        let porTempo = exercicio.kind == .time
        let maximo = max(repeticoesMax ?? repeticoes, repeticoes)
        let anteriores = try ultimasSeries(de: exercicio)
        let posicao = posicao ?? ((treino.groups.last?.id ?? -1) + 1)
        let sobe = alvoDaRotina && !porTempo && deveSubir(anteriores, alvo: maximo)

        var series_: [WorkoutSet] = []
        for i in 0..<series {
            // Se hoje há mais séries do que da última vez, repete a última que existir.
            let anterior = i < anteriores.count ? anteriores[i] : anteriores.last
            let serie = WorkoutSet(
                exerciseOrder: posicao, order: aquecimento + i,
                weightKg: (anterior?.weightKg ?? 0) + (sobe ? progressao.incrementoKg : 0),
                // Ao subir o peso, recomeça no fundo do intervalo.
                reps: sobe ? repeticoes : (anterior?.reps ?? (porTempo ? 0 : repeticoes)),
                durationSeconds: anterior?.durationSeconds ?? (porTempo ? segundos : 0),
                exercise: exercicio
            )
            if sobe { serie.progressionKg = progressao.incrementoKg }
            series_.append(serie)
        }
        // Aquecimento: metade do peso da primeira série, arredondado a 2,5 kg.
        let pesoTrabalho = series_.first?.weightKg ?? 0
        for i in 0..<(porTempo ? 0 : aquecimento) {
            let serie = WorkoutSet(
                exerciseOrder: posicao, order: i,
                weightKg: (pesoTrabalho * 0.5 / 2.5).rounded() * 2.5,
                reps: repeticoes, exercise: exercicio
            )
            serie.isWarmup = true
            series_.append(serie)
        }
        for serie in series_ {
            if alvoDaRotina && !porTempo {
                serie.targetReps = repeticoes
                serie.targetRepsMax = maximo
            }
            context.insert(serie)
            serie.workout = treino
        }
    }

    /// Todas as séries da última vez chegaram ao alvo, com peso? Então sobe.
    func deveSubir(_ anteriores: [WorkoutSet], alvo: Int) -> Bool {
        progressao.ativa && progressao.incrementoKg > 0 && !anteriores.isEmpty
            && anteriores.allSatisfy { $0.weightKg > 0 && $0.reps >= alvo }
    }

    /// Mais uma série no fim de um exercício, igual à anterior.
    func adicionarSerie(a grupo: ExerciseGroup, em treino: Workout) throws {
        guard let ultima = grupo.sets.last else { return }
        let serie = WorkoutSet(
            exerciseOrder: grupo.id, order: ultima.order + 1,
            weightKg: ultima.weightKg, reps: ultima.reps, durationSeconds: ultima.durationSeconds,
            exercise: ultima.exercise
        )
        serie.exerciseName = ultima.exerciseName
        serie.targetReps = ultima.targetReps
        serie.targetRepsMax = ultima.targetRepsMax
        context.insert(serie)
        serie.workout = treino
        try guardar()
    }

    func apagar(_ serie: WorkoutSet) throws {
        context.delete(serie)
        try guardar()
    }

    /// Marca ou desmarca uma série. Devolve true se ficou feita.
    func alternar(_ serie: WorkoutSet, em grupo: ExerciseGroup) throws -> Bool {
        serie.isDone.toggle()
        if serie.isDone {
            // Primeira vez num exercício: as séries seguintes ainda estão a 0, copia o peso.
            for seguinte in grupo.sets
            where seguinte.order > serie.order && !seguinte.isDone && seguinte.weightKg == 0 && !seguinte.isWarmup {
                seguinte.weightKg = serie.weightKg
            }
        }
        try guardar()
        return serie.isDone
    }

    /// Mudaste o peso de uma série: passa o novo às seguintes por fazer.
    ///
    /// Só mexe nas que tinham o mesmo peso que esta (ou nenhum). Se puseste pesos
    /// diferentes de propósito (60, 65, 70), esses ficam como estão. O aquecimento
    /// não passa o peso às séries a sério, nem o contrário.
    func propagarPeso(de serie: WorkoutSet, antes: Double, em treino: Workout) throws {
        let igual = { (a: Double, b: Double) in abs(a - b) < 0.01 }
        guard serie.weightKg > 0, !serie.isWarmup, !igual(serie.weightKg, antes) else { return }
        for seguinte in treino.allSets
        where seguinte.exerciseOrder == serie.exerciseOrder && seguinte.order > serie.order
            && !seguinte.isDone && !seguinte.isWarmup
            && (igual(seguinte.weightKg, antes) || seguinte.weightKg == 0) {
            seguinte.weightKg = serie.weightKg
        }
        try guardar()
    }

    /// Passa uma série a aquecimento, ou de volta a série normal.
    func alternarAquecimento(_ serie: WorkoutSet) throws {
        serie.isWarmup.toggle()
        try guardar()
    }

    // MARK: Exercícios inteiros, durante o treino

    /// Troca a posição de um exercício com o de cima (-1) ou o de baixo (+1).
    func mover(_ grupo: ExerciseGroup, por passo: Int, em treino: Workout) throws {
        let grupos = treino.groups
        guard let i = grupos.firstIndex(where: { $0.id == grupo.id }),
              grupos.indices.contains(i + passo) else { return }
        let outro = grupos[i + passo]
        for s in grupo.sets { s.exerciseOrder = outro.id }
        for s in outro.sets { s.exerciseOrder = grupo.id }
        try guardar()
    }

    /// Tira um exercício do treino, com as séries todas.
    func remover(_ grupo: ExerciseGroup) throws {
        for s in grupo.sets { context.delete(s) }
        try guardar()
    }

    /// Põe outro exercício no lugar deste, com o mesmo número de séries,
    /// preenchidas com o que fizeste no novo da última vez.
    func trocar(_ grupo: ExerciseGroup, por exercicio: Exercise, em treino: Workout) throws {
        let series = max(grupo.workingSets.count, 1)
        let primeira = grupo.workingSets.first
        let repeticoes = (primeira?.targetReps ?? 0) > 0 ? primeira!.targetReps : (primeira?.reps ?? 10)
        let maximo = max(primeira?.targetRepsMax ?? 0, repeticoes)
        for s in grupo.sets { context.delete(s) }
        try adicionar(exercicio, a: treino, series: series, repeticoes: repeticoes, repeticoesMax: maximo,
                      posicao: grupo.id, alvoDaRotina: (primeira?.targetReps ?? 0) > 0)
        try guardar()
    }

    // MARK: Fim

    /// Fecha o treino e deita fora as séries que ficaram por fazer.
    func terminar(_ treino: Workout) throws {
        for serie in treino.allSets where !serie.isDone { context.delete(serie) }
        treino.endedAt = .now
        treino.restEndsAt = nil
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

    /// Os exercícios que fizeste há menos tempo, sem repetidos, para o topo do seletor.
    /// Lê só os últimos 20 treinos: chega, e não pesa com anos de histórico.
    static func recentes(em context: ModelContext) throws -> [Exercise] {
        var consulta = FetchDescriptor<Workout>(predicate: #Predicate { $0.endedAt != nil },
                                                sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
        consulta.fetchLimit = 20
        var vistos = Set<PersistentIdentifier>()
        return try context.fetch(consulta)
            .flatMap(\.groups)
            .filter { $0.sets.contains(where: \.isDone) }
            .compactMap(\.exercise)
            .filter { vistos.insert($0.persistentModelID).inserted }
    }

    /// As séries (sem aquecimento) do treino terminado mais recente com este exercício.
    /// É uma consulta e não um campo guardado, para nunca haver dois valores a discordar.
    ///
    /// Pede à base de dados só as séries feitas deste exercício, em vez de carregar
    /// todos os treinos: com anos de histórico, a diferença nota-se.
    func ultimasSeries(de exercicio: Exercise) throws -> [WorkoutSet] {
        let id = exercicio.persistentModelID
        let consulta = FetchDescriptor<WorkoutSet>(predicate: #Predicate { serie in
            serie.isDone && !serie.isWarmup && serie.exercise?.persistentModelID == id
        })
        let terminadas = try context.fetch(consulta).filter { $0.workout?.endedAt != nil }
        guard let ultimo = terminadas.compactMap(\.workout).max(by: { $0.startedAt < $1.startedAt }) else { return [] }
        return terminadas
            .filter { $0.workout == ultimo }
            .sorted { ($0.exerciseOrder, $0.order) < ($1.exerciseOrder, $1.order) }
    }
}
