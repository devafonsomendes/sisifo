import Foundation
import SwiftData
import Testing
@testable import MinhaApp

/// Cada teste usa uma base de dados só em memória, vazia e independente.
@MainActor
struct GestorTreinoTests {
    private let container: ModelContainer
    private let context: ModelContext
    private let gestor: GestorTreino
    private let supino = Exercise(name: "Supino", muscleGroup: "Peito", equipment: "Barra")

    init() throws {
        container = try ModelContainer(
            for: Exercise.self, Routine.self, Workout.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
        context = container.mainContext
        gestor = GestorTreino(context: context)
        context.insert(supino)
    }

    private func rotina(series: Int = 3, repeticoes: Int = 8) -> Routine {
        let rotina = Routine(name: "Push")
        context.insert(rotina)
        let item = RoutineItem(order: 0, targetSets: series, targetReps: repeticoes, exercise: supino)
        context.insert(item)
        item.routine = rotina
        return rotina
    }

    @Test func semHistoricoUsaOsAlvosDaRotina() throws {
        let treino = try gestor.iniciar(rotina: rotina())
        #expect(treino.title == "Push")
        #expect(treino.groups.count == 1)
        #expect(treino.groups[0].sets.map(\.reps) == [8, 8, 8])
        #expect(treino.groups[0].sets.map(\.weightKg) == [0, 0, 0])
    }

    @Test func preencheComOUltimoTreinoTerminado() throws {
        let plano = rotina()
        let primeiro = try gestor.iniciar(rotina: plano)
        primeiro.startedAt = .now.addingTimeInterval(-86_400)
        let grupo = primeiro.groups[0]
        grupo.sets[0].weightKg = 60
        grupo.sets[1].weightKg = 62.5
        grupo.sets[1].reps = 6
        _ = gestor.alternar(grupo.sets[0], em: grupo)
        _ = gestor.alternar(grupo.sets[1], em: grupo)
        try gestor.terminar(primeiro)

        // Só fiz 2 séries: a 3.ª de hoje repete a última que existe.
        let segundo = try gestor.iniciar(rotina: plano)
        #expect(segundo.groups[0].sets.map(\.weightKg) == [60, 62.5, 62.5])
        #expect(segundo.groups[0].sets.map(\.reps) == [8, 6, 6])
        #expect(segundo.doneSets.isEmpty)
    }

    @Test func marcarCopiaOPesoParaAsSeriesAZero() throws {
        let treino = try gestor.iniciar(rotina: rotina())
        let grupo = treino.groups[0]
        grupo.sets[0].weightKg = 50
        grupo.sets[2].weightKg = 40
        #expect(gestor.alternar(grupo.sets[0], em: grupo))
        #expect(grupo.sets.map(\.weightKg) == [50, 50, 40])
        #expect(!gestor.alternar(grupo.sets[0], em: grupo))
    }

    @Test func terminarDeitaForaAsSeriesPorFazer() throws {
        let treino = try gestor.iniciar(rotina: rotina())
        let grupo = treino.groups[0]
        grupo.sets[0].weightKg = 50
        _ = gestor.alternar(grupo.sets[0], em: grupo)
        try gestor.terminar(treino)
        #expect(treino.endedAt != nil)
        #expect(try context.fetchCount(FetchDescriptor<WorkoutSet>()) == 1)
        #expect(treino.volumeKg == 400)
    }

    @Test func editarARotinaNaoMudaOHistorico() throws {
        let plano = rotina()
        let treino = try gestor.iniciar(rotina: plano)
        _ = gestor.alternar(treino.groups[0].sets[0], em: treino.groups[0])
        try gestor.terminar(treino)
        context.delete(plano)
        try context.save()
        #expect(treino.title == "Push")
        #expect(treino.groups.first?.name == "Supino")
    }

    @Test func descartarApagaTambemAsSeries() throws {
        let treino = try gestor.iniciar(rotina: rotina())
        context.delete(treino)
        try context.save()
        #expect(try context.fetchCount(FetchDescriptor<WorkoutSet>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<Exercise>()) == 1)
    }

    @Test func exerciciosIniciaisSoSaoCarregadosUmaVez() throws {
        // O "supino" do init conta como já carregado, por isso começa sem ele.
        context.delete(supino)
        try context.save()
        try ExerciciosIniciais.carregarSeNecessario(em: context)
        try ExerciciosIniciais.carregarSeNecessario(em: context)
        let exercicios = try context.fetch(FetchDescriptor<Exercise>())
        #expect(exercicios.count == 42)
        #expect(exercicios.allSatisfy { Catalogo.musculos.contains($0.muscleGroup) })
        #expect(exercicios.allSatisfy { Catalogo.equipamentos.contains($0.equipment) })
    }
}

struct PesoTests {
    @Test func librasVoltamAoMesmoValor() {
        let kg = UnidadePeso.lb.paraKg(135)
        #expect(abs(kg - 61.235) < 0.001)
        #expect(UnidadePeso.lb.numero(kg) == "135")
    }
}

/// Garante que ninguém quebra, sem querer, as regras do CloudKit.
struct CompatibilidadeICloudTests {
    @Test func modeloCumpreAsRegrasDoCloudKit() {
        let schema = Schema([Exercise.self, Routine.self, Workout.self])
        #expect(schema.entities.count == 5)
        for entidade in schema.entities {
            for campo in entidade.attributes {
                #expect(campo.isOptional || campo.defaultValue != nil, "\(entidade.name).\(campo.name)")
                #expect(!campo.isUnique, "\(entidade.name).\(campo.name)")
            }
            for relacao in entidade.relationships {
                #expect(relacao.isOptional, "\(entidade.name).\(relacao.name)")
                #expect(relacao.inverseName != nil, "\(entidade.name).\(relacao.name)")
            }
        }
    }
}
