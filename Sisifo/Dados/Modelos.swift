import Foundation
import SwiftData

// Cada classe com @Model é uma entidade que o SwiftData guarda no iPhone
// (por baixo é uma base de dados SQLite).
//
// O PLANO (Routine) está separado do QUE ACONTECEU (Workout):
// assim, editar uma rotina nunca altera o histórico.
//
// Para um dia ligarmos o iCloud (fase 3), o CloudKit exige que:
//   1. cada campo tenha valor por defeito ou seja opcional;
//   2. cada relação seja opcional e tenha uma inversa;
//   3. não haja campos @Attribute(.unique).
// É por isso que as listas são `[X]?` e existem propriedades calculadas para as ler.

/// Um exercício do catálogo ou criado pela pessoa.
@Model
final class Exercise {
    var name: String = ""
    var muscleGroup: String = ""
    var equipment: String = ""
    var isCustom: Bool = false

    /// Identificador estável do catálogo (ex.: "supino-plano-barra"). Vazio nos
    /// exercícios personalizados. Não é `@Attribute(.unique)` porque o CloudKit
    /// não o permite; o seed loader é que evita duplicados.
    var seedID: String = ""
    /// Nome em inglês, útil para pesquisar ("bench" encontra o supino).
    var nameEn: String = ""
    /// Músculos secundários separados por vírgulas ("Tríceps,Ombros").
    /// Texto e não [String] para não depender de como o SwiftData/CloudKit
    /// guardam arrays. Lê e escreve através de `secondaryMuscles`.
    var secondaryMusclesRaw: String = ""
    /// Ver ExerciseKind. Lê e escreve através de `kind`.
    var kindRaw: String = ExerciseKind.weightReps.rawValue
    /// Notas da pessoa sobre o exercício ("banco no 4", "pega neutra"). Aparecem no treino.
    var notes: String = ""
    /// Descanso depois de cada série deste exercício. 0 = usa o das Definições.
    var restSeconds: Int = 0

    // Inversas, exigidas pelo CloudKit. Não as usamos diretamente nos ecrãs.
    @Relationship(deleteRule: .nullify, inverse: \RoutineItem.exercise)
    var routineItems: [RoutineItem]? = []
    @Relationship(deleteRule: .nullify, inverse: \WorkoutSet.exercise)
    var workoutSets: [WorkoutSet]? = []

    init(
        name: String, muscleGroup: String, equipment: String,
        isCustom: Bool = false, kind: ExerciseKind = .weightReps
    ) {
        self.name = name
        self.muscleGroup = muscleGroup
        self.equipment = equipment
        self.isCustom = isCustom
        self.kindRaw = kind.rawValue
    }

    var kind: ExerciseKind {
        get { ExerciseKind(rawValue: kindRaw) ?? .weightReps }
        set { kindRaw = newValue.rawValue }
    }

    var secondaryMuscles: [String] {
        get { secondaryMusclesRaw.split(separator: ",").map(String.init) }
        set { secondaryMusclesRaw = newValue.joined(separator: ",") }
    }
}

// MARK: - Plano

/// Um treino planeado, por exemplo "Push".
@Model
final class Routine {
    /// Identificador estável, para os treinos se ligarem à rotina mesmo que mude de nome.
    /// Opcional porque as rotinas antigas não o tinham: Manutencao.preencher dá-lhes um.
    var uuid: UUID?
    var name: String = ""
    // .cascade: apagar a rotina apaga também as suas linhas.
    @Relationship(deleteRule: .cascade, inverse: \RoutineItem.routine)
    var items: [RoutineItem]? = []

    init(name: String) {
        self.name = name
        self.uuid = UUID()
    }

    /// O SwiftData não garante a ordem das listas, por isso ordenamos sempre.
    var sortedItems: [RoutineItem] {
        (items ?? []).sorted { $0.order < $1.order }
    }
}

/// Uma linha da rotina: que exercício, por que ordem e com que alvos.
@Model
final class RoutineItem {
    var order: Int = 0
    var targetSets: Int = 3
    var targetReps: Int = 10
    /// Usado em vez de targetReps nos exercícios de tempo.
    var targetSeconds: Int = 30
    var exercise: Exercise?
    var routine: Routine?

