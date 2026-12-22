import Foundation
import SwiftData
import Testing
@testable import Sisifo

/// O que os botões da Live Activity fazem aos dados.
@MainActor
struct AcoesAtividadeTests {
    private let container: ModelContainer
    private let context: ModelContext
    private let treino: Workout
    private let supino = Exercise(name: "Supino", muscleGroup: "Peito", equipment: "Barra")

    init() throws {
        container = try ModelContainer(
            for: Exercise.self, Routine.self, Workout.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
        context = container.mainContext
        context.insert(supino)
        supino.restSeconds = 120
        let gestor = GestorTreino(context: context, progressao: .desligada)
        treino = try gestor.iniciar()
        try gestor.adicionar(supino, a: treino, series: 3)
        try context.save()
    }

    @Test func marcaASerieEComecaODescansoDoExercicio() throws {
        try AcoesAtividade.marcar(exercicio: 0, serie: 0, em: context)
        #expect(treino.groups[0].sets.map(\.isDone) == [true, false, false])
        let falta = try #require(treino.restEndsAt).timeIntervalSinceNow
        #expect(falta > 115 && falta <= 120)
    }

    @Test func toqueRepetidoNaoMarcaASerieSeguinteNemDesmarca() throws {
        try AcoesAtividade.marcar(exercicio: 0, serie: 0, em: context)
        try AcoesAtividade.marcar(exercicio: 0, serie: 0, em: context)
        #expect(treino.groups[0].sets.map(\.isDone) == [true, false, false])
    }

    @Test func maisDescansoSomaAoFimOuContaDeAgora() throws {
        let fim = Date.now.addingTimeInterval(50)
        treino.restEndsAt = fim
        try AcoesAtividade.maisDescanso(em: context)
        #expect(treino.restEndsAt == fim.addingTimeInterval(30))

        treino.restEndsAt = .now.addingTimeInterval(-600)
        try AcoesAtividade.maisDescanso(em: context)
        #expect(try #require(treino.restEndsAt).timeIntervalSinceNow > 25)
    }

    @Test func semDescansoOuSemTreinoNaoFazNada() throws {
        try AcoesAtividade.maisDescanso(em: context)
        #expect(treino.restEndsAt == nil)
        treino.endedAt = .now
        try context.save()
        try AcoesAtividade.marcar(exercicio: 0, serie: 0, em: context)
        #expect(treino.doneSets.isEmpty)
    }
}
