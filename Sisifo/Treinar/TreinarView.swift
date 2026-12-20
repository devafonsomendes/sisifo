import SwiftUI
import SwiftData

/// Separador "Treinar": a rotina de hoje, em grande, com os exercícios e um botão.
/// Por baixo, a semana, três números e os últimos treinos. Sem cartões: o ecrã é uma página.
struct TreinarView: View {
    /// Muda para o separador Histórico (o ContentView é que sabe dos separadores).
    var verHistorico: () -> Void = {}

    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<Workout> { $0.endedAt == nil }, sort: \Workout.startedAt, order: .reverse)
    private var abertos: [Workout]
    /// Só os últimos 400 treinos (anos de ginásio): chega para a semana, o mês, as
    /// semanas seguidas e a última vez de cada rotina, sem carregar o histórico todo.
    @Query(Self.recentes) private var terminados: [Workout]
    private static var recentes: FetchDescriptor<Workout> {
        var d = FetchDescriptor<Workout>(predicate: #Predicate { $0.endedAt != nil },
                                         sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
        d.fetchLimit = 400
        return d
    }
    @Query(sort: \Routine.name) private var rotinas: [Routine]

    @AppStorage(Preferencias.unidade) private var unidade = UnidadePeso.kg
    @AppStorage(Preferencias.pedidoComecar) private var pedidoComecar = false
    @Environment(\.scenePhase) private var fase
    /// Tamanho do título grande. @ScaledMetric faz-o crescer com o Dynamic Type.
    @ScaledMetric(relativeTo: .largeTitle) private var tamanhoTitulo: CGFloat = 52

    /// NavigationPath e não [Workout]: daqui abrem-se dois ecrãs diferentes
    /// (o treino a decorrer e o detalhe de um treino antigo).
    @State private var caminho = NavigationPath()
    @State private var erro: String?
    @State private var aConfigurar = false

    var body: some View {
        NavigationStack(path: $caminho) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if let aberto = abertos.first {
                        cabecalho(rotulo: "A decorrer", titulo: aberto.title, linha: decorrer(aberto))
                        Button("Continuar treino") { caminho = NavigationPath([aberto]) }
                            .buttonStyle(.principal)
                    } else if let rotina = proxima {
                        cabecalho(rotulo: hoje, titulo: rotina.name, linha: resumo(rotina))
                        ListaExercicios(rotina: rotina, unidade: unidade)
                        Button("Começar treino") { iniciar(rotina) }
                            .buttonStyle(.principal)
                        Button("Começar treino vazio") { iniciar(nil) }
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    } else {
                        cabecalho(
                            rotulo: hoje, titulo: "Primeira pedra",
                            linha: "Cria uma rotina no separador Rotinas, ou começa já."
                        )
                        Button("Começar treino vazio") { iniciar(nil) }
                            .buttonStyle(.principal)
                    }
                    Semana(dias: diasTreinados)
                    numeros
                    if !terminados.isEmpty { ultimos }
                    if abertos.isEmpty && !outras.isEmpty { listaOutras }
                }
                .padding(.horizontal, Tema.margem)
                .padding(.bottom, 32)
            }
            .fundoSobrio()
            .navigationTitle("Treinar")
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Workout.self) { treino in
                TreinoAtivoView(treino: treino) { erro = $0.localizedDescription }
            }
            .navigationDestination(for: TreinoAntigo.self) { DetalheTreinoView(treino: $0.treino) }
            .sheet(isPresented: $aConfigurar) { DefinicoesView() }
            // Pedido do atalho "Começar treino" (Siri, Spotlight, botão de Ação).
            .onChange(of: pedidoComecar, initial: true) { _, pedido in if pedido { atenderPedido() } }
            .onChange(of: fase) { _, f in if f == .active && pedidoComecar { atenderPedido() } }
            .alertaErro($erro)
        }
    }

    // MARK: Partes

    private func cabecalho(rotulo: String, titulo: String, linha: String) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(rotulo).rotulo()
                Text(titulo)
                    .font(.system(size: tamanhoTitulo, weight: .heavy))
                    .tracking(-1.5)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .accessibilityAddTraits(.isHeader)
                Text(linha).font(.subheadline).foregroundStyle(Tema.texto2)
            }
            Spacer(minLength: 12)
            definicoes
        }
        .padding(.top, 12)
    }

    /// As definições abrem numa folha; o botão é de vidro, como os da barra de navegação.
    private var definicoes: some View {
        Button { aConfigurar = true } label: {
            Image(systemName: "gearshape")
                .font(.body.weight(.medium))
                .foregroundStyle(.primary)
                .frame(width: 44, height: 44)
                .vidroCapsula()
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityLabel("Definições")
    }

    private var numeros: some View {
        HStack(alignment: .top, spacing: 0) {
            Numero(valor: "\(treinosMes)", unidade: "", legenda: treinosMes == 1 ? "treino este mês" : "treinos este mês")
            Rectangle().fill(Tema.linha).frame(width: 1).padding(.horizontal, 12)
            Numero(valor: volumeMes.valor, unidade: volumeMes.unidade, legenda: "volume este mês")
            Rectangle().fill(Tema.linha).frame(width: 1).padding(.horizontal, 12)
            Numero(valor: "\(semanasSeguidas)", unidade: "sem.", legenda: "seguidas a treinar")
        }
        .fixedSize(horizontal: false, vertical: true)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.top, 14)
        .overlay(alignment: .top) { Rectangle().fill(Tema.linha).frame(height: 1) }
    }

    /// Os três treinos mais recentes; um toque abre o detalhe, como no Histórico.
    private var ultimos: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Últimos treinos").rotulo()
                Spacer()
                Button("Ver tudo", action: verHistorico)
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
            }
            .padding(.top, 4)
            ForEach(terminados.prefix(3)) { treino in
                NavigationLink(value: TreinoAntigo(treino: treino)) {
                    HStack {
                        LinhaTreino(treino: treino, unidade: unidade)
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Tema.texto2)
                    }
                    .padding(.vertical, 10)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Rectangle().fill(Tema.linha).frame(height: 1)
            }
        }
        .overlay(alignment: .top) { Rectangle().fill(Tema.linha).frame(height: 1) }
    }

    private var listaOutras: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Outras rotinas").rotulo().padding(.top, 14)
            ForEach(outras) { rotina in
                Button { iniciar(rotina) } label: {
                    RotinaLinha(rotina: rotina)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(rotina.sortedItems.isEmpty)
                Rectangle().fill(Tema.linha).frame(height: 1)
            }
        }
        .overlay(alignment: .top) { Rectangle().fill(Tema.linha).frame(height: 1) }
    }

    // MARK: Contas

    private var hoje: String {
        Date.now.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)) + " · hoje"
    }

    /// A rotina feita há mais tempo (ou nunca feita) que tenha exercícios.
    private var proxima: Routine? {
        rotinas
            .filter { !$0.sortedItems.isEmpty }
            .min { (ultimaVez($0) ?? .distantPast) < (ultimaVez($1) ?? .distantPast) }
    }

    private var outras: [Routine] {
        rotinas.filter { $0.persistentModelID != proxima?.persistentModelID }
    }

    /// Pelo uuid da rotina: mudar-lhe o nome já não a "esquece".
    private func ultimaVez(_ rotina: Routine) -> Date? {
        guard let id = rotina.uuid else { return nil }
        return terminados.first { $0.routineID == id }?.startedAt
    }

    private func resumo(_ rotina: Routine) -> String {
        var partes: [String] = []
        if let data = ultimaVez(rotina) {
            partes.append("Última vez " + data.formatted(.relative(presentation: .named)))
        }
        let n = rotina.sortedItems.count
        partes.append(n == 1 ? "1 exercício" : "\(n) exercícios")
        return partes.joined(separator: " · ")
    }

    private func decorrer(_ treino: Workout) -> String {
        "\(treino.doneSets.count) de \(treino.allSets.count) séries feitas"
    }

    private var diasTreinados: [(dia: Date, treinou: Bool)] {
        let cal = Calendar.current
        guard let semana = cal.dateInterval(of: .weekOfYear, for: .now) else { return [] }
        let feitos = Set(terminados.map { cal.startOfDay(for: $0.startedAt) })
        return (0..<7).compactMap { i in
            cal.date(byAdding: .day, value: i, to: semana.start).map { ($0, feitos.contains($0)) }
        }
    }

    /// Semanas seguidas, a contar desta (ou da passada, se esta ainda não tem treino).
    private var semanasSeguidas: Int {
        let cal = Calendar.current
        let semanas = Set(terminados.compactMap { cal.dateInterval(of: .weekOfYear, for: $0.startedAt)?.start })
        guard var atual = cal.dateInterval(of: .weekOfYear, for: .now)?.start else { return 0 }
        if !semanas.contains(atual) {
            atual = cal.date(byAdding: .weekOfYear, value: -1, to: atual) ?? atual
        }
        var conta = 0
        while semanas.contains(atual) {
            conta += 1
            guard let antes = cal.date(byAdding: .weekOfYear, value: -1, to: atual) else { break }
            atual = antes
        }
        return conta
    }

    private var treinosMes: Int {
        terminados.filter { Calendar.current.isDate($0.startedAt, equalTo: .now, toGranularity: .month) }.count
    }

    /// Em kg, passa a toneladas a partir de 10 000, para o número caber.
    private var volumeMes: (valor: String, unidade: String) {
        let cal = Calendar.current
        let kg = terminados
            .filter { cal.isDate($0.startedAt, equalTo: .now, toGranularity: .month) }
            .reduce(0) { $0 + $1.volumeKg }
        if unidade == .kg && kg >= 10_000 {
            return ((kg / 1000).formatted(.number.precision(.fractionLength(1))), "t")
        }
        return (unidade.deKg(kg).formatted(.number.precision(.fractionLength(0))), unidade.rawValue)
    }

    private func atenderPedido() {
        pedidoComecar = false
        if let aberto = abertos.first {
            caminho = NavigationPath([aberto])
        } else {
            iniciar(proxima)
        }
    }

    private func iniciar(_ rotina: Routine?) {
        do {
            caminho = NavigationPath([try GestorTreino(context: context).iniciar(rotina: rotina)])
        } catch {
            erro = error.localizedDescription
        }
    }
}