    init(order: Int, targetSets: Int = 3, targetReps: Int = 10, exercise: Exercise) {
        self.order = order
        self.targetSets = targetSets
        self.targetReps = targetReps
        self.exercise = exercise
    }
}

// MARK: - O que aconteceu

/// Um treino feito ou a decorrer.
@Model
final class Workout {
    var startedAt: Date = Date.now
    /// Enquanto for nil, o treino está a decorrer.
    var endedAt: Date?
    /// Cópia do nome da rotina, para mostrar. Não é uma ligação a ela.
    var routineName: String?
    /// A rotina de onde veio, pelo `uuid`. Serve para saber quando a fizeste pela última vez.
    var routineID: UUID?
    /// Identificador estável, usado ao importar uma cópia de segurança para não duplicar.
    var uuid: UUID?
    /// Fim do descanso a decorrer. Guardado aqui (e não só no ecrã) para sobreviver
    /// a fechar a app, e para a notificação e o ecrã dizerem a mesma hora.
    var restEndsAt: Date?
    @Relationship(deleteRule: .cascade, inverse: \WorkoutSet.workout)
    var sets: [WorkoutSet]? = []

    init(startedAt: Date = .now, routineName: String? = nil, routineID: UUID? = nil) {
        self.startedAt = startedAt
        self.routineName = routineName
        self.routineID = routineID
        self.uuid = UUID()
    }

    var title: String { routineName ?? "Treino livre" }

    var allSets: [WorkoutSet] { sets ?? [] }

    var doneSets: [WorkoutSet] { allSets.filter(\.isDone) }

    /// Volume total em kg: soma de peso × repetições das séries feitas, sem aquecimento.
    var volumeKg: Double {
        doneSets.filter { !$0.isWarmup }.reduce(0) { $0 + $1.weightKg * Double($1.reps) }
    }

    /// As séries agrupadas por exercício, pela ordem do treino.
    var groups: [ExerciseGroup] {
        Dictionary(grouping: allSets, by: \.exerciseOrder)
            .map { ExerciseGroup(id: $0.key, sets: $0.value.sorted { $0.order < $1.order }) }
            .sorted { $0.id < $1.id }
    }
}

/// Uma série de um treino. Só conta para o histórico se `isDone` for true.
@Model
final class WorkoutSet {
    /// Posição do exercício dentro do treino (1.º exercício, 2.º exercício...).
    var exerciseOrder: Int = 0
    /// Posição da série dentro do exercício.
    var order: Int = 0
    /// Sempre em kg. A conversão para lb só acontece ao mostrar.
    var weightKg: Double = 0
    var reps: Int = 0
    /// Só nos exercícios de tempo (prancha...). Nesses, `reps` fica a 0.
    var durationSeconds: Int = 0
    var isDone: Bool = false
    /// Série de aquecimento: não conta para o volume, recordes nem pré-preenchimento.
    var isWarmup: Bool = false
    /// Cópia do nome do exercício, para o histórico continuar legível se o apagares.
    var exerciseName: String = ""
    /// Quanto o peso subiu em relação à última vez, pela regra de progressão (0 = não subiu).
    var progressionKg: Double = 0
    var exercise: Exercise?
    var workout: Workout?

    init(
        exerciseOrder: Int, order: Int, weightKg: Double,
        reps: Int, durationSeconds: Int = 0, exercise: Exercise?
    ) {
        self.exerciseOrder = exerciseOrder
        self.order = order
        self.weightKg = weightKg
        self.reps = reps
        self.durationSeconds = durationSeconds
        self.exercise = exercise
        self.exerciseName = exercise?.name ?? ""
    }
}

/// Agrupamento só para mostrar no ecrã. É uma struct normal: não fica guardada.
struct ExerciseGroup: Identifiable {
    /// Posição do exercício no treino.
    let id: Int
    let sets: [WorkoutSet]

    var exercise: Exercise? { sets.first?.exercise }
    var name: String {
        if let nome = exercise?.name { return nome }
        let copia = sets.first?.exerciseName ?? ""
        return copia.isEmpty ? "Exercício apagado" : copia
    }
    /// As séries que contam (sem aquecimento).
    var workingSets: [WorkoutSet] { sets.filter { !$0.isWarmup } }
    var isTimed: Bool { exercise?.kind == .time }
}
