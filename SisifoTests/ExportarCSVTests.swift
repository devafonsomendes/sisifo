import Foundation
import SwiftData
import Testing
@testable import Sisifo

/// O CSV exportado nas Definições: uma linha por série feita, com ponto decimal.
@MainActor
struct ExportarCSVTests {
    private let container: ModelContainer
    private let context: ModelContext

    init() throws {
        container = try ModelContainer(
            for: Exercise.self, Routine.self, Workout.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
        context = container.mainContext
    }

    @Test func soEntramAsSeriesFeitas() throws {
        let supino = Exercise(name: "Supino, plano", muscleGroup: "Peito", equipment: "Barra")
        let treino = Workout(startedAt: Date(timeIntervalSince1970: 0), routineName: "Push")
        context.insert(supino)
        context.insert(treino)
        for (i, (peso, feita)) in [(62.5, true), (65.0, false)].enumerated() {
            let serie = WorkoutSet(exerciseOrder: 0, order: i, weightKg: peso, reps: 10, exercise: supino)
            serie.isDone = feita
            context.insert(serie)
            serie.workout = treino
        }

        let linhas = ExportarCSV.texto([treino]).split(separator: "\n")
        #expect(linhas.count == 2)
        #expect(linhas[0] == Substring(ExportarCSV.cabecalho))
        // A vírgula do nome obriga a aspas; o peso leva ponto, não vírgula.
        #expect(linhas[1] == "1970-01-01T00:00:00Z,Push,\"Supino, plano\",1,62.5,10,0,nao")
    }

    @Test func aspasDentroDoTextoSaoDuplicadas() {
        #expect(ExportarCSV.campo("Press \"Arnold\"") == "\"Press \"\"Arnold\"\"\"")
        #expect(ExportarCSV.campo("Prancha") == "Prancha")
    }
}