// MARK: - Peças

/// Embrulha um treino terminado para a navegação o distinguir do treino a decorrer:
/// os dois são Workout, e cada tipo só pode ter um destino.
private struct TreinoAntigo: Hashable {
    let treino: Workout
}

/// Os exercícios da rotina de hoje: pictograma, nome e o alvo à direita.
private struct ListaExercicios: View {
    let rotina: Routine
    let unidade: UnidadePeso
    private let maximo = 4

    var body: some View {
        let itens = rotina.sortedItems
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(itens.prefix(maximo).enumerated()), id: \.element.id) { i, item in
                if i > 0 { Rectangle().fill(Tema.linha).frame(height: 1).padding(.leading, 62) }
                HStack(spacing: 14) {
                    Pictograma(exercicio: item.exercise)
                    Text(item.exercise?.name ?? "Exercício apagado")
                        .font(.body.weight(.semibold))
                        .lineLimit(2)
                    Spacer(minLength: 8)
                    Text(alvo(item))
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(Tema.texto2)
                }
                .padding(.vertical, 8)
            }
            if itens.count > maximo {
                Text(itens.count - maximo == 1 ? "+ 1 exercício" : "+ \(itens.count - maximo) exercícios")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
                    .padding(.leading, 62)
                    .padding(.top, 6)
            }
        }
    }

    private func alvo(_ item: RoutineItem) -> String {
        item.exercise?.kind == .time
            ? "\(item.targetSets) × \(item.targetSeconds) s"
            : "\(item.targetSets) × \(item.targetReps)"
    }
}

