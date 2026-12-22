import Foundation
import SwiftData
import Testing
@testable import Sisifo

/// Testes das melhorias da v0.4: progressão, aquecimento, mexer em exercícios
/// durante o treino, migração dos dados antigos e cópia de segurança.
@MainActor
struct MelhoriasTests {
    private let container: ModelContainer
    private let context: ModelContext
    private let supino = Exercise(name: "Supino", muscleGroup: "Peito", equipment: "Barra")
    private let remada = Exercise(name: "Remada", muscleGroup: "Costas", equipment: "Barra")

    init() throws {
        container = try ModelContainer(
            for: Exercise.self, Routine.self, Workout.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
        context = container.mainContext
        context.insert(supino)
        context.insert(remada)
    }

    private func gestor(sobe: Bool = false) -> GestorTreino {
        GestorTreino(context: context, progressao: sobe ? Progressao(ativa: true, incrementoKg: 2.5) : .desligada)
    }

    private func rotina(_ exercicios: [Exercise], nome: String = "Push") -> Routine {
        let r = Routine(name: nome)
        context.insert(r)
        for (i, e) in exercicios.enumerated() {
            let item = RoutineItem(order: i, targetSets: 2, targetReps: 8, exercise: e)
            context.insert(item)
            item.routine = r
        }
        return r
    }

    /// Faz um treino com estes pesos e repetições em todas as séries e termina-o.
    private func fazer(_ r: Routine, peso: Double, reps: Int, diasAtras: Double = 1) throws {
        let t = try gestor().iniciar(rotina: r)
        t.startedAt = .now.addingTimeInterval(-86_400 * diasAtras)
        for g in t.groups {
            for s in g.sets {
                s.weightKg = peso
                s.reps = reps
                _ = try gestor().alternar(s, em: g)
            }
        }
        try gestor().terminar(t)
    }

    // MARK: Treino mais rápido

    @Test func pesoPassaAsSeriesSeguintesPorFazer() throws {
        let r = rotina([supino, remada])
        try fazer(r, peso: 60, reps: 8)
        let t = try gestor().iniciar(rotina: r)
        try gestor().adicionarSerie(a: t.groups[0], em: t)
        try gestor().adicionarSerie(a: t.groups[0], em: t)
        let s = t.groups[0].sets // 60, 60, 60, 60
        s[0].isWarmup = true
        s[3].weightKg = 70 // diferente de propósito
        s[1].weightKg = 65
        try gestor().propagarPeso(de: s[1], antes: 60, em: t)
        #expect(t.groups[0].sets.map(\.weightKg) == [60, 65, 65, 70])
        #expect(t.groups[1].sets.map(\.weightKg) == [60, 60])
    }

    @Test func pesoNaoMudaSeriesFeitasNemVemDoAquecimento() throws {
        let r = rotina([supino])
        try fazer(r, peso: 60, reps: 8)
        let t = try gestor().iniciar(rotina: r)
        let s = t.groups[0].sets
        _ = try gestor().alternar(s[1], em: t.groups[0])
        s[0].weightKg = 65
        try gestor().propagarPeso(de: s[0], antes: 60, em: t)
        #expect(s[1].weightKg == 60)
        s[1].isDone = false
        s[0].isWarmup = true
        try gestor().propagarPeso(de: s[0], antes: 60, em: t)
        #expect(s[1].weightKg == 60)
    }

    @Test func recentesSemRepetidosDoMaisNovoParaOMaisAntigo() throws {
        try fazer(rotina([supino]), peso: 60, reps: 8, diasAtras: 5)
        try fazer(rotina([supino]), peso: 60, reps: 8, diasAtras: 3)
        try fazer(rotina([remada]), peso: 50, reps: 8, diasAtras: 1)
        #expect(try GestorTreino.recentes(em: context).map(\.name) == ["Remada", "Supino"])
    }

    // MARK: Bugs encontrados a 22 de dezembro

    /// Uma série de três no topo não chega: as por marcar são apagadas ao terminar.
    @Test func naoSobeSeNaoFizeramAsSeriesTodas() throws {
        let r = rotina([supino])
        let t = try gestor().iniciar(rotina: r)
        let s = t.groups[0].sets[0]
        s.weightKg = 60
        _ = try gestor().alternar(s, em: t.groups[0])
        try gestor().terminar(t)
        let hoje = try gestor(sobe: true).iniciar(rotina: r)
        #expect(hoje.groups[0].sets.map(\.weightKg) == [60, 60])
    }

    @Test func naoSobePorCausaDeOutraRotinaNemDeOutroIntervalo() throws {
        let leve = rotina([supino], nome: "Leve")
        try fazer(leve, peso: 60, reps: 8)
        let pesada = rotina([supino], nome: "Pesada")
        pesada.sortedItems[0].targetReps = 3
        pesada.sortedItems[0].targetRepsMax = 5
        let hoje = try gestor(sobe: true).iniciar(rotina: pesada)
        #expect(hoje.groups[0].sets.map(\.weightKg) == [60, 60])
        try gestor().descartar(hoje)

        leve.sortedItems[0].targetReps = 3
        leve.sortedItems[0].targetRepsMax = 5
        let mudada = try gestor(sobe: true).iniciar(rotina: leve)
        #expect(mudada.groups[0].sets.map(\.weightKg) == [60, 60])
    }

    @Test func cadaRotinaLembraOSeuPeso() throws {
        let leve = rotina([supino], nome: "Leve"), pesada = rotina([supino], nome: "Pesada")
        try fazer(leve, peso: 50, reps: 7, diasAtras: 3)
        try fazer(pesada, peso: 80, reps: 7, diasAtras: 1)
        #expect(try gestor().iniciar(rotina: leve).groups[0].sets.map(\.weightKg) == [50, 50])
    }

    @Test func oMesmoExercicioDuasVezesNaoMisturaOsPesos() throws {
        let r = rotina([supino, supino])
        let t = try gestor().iniciar(rotina: r)
        for (g, peso) in zip(t.groups, [80.0, 50.0]) {
            for s in g.sets {
                s.weightKg = peso
                s.reps = 6
                _ = try gestor().alternar(s, em: g)
            }
        }
        try gestor().terminar(t)
        let hoje = try gestor().iniciar(rotina: r)
        #expect(hoje.groups.map { $0.sets.map(\.weightKg) } == [[80, 80], [50, 50]])
    }

    @Test func trocarNaoPerdeAsSeriesFeitas() throws {
        let t = try gestor().iniciar(rotina: rotina([supino, remada]))
        t.groups[0].sets[0].weightKg = 60
        _ = try gestor().alternar(t.groups[0].sets[0], em: t.groups[0])
        let novo = Exercise(name: "Flexões", muscleGroup: "Peito", equipment: "Peso do corpo")
        context.insert(novo)
        try gestor().trocar(t.groups[0], por: novo, em: t)
        #expect(t.groups.map(\.name) == ["Supino", "Flexões", "Remada"])
        #expect(t.groups.map(\.sets.count) == [1, 1, 2])
        #expect(t.doneSets.map(\.weightKg) == [60])
    }

    @Test func trocarTempoPorRepeticoesNaoDeixaZeros() throws {
        let prancha = Exercise(name: "Prancha", muscleGroup: "Core", equipment: "Peso do corpo", kind: .time)
        context.insert(prancha)
        let t = try gestor().iniciar(rotina: rotina([prancha]))
        try gestor().trocar(t.groups[0], por: supino, em: t)
        #expect(t.groups[0].sets.allSatisfy { $0.reps == 10 && $0.durationSeconds == 0 })
        try gestor().trocar(t.groups[0], por: prancha, em: t)
        #expect(t.groups[0].sets.allSatisfy { $0.reps == 0 && $0.durationSeconds == 30 })
    }

    @Test func apagarExercicioTiraODasRotinas() throws {
        let r = rotina([supino, remada])
        try gestor().apagar(supino)
        #expect(r.sortedItems.map { $0.exercise?.name } == ["Remada"])
    }

    @Test func mudarOInicioMantemADuracao() {
        let t = Workout(startedAt: .now.addingTimeInterval(-7200))
        t.endedAt = t.startedAt.addingTimeInterval(3600)
        let novo = t.startedAt.addingTimeInterval(-86_400)
        t.mudarInicio(para: novo)
        #expect(t.startedAt == novo)
        #expect(t.endedAt == novo.addingTimeInterval(3600))
        #expect(t.inicioMaximo <= Date.now.addingTimeInterval(-3599))
    }

    // MARK: Progressão

    @Test func sobeOPesoQuandoChegouAoAlvo() throws {
        let r = rotina([supino])
        try fazer(r, peso: 60, reps: 8)
        let hoje = try gestor(sobe: true).iniciar(rotina: r)
        #expect(hoje.groups[0].sets.map(\.weightKg) == [62.5, 62.5])
        #expect(hoje.groups[0].sets.allSatisfy { $0.progressionKg == 2.5 })
    }

    @Test func naoSobeSeFalhouRepeticoes() throws {
        let r = rotina([supino])
        try fazer(r, peso: 60, reps: 7)
        let hoje = try gestor(sobe: true).iniciar(rotina: r)
        #expect(hoje.groups[0].sets.map(\.weightKg) == [60, 60])
        #expect(hoje.groups[0].sets.map(\.reps) == [7, 7])
    }

    // MARK: Aquecimento

    @Test func aquecimentoNaoContaNemPreenche() throws {
        let r = rotina([supino])
        let t = try gestor().iniciar(rotina: r)
        let g = t.groups[0]
        g.sets[0].weightKg = 20; g.sets[0].reps = 10
        try gestor().alternarAquecimento(g.sets[0])
        g.sets[1].weightKg = 60; g.sets[1].reps = 8
        _ = try gestor().alternar(g.sets[0], em: g)
        _ = try gestor().alternar(g.sets[1], em: g)
        try gestor().terminar(t)
        #expect(t.volumeKg == 480)
        #expect(TreinoAtivoView.numeros(t.groups[0].sets) == ["A", "1"])

        let seguinte = try gestor().iniciar(rotina: r)
        #expect(seguinte.groups[0].sets.map(\.weightKg) == [60, 60])
    }

    // MARK: Exercícios durante o treino

    @Test func moverTrocarERemover() throws {
        let t = try gestor().iniciar(rotina: rotina([supino, remada]))
        try gestor().mover(t.groups[0], por: 1, em: t)
        #expect(t.groups.map(\.name) == ["Remada", "Supino"])
        let pernas = Exercise(name: "Agachamento", muscleGroup: "Pernas", equipment: "Barra")
        context.insert(pernas)
        try gestor().trocar(t.groups[0], por: pernas, em: t)
        #expect(t.groups.map(\.name) == ["Agachamento", "Supino"])
        #expect(t.groups[0].sets.count == 2)
        try gestor().remover(t.groups[1])
        #expect(t.groups.map(\.name) == ["Agachamento"])
    }

    @Test func adicionarSerieGuardaLogo() throws {
        let t = try gestor().iniciar(rotina: rotina([supino]))
        try gestor().adicionarSerie(a: t.groups[0], em: t)
        #expect(!context.hasChanges)
        #expect(t.groups[0].sets.count == 3)
    }

    // MARK: Dados antigos e nomes

    @Test func migracaoLigaTreinosAntigosARotinaPeloNome() throws {
        let r = rotina([supino])
        r.uuid = nil
        let antigo = Workout(routineName: "Push")
        antigo.uuid = nil
        antigo.endedAt = .now
        context.insert(antigo)
        try context.save()

        try Manutencao.preencher(em: context)
        #expect(r.uuid != nil)
        #expect(antigo.uuid != nil)
        #expect(antigo.routineID == r.uuid)
        // Idempotente: correr outra vez não muda nada.
        let id = r.uuid
        try Manutencao.preencher(em: context)
        #expect(r.uuid == id)
    }

    @Test func mudarONomeDaRotinaNaoPerdeALigacao() throws {
        let r = rotina([supino])
        let t = try gestor().iniciar(rotina: r)
        r.name = "Peito e tríceps"
        #expect(t.routineID == r.uuid)
    }

    @Test func apagarExercicioMantemONomeNoHistorico() throws {
        let meu = Exercise(name: "Supino no banco do vizinho", muscleGroup: "Peito", equipment: "Barra", isCustom: true)
        context.insert(meu)
        let t = try gestor().iniciar()
        try gestor().adicionar(meu, a: t, series: 1)
        _ = try gestor().alternar(t.groups[0].sets[0], em: t.groups[0])
        try gestor().terminar(t)
        context.delete(meu)
        try context.save()
        #expect(t.groups[0].exercise == nil)
        #expect(t.groups[0].name == "Supino no banco do vizinho")
    }

    // MARK: Cópia de segurança

    @Test func copiaDeSegurancaVaiEVoltaSemDuplicar() throws {
        let r = rotina([supino])
        try fazer(r, peso: 60, reps: 8, diasAtras: 2)
        try fazer(r, peso: 62.5, reps: 8)
        supino.notes = "banco no 4"
        let meu = Exercise(name: "Meu", muscleGroup: "Core", equipment: "Peso do corpo", isCustom: true)
        context.insert(meu)
        try context.save()

        let dados = try CopiaSeguranca.json(CopiaSeguranca.criar(context))
        let ficheiro = try CopiaSeguranca.ler(dados)
        #expect(ficheiro.treinos.count == 2)

        // No mesmo iPhone, repor não acrescenta nada.
        #expect(try CopiaSeguranca.importar(ficheiro, em: context) == .init())

        // Num iPhone novo (base de dados vazia), entra tudo.
        // O container tem de ficar numa variável: se for libertado, o contexto deixa de funcionar.
        let outro = try ModelContainer(
            for: Exercise.self, Routine.self, Workout.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
        let novo = outro.mainContext
        let r2 = try CopiaSeguranca.importar(ficheiro, em: novo)
        #expect(r2.treinos == 2 && r2.rotinas == 1 && r2.exercicios == 1)
        let treinos = try novo.fetch(FetchDescriptor<Workout>(sortBy: [SortDescriptor(\.startedAt)]))
        #expect(treinos.map(\.volumeKg) == [960, 1000])
        #expect(treinos[0].groups[0].name == "Supino")
    }

    // MARK: Contas

    @Test func umRMDeEpley() {
        #expect(Recordes.umRM(peso: 100, reps: 1) == 100)
        #expect(abs((Recordes.umRM(peso: 100, reps: 10) ?? 0) - 133.33) < 0.01)
        #expect(Recordes.umRM(peso: 100, reps: 20) == nil)
        #expect(Recordes.umRM(peso: 0, reps: 5) == nil)
    }

    @Test func resumoEEvolucao() {
        let d1 = Date(timeIntervalSince1970: 0), d2 = Date(timeIntervalSince1970: 86_400)
        let series = [
            Recordes.Serie(data: d1, pesoKg: 60, reps: 8, segundos: 0),
            Recordes.Serie(data: d2, pesoKg: 70, reps: 3, segundos: 0),
            Recordes.Serie(data: d2, pesoKg: 62.5, reps: 8, segundos: 0),
        ]
        let r = Recordes.resumo(series)
        #expect(r.pesoMaximo?.pesoKg == 70)
        #expect(r.melhorVolume?.pesoKg == 62.5)
        #expect(r.treinos == 2)
        #expect(Recordes.evolucao(series).map(\.data) == [d1, d2])
    }

    @Test func calculadoraDeDiscos() {
        #expect(Discos.calcular(total: 100, barra: 20).porLado == [25, 15])
        #expect(Discos.calcular(total: 62.5, barra: 20).porLado == [20, 1.25])
        #expect(Discos.calcular(total: 20, barra: 20).porLado.isEmpty)
        let r = Discos.calcular(total: 61, barra: 20)
        #expect(!r.exato && r.total == 60)
    }
}
