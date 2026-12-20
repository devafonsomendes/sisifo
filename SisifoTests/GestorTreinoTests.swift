import Foundation
import SwiftData
import Testing
@testable import Sisifo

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
        gestor = GestorTreino(context: context, progressao: .desligada)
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
        _ = try gestor.alternar(grupo.sets[0], em: grupo)
        _ = try gestor.alternar(grupo.sets[1], em: grupo)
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
        #expect(try gestor.alternar(grupo.sets[0], em: grupo))
        #expect(grupo.sets.map(\.weightKg) == [50, 50, 40])
        #expect(try gestor.alternar(grupo.sets[0], em: grupo) == false)
    }

    @Test func terminarDeitaForaAsSeriesPorFazer() throws {
        let treino = try gestor.iniciar(rotina: rotina())
        let grupo = treino.groups[0]
        grupo.sets[0].weightKg = 50
        _ = try gestor.alternar(grupo.sets[0], em: grupo)
        try gestor.terminar(treino)
        #expect(treino.endedAt != nil)
        #expect(try context.fetchCount(FetchDescriptor<WorkoutSet>()) == 1)
        #expect(treino.volumeKg == 400)
    }

    @Test func editarARotinaNaoMudaOHistorico() throws {
        let plano = rotina()
        let treino = try gestor.iniciar(rotina: plano)
        _ = try gestor.alternar(treino.groups[0].sets[0], em: treino.groups[0])
        try gestor.terminar(treino)
        context.delete(plano)
        try context.save()
        #expect(treino.title == "Push")
        #expect(treino.groups.first?.name == "Supino")
    }

    @Test func descartarApagaTambemAsSeries() throws {
        let treino = try gestor.iniciar(rotina: rotina())
        try gestor.descartar(treino)
        #expect(try context.fetchCount(FetchDescriptor<WorkoutSet>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<Exercise>()) == 1)
    }

    @Test func exerciciosDeTempoUsamSegundos() throws {
        let prancha = Exercise(name: "Prancha", muscleGroup: "Core", equipment: "Peso do corpo", kind: .time)
        context.insert(prancha)
        let primeiro = try gestor.iniciar()
        try gestor.adicionar(prancha, a: primeiro, series: 1, segundos: 45)
        let grupo = primeiro.groups[0]
        #expect(grupo.isTimed)
        #expect(grupo.sets[0].durationSeconds == 45)
        #expect(grupo.sets[0].reps == 0)
        grupo.sets[0].durationSeconds = 60
        _ = try gestor.alternar(grupo.sets[0], em: grupo)
        try gestor.terminar(primeiro)
        #expect(primeiro.volumeKg == 0)

        let segundo = try gestor.iniciar()
        try gestor.adicionar(prancha, a: segundo, series: 2)
        #expect(segundo.groups[0].sets.map(\.durationSeconds) == [60, 60])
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
        let schema = Schema(versionedSchema: EsquemaV1.self)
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