/// Os sete dias da semana: número do dia, ponto por baixo se treinaste, aro se é hoje.
private struct Semana: View {
    let dias: [(dia: Date, treinou: Bool)]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Esta semana").rotulo()
                Spacer()
                Text(resumo)
                    .font(.footnote)
                    .foregroundStyle(Tema.texto2)
            }
            HStack(spacing: 0) {
                ForEach(dias, id: \.dia) { d in
                    let ehHoje = Calendar.current.isDateInToday(d.dia)
                    VStack(spacing: 4) {
                        Text(d.dia.formatted(.dateTime.weekday(.narrow)))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Tema.texto2)
                        Text(d.dia.formatted(.dateTime.day()))
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(d.treinou || ehHoje ? Color.primary : Tema.texto2)
                            .frame(width: 34, height: 34)
                            .overlay {
                                if ehHoje { Circle().strokeBorder(Color.primary, lineWidth: 1.5) }
                            }
                        Circle()
                            .fill(d.treinou ? Color.accentColor : .clear)
                            .frame(width: 6, height: 6)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            // Sete colunas: com texto maior, os dias apareciam como "…".
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
        .padding(.top, 14)
        .overlay(alignment: .top) { Rectangle().fill(Tema.linha).frame(height: 1) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Esta semana: \(resumo)")
    }

    private var feitos: Int { dias.filter(\.treinou).count }
    /// Conta dias, não treinos: dois treinos no mesmo dia são um ponto só.
    private var resumo: String { feitos == 1 ? "1 dia de treino" : "\(feitos) dias de treino" }
}

/// Um número grande com unidade pequena e legenda por baixo.
private struct Numero: View {
    let valor: String
    let unidade: String
    let legenda: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(valor).font(.title2.weight(.bold).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(unidade).font(.subheadline.weight(.semibold)).foregroundStyle(Tema.texto2)
            }
            Text(legenda).font(.caption).foregroundStyle(Tema.texto2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
