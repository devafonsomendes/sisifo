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
        let posicao = posicao ?? ((treino.groups.last?.id ?? -1) + 1)
        // Quantas vezes este exercício já aparece antes, neste treino.
        let bloco = treino.groups.filter { $0.id < posicao && $0.exercise == exercicio }.count
        let ultima = try ultimaVez(de: exercicio, bloco: bloco, rotinaID: alvoDaRotina ? treino.routineID : nil)
        let anteriores = ultima.series
        let sobe = alvoDaRotina && !porTempo && ultima.comparavel
            && deveSubir(anteriores, alvo: maximo, series: series)

        var series_: [WorkoutSet] = []
        for i in 0..<series {
            // Se hoje há mais séries do que da última vez, repete a última que existir.
            let anterior = i < anteriores.count ? anteriores[i] : anteriores.last
            let serie = WorkoutSet(
                exerciseOrder: posicao, order: aquecimento + i,
                weightKg: (anterior?.weightKg ?? 0) + (sobe ? progressao.incrementoKg : 0),
                // Ao subir o peso, recomeça no fundo do intervalo.
                // Um 0 da última vez não é um valor: usa o alvo.
                reps: porTempo ? 0 : (sobe ? repeticoes : positivo(anterior?.reps) ?? repeticoes),
                durationSeconds: porTempo ? positivo(anterior?.durationSeconds) ?? segundos : 0,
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

    private func positivo(_ n: Int?) -> Int? { n.flatMap { $0 > 0 ? $0 : nil } }

    /// Fizeste as séries todas da última vez, com peso, e todas chegaram ao topo? Então sobe.
    ///
    /// As séries por marcar são apagadas ao terminar, por isso compara-se com quantas a
    /// rotina pede: uma de três não chega. Se entretanto mudaste o intervalo da rotina,
    /// também não sobe: 10 repetições eram poucas em 8–12, e não provam nada em 3–5.
    func deveSubir(_ anteriores: [WorkoutSet], alvo: Int, series: Int) -> Bool {
        progressao.ativa && progressao.incrementoKg > 0
            && !anteriores.isEmpty && anteriores.count >= series
            && anteriores.allSatisfy {
                $0.weightKg > 0 && $0.reps >= alvo && ($0.targetRepsMax == 0 || $0.targetRepsMax == alvo)
            }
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
    ///
    /// As séries já feitas não se perdem: ficam no exercício antigo, e o novo entra
    /// logo a seguir só com as que faltavam.
    func trocar(_ grupo: ExerciseGroup, por exercicio: Exercise, em treino: Workout) throws {
        let series = max(grupo.workingSets.filter { !$0.isDone }.count, 1)
        let primeira = grupo.workingSets.first
        // Um exercício de tempo tem 0 repetições: não serve de alvo para o novo.
        let repeticoes = positivo(primeira?.targetReps) ?? positivo(primeira?.reps) ?? 10
        let maximo = max(primeira?.targetRepsMax ?? 0, repeticoes)
        let temFeitas = grupo.sets.contains(where: \.isDone)
        if temFeitas {
            for s in treino.allSets where s.exerciseOrder > grupo.id { s.exerciseOrder += 1 }
        }
        for s in grupo.sets where !s.isDone { context.delete(s) }
        try adicionar(exercicio, a: treino, series: series, repeticoes: repeticoes, repeticoesMax: maximo,
                      posicao: temFeitas ? grupo.id + 1 : grupo.id, alvoDaRotina: (primeira?.targetReps ?? 0) > 0)
        try guardar()
    }

    /// Apaga um exercício criado pela pessoa e tira-o das rotinas. As séries antigas
    /// ficam no histórico, com uma cópia do nome.
    func apagar(_ exercicio: Exercise) throws {
        for serie in exercicio.workoutSets ?? [] where serie.exerciseName.isEmpty {
            serie.exerciseName = exercicio.name
        }
        for item in exercicio.routineItems ?? [] { context.delete(item) }
        context.delete(exercicio)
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

    /// O que fizeste da última vez num exercício.
    struct UltimaVez {
        var series: [WorkoutSet] = []
        /// Foi na mesma rotina e no mesmo sítio dela? Só assim serve para decidir se o peso sobe.
        var comparavel = false
    }

    /// As séries (sem aquecimento) da última vez que fizeste este exercício.
    /// É uma consulta e não um campo guardado, para nunca haver dois valores a discordar.
    ///
    /// - Com `rotinaID`, prefere o último treino dessa rotina: o peso de um dia de 3–5
    ///   repetições não serve para um dia de 8–12. Se nunca o fizeste nela, usa o mais recente.
    /// - `bloco`: numa rotina com o mesmo exercício duas vezes, 0 é a primeira e 1 a segunda.
    ///
    /// Pede à base de dados só as séries feitas deste exercício, em vez de carregar
    /// todos os treinos: com anos de histórico, a diferença nota-se.
    func ultimaVez(de exercicio: Exercise, bloco: Int = 0, rotinaID: UUID? = nil) throws -> UltimaVez {
        let id = exercicio.persistentModelID
        let consulta = FetchDescriptor<WorkoutSet>(predicate: #Predicate { serie in
            serie.isDone && !serie.isWarmup && serie.exercise?.persistentModelID == id
        })
        let terminadas = try context.fetch(consulta).filter { $0.workout?.endedAt != nil }
        let treinos = terminadas.compactMap(\.workout)
        let daRotina = rotinaID == nil ? [] : treinos.filter { $0.routineID == rotinaID }
        guard let ultimo = (daRotina.isEmpty ? treinos : daRotina).max(by: { $0.startedAt < $1.startedAt })
        else { return UltimaVez() }

        let blocos = Dictionary(grouping: terminadas.filter { $0.workout == ultimo }, by: \.exerciseOrder)
            .sorted { $0.key < $1.key }
            .map { $0.value.sorted { $0.order < $1.order } }
        return UltimaVez(
            series: bloco < blocos.count ? blocos[bloco] : (blocos.last ?? []),
            comparavel: !daRotina.isEmpty && bloco < blocos.count
        )
    }
}
