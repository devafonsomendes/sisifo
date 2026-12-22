import Foundation
import SwiftData
import Testing
import UIKit
@testable import Sisifo

/// Testes ao catálogo de exercícios e ao seed loader.
@MainActor
struct ExerciciosIniciaisTests {
    private let container: ModelContainer
    private let context: ModelContext

    init() throws {
        container = try ModelContainer(
            for: Exercise.self, Routine.self, Workout.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
        context = container.mainContext
    }

    private func todos() throws -> [Exercise] {
        try context.fetch(FetchDescriptor<Exercise>())
    }

    @Test func oJSONEValido() throws {
        let items = try ExerciciosIniciais.lerCatalogo()
        #expect(items.count >= 150)
        #expect(Set(items.compactMap(\.id)).count == items.count, "ids repetidos ou em falta")
        #expect(Set(items.map(\.name)).count == items.count, "nomes repetidos")
        for item in items {
            #expect(Catalogo.musculos.contains(item.muscleGroup), "\(item.name)")
            #expect(Catalogo.equipamentos.contains(item.equipment), "\(item.name)")
            #expect(item.kind != nil, "\(item.name)")
            #expect(item.nameEn?.isEmpty == false, "\(item.name)")
            for sec in item.secondaryMuscles ?? [] {
                #expect(Catalogo.musculos.contains(sec) && sec != item.muscleGroup, "\(item.name)")
            }
        }
    }

    /// O pictograma liga-se ao exercício pelo nome da imagem: um id mal escrito só se via no ecrã.
    @Test func todosOsExerciciosTemPictograma() throws {
        for id in try ExerciciosIniciais.lerCatalogo().compactMap(\.id) {
            #expect(UIImage(named: id) != nil, "\(id)")
        }
    }

    /// Os nomes que se dizem no ginásio também têm de encontrar o exercício.
    @Test func pesquisaPorSinonimos() throws {
        try ExerciciosIniciais.carregarSeNecessario(em: context)
        let ids = { (texto: String) in Set(try self.todos().filter { Sinonimos.corresponde($0, a: texto) }.map(\.seedID)) }
        #expect(try ids("fly na máquina").contains("peck-deck"))
        #expect(try ids("fly na polia").isSuperset(of: ["crossover-cabo", "fly-polia-media"]))
        #expect(try ids("t-bar").isSuperset(of: ["remada-t", "remada-t-apoiada"]))
        #expect(try ids("supino").contains("supino-plano-barra"))
    }

    @Test func pesquisaPalavraAPalavra() throws {
        try ExerciciosIniciais.carregarSeNecessario(em: context)
        let nomes = { (texto: String) in try self.todos().filter { Sinonimos.corresponde($0, a: texto) }.map(\.name) }
        #expect(try nomes("supino halteres").contains("Supino inclinado com halteres"))
        #expect(try nomes("remada barra").contains("Remada com barra"))
        #expect(try !nomes("supino halteres").contains("Supino plano com barra"))
        #expect(try nomes("supino xyz").isEmpty)
    }

    /// Procurar pelo músculo, com ou sem acento, também encontra (a queixa do "bíceps").
    @Test func pesquisaPorMusculo() throws {
        try ExerciciosIniciais.carregarSeNecessario(em: context)
        let ids = { (texto: String) in Set(try self.todos().filter { Sinonimos.corresponde($0, a: texto) }.map(\.seedID)) }
        for texto in ["bíceps", "biceps", "Bicep", "braços"] {
            #expect(try ids(texto).isSuperset(of: ["curl-barra", "curl-martelo", "curl-cabo"]), "\(texto)")
        }
        #expect(try ids("triceps").contains("triceps-corda"))
        #expect(try !ids("bíceps").contains("supino-plano-barra"))
    }

    @Test func carregarDuasVezesNaoDuplica() throws {
        let total = try ExerciciosIniciais.lerCatalogo().count
        try ExerciciosIniciais.carregarSeNecessario(em: context)
        try ExerciciosIniciais.carregarSeNecessario(em: context)
        let exercicios = try todos()
        #expect(exercicios.count == total)
        #expect(exercicios.allSatisfy { !$0.seedID.isEmpty })
    }

    /// Uma app já instalada, com exercícios da versão antiga (sem seedID) e
    /// treinos ligados a eles. Não podem aparecer em duplicado nem perder o histórico.
    @Test func atualizaAVersaoAntigaSemDuplicar() throws {
        let antigo = Exercise(name: "Supino plano com barra", muscleGroup: "Peito", equipment: "Barra")
        context.insert(antigo)
        let treino = Workout(routineName: "Push")
        context.insert(treino)
        let serie = WorkoutSet(exerciseOrder: 0, order: 0, weightKg: 80, reps: 5, exercise: antigo)
        context.insert(serie)
        serie.workout = treino
        try context.save()

        try ExerciciosIniciais.carregarSeNecessario(em: context)

        let supinos = try todos().filter { $0.name == "Supino plano com barra" }
        #expect(supinos.count == 1)
        #expect(supinos.first === antigo)
        #expect(antigo.seedID == "supino-plano-barra")
        #expect(antigo.nameEn == "Barbell Bench Press")
        #expect(antigo.secondaryMuscles == ["Tríceps", "Ombros"])
        #expect(serie.exercise === antigo)
    }

    @Test func naoMexeNosPersonalizados() throws {
        // Um exercício teu com o mesmo nome de um do catálogo fica intacto,
        // e o do catálogo é inserido à parte.
        let meu = Exercise(name: "Prancha", muscleGroup: "Core", equipment: "Outro", isCustom: true)
        context.insert(meu)
        try ExerciciosIniciais.carregarSeNecessario(em: context)
        #expect(meu.seedID.isEmpty)
        #expect(meu.kind == .weightReps)
        let prancha = try todos().first { $0.seedID == "prancha" }
        #expect(prancha?.kind == .time)
    }

    @Test func naoSobrescreveOQueJaFoiPreenchido() throws {
        let item = ExerciciosIniciais.Item(
            id: "x", name: "X", nameEn: "X en", muscleGroup: "Peito",
            secondaryMuscles: ["Ombros"], equipment: "Barra", kind: .time, aliases: nil
        )
        try ExerciciosIniciais.sincronizar([item], em: context)
        let x = try #require(try todos().first)
        x.kind = .weightReps
        x.nameEn = "Editado"
        try ExerciciosIniciais.sincronizar([item], em: context)
        #expect(x.kind == .weightReps)
        #expect(x.nameEn == "Editado")
    }

    @Test func musculosSecundariosIdaEVolta() {
        let ex = Exercise(name: "A", muscleGroup: "Peito", equipment: "Barra")
        #expect(ex.secondaryMuscles == [])
        ex.secondaryMuscles = ["Tríceps", "Ombros"]
        #expect(ex.secondaryMusclesRaw == "Tríceps,Ombros")
        #expect(ex.secondaryMuscles == ["Tríceps", "Ombros"])
    }
}
