import Foundation
import SwiftData
import Testing
@testable import Sisifo

/// Testes dos bugs encontrados na revisão da v0.5 e do intervalo de repetições.
@MainActor
struct RevisaoTests {
    private let container: ModelContainer
    private let context: ModelContext
    private let supino = Exercise(name: "Supino", muscleGroup: "Peito", equipment: "Barra")

    init() throws {
        container = try ModelContainer(
            for: Exercise.self, Routine.self, Workout.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
        context = container.mainContext
        context.insert(supino)
    }

    private func gestor(sobe: Bool = true) -> GestorTreino {
        GestorTreino(context: context, progressao: sobe ? Progressao(ativa: true, incrementoKg: 2.5) : .desligada)
    }

    /// Rotina com um exercício: 2 séries de 8–12.
    private func rotina(nome: String = "Upper", aquecimento: Int = 0) -> Routine {
        let r = Routine(name: nome)
        context.insert(r)
        let item = RoutineItem(order: 0, targetSets: 2, targetReps: 8, targetRepsMax: 12, exercise: supino)
        item.warmupSets = aquecimento
        context.insert(item)
        item.routine = r
        return r
    }

    /// Faz as séries de trabalho com este peso e repetições e termina o treino.
    private func fazer(_ r: Routine, peso: Double, reps: [Int]) throws {
        let t = try gestor(sobe: false).iniciar(rotina: r)
        t.startedAt = .now.addingTimeInterval(-86_400)
        let g = t.groups[0]
        for (s, n) in zip(g.sets.filter { !$0.isWarmup }, reps) {
            s.weightKg = peso
            s.reps = n
            _ = try gestor().alternar(s, em: g)
        }
        try gestor().terminar(t)
    }

    // MARK: Escolher a rotina no ecrã inicial

    /// Bug: com várias rotinas e nenhum treino, só dava para começar uma.
    /// A sugestão tem de ser estável (por ordem alfabética) e a que fizeste
    /// há mais tempo tem de vir primeiro.
    @Test func sugereARotinaFeitaHaMaisTempo() {
        let a = Routine(name: "Upper"), b = Routine(name: "Lower")
        #expect(TreinarView.sugerir([a, b], ultimaVez: { _ in nil }) === b)
        let ontem = Date.now.addingTimeInterval(-86_400)
        #expect(TreinarView.sugerir([a, b], ultimaVez: { $0 === b ? .now : ontem }) === a)
        #expect(TreinarView.sugerir([], ultimaVez: { _ in nil }) == nil)
    }

    // MARK: Intervalo de repetições

    @Test func soSobeQuandoChegaAoTopoDoIntervalo() throws {
        let r = rotina()
        try fazer(r, peso: 60, reps: [12, 12])
        let hoje = try gestor().iniciar(rotina: r)
        let series = hoje.groups[0].sets
        #expect(series.map(\.weightKg) == [62.5, 62.5])
        // Com mais peso, voltas ao fundo do intervalo.
        #expect(series.map(\.reps) == [8, 8])
        #expect(series.allSatisfy { $0.targetReps == 8 && $0.targetRepsMax == 12 })
    }

    @Test func dentroDoIntervaloMantemOPeso() throws {
        let r = rotina()
        try fazer(r, peso: 60, reps: [12, 10])
        let hoje = try gestor().iniciar(rotina: r)
        #expect(hoje.groups[0].sets.map(\.weightKg) == [60, 60])
        #expect(hoje.groups[0].sets.allSatisfy { $0.progressionKg == 0 })
    }

    @Test func faixaEscreveIntervaloOuNumero() {
        #expect(Faixa.texto(8, 12) == "8–12")
        #expect(Faixa.texto(10, 10) == "10")
        #expect(RoutineItem(order: 0, targetReps: 5, exercise: supino).faixa == "5")
    }

    // MARK: Aquecimento da rotina

    @Test func criaAsSeriesDeAquecimentoPrimeiro() throws {
        let r = rotina(aquecimento: 2)
        try fazer(r, peso: 60, reps: [10, 10])
        let hoje = try gestor().iniciar(rotina: r)
        let series = hoje.groups[0].sets
        #expect(series.map(\.isWarmup) == [true, true, false, false])
        // Aquecimento a metade do peso de trabalho, arredondado a 2,5 kg.
        #expect(series.prefix(2).allSatisfy { $0.weightKg == 30 })
        // O aquecimento não conta para o volume nem para as séries do treino.
        #expect(hoje.groups[0].workingSets.count == 2)
    }

    // MARK: Dados antigos e cópia de segurança

    @Test func migracaoPreencheOTopoDoIntervalo() throws {
        let r = rotina()
        let item = r.sortedItems[0]
        item.targetReps = 10
        item.targetRepsMax = 0   // como ficam as rotinas feitas antes da v0.5
        try Manutencao.preencher(em: context)
        #expect(item.targetRepsMax == 10)
        #expect(item.faixa == "10")
    }

    @Test func copiaLevaOIntervaloEOAquecimento() throws {
        _ = rotina(aquecimento: 1)
        try context.save()
        let ficheiro = try CopiaSeguranca.ler(CopiaSeguranca.json(CopiaSeguranca.criar(context)))

        let outro = try ModelContainer(
            for: Exercise.self, Routine.self, Workout.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
        let novo = outro.mainContext
        novo.insert(Exercise(name: "Supino", muscleGroup: "Peito", equipment: "Barra"))
        _ = try CopiaSeguranca.importar(ficheiro, em: novo)
        let item = try #require(try novo.fetch(FetchDescriptor<Routine>()).first?.sortedItems.first)
        #expect(item.targetReps == 8 && item.targetRepsMax == 12 && item.warmupSets == 1)
    }

    /// Bug: o botão "Fazer cópia de segurança" não abria nada. Agora a cópia é um
    /// documento gravado com o fileExporter; os bytes têm de chegar intactos.
    @Test func documentoDaCopiaGuardaOsBytes() throws {
        _ = rotina()
        let dados = try CopiaSeguranca.json(CopiaSeguranca.criar(context))
        let doc = CopiaDocumento(dados: dados)
        #expect(try CopiaSeguranca.ler(doc.dados).rotinas.count == 1)
        #expect(CopiaDocumento.nome.hasPrefix("sisifo-"))
    }
}
