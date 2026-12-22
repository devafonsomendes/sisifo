import SwiftUI
import SwiftData

/// Separador "Treinar": a rotina de hoje, em grande, com os exercícios e um botão.
/// Por baixo, a semana, três números e os últimos treinos. Sem cartões: o ecrã é uma página.
struct TreinarView: View {
    /// Muda para o separador Histórico (o ContentView é que sabe dos separadores).
    var verHistorico: () -> Void = {}
    /// Traz este separador para a frente, quando o pedido vem da Siri e estás noutro.
    var mostrarSeparador: () -> Void = {}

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
    /// O tamanho de letra escolhido nas Definições do iPhone.
    @Environment(\.dynamicTypeSize) private var tamanhoLetra

    /// NavigationPath e não [Workout]: daqui abrem-se dois ecrãs diferentes
    /// (o treino a decorrer e o detalhe de um treino antigo).
    @State private var caminho = NavigationPath()
    @State private var erro: String?
    @State private var aConfigurar = false
    /// A rotina que escolheste no menu do título. nil = a sugerida (a feita há mais tempo).
    @State private var escolhida: PersistentIdentifier?
    @State private var aDescartar: Workout?

    var body: some View {
        NavigationStack(path: $caminho) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    saudacaoTopo
                    cartaoHoje
                    grelha
                    if abertos.isEmpty && !outras.isEmpty { listaOutras }
                    // O logo, discreto, a fechar o ecrã.
                    Image("Logo").resizable().scaledToFit().frame(height: 16).opacity(0.35)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                        .accessibilityHidden(true)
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
            .onChange(of: fase) { _, f in
                if f == .active && pedidoComecar { atenderPedido() }
                AtividadeTreino.arrumar(emCurso: abertos.first)
                // Ao bloquear ou sair, o ecrã bloqueado fica com o peso e a ordem que
                // acabaste de mudar: é essa a série que o botão ✓ vai marcar.
                if f != .active, let treino = abertos.first {
                    Task { await AtividadeTreino.refrescar(treino, proxima: treino.textoSerieAtual(unidade)) }
                }
            }
            .onAppear { AtividadeTreino.arrumar(emCurso: abertos.first) }
            .alertaErro($erro)
            .confirmationDialog(
                "Descartar o treino?", isPresented: Binding(get: { aDescartar != nil }, set: { if !$0 { aDescartar = nil } }),
                titleVisibility: .visible, presenting: aDescartar
            ) { treino in
                Button("Descartar treino", role: .destructive) { descartar(treino) }
            } message: { treino in
                let feitas = treino.doneSets.count
                Text(feitas == 0
                     ? "Ainda não marcaste nenhuma série, por isso não perdes nada."
                     : "Perdes as \(feitas) séries que já marcaste.")
            }
        }
    }

    private func descartar(_ treino: Workout) {
        do {
            AvisoDescanso.cancelar()
            AtividadeTreino.terminar()
            try GestorTreino(context: context).descartar(treino)
        } catch {
            erro = error.localizedDescription
        }
    }

    // MARK: Partes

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

    /// As outras rotinas, logo por baixo do botão: um toque escolhe-a como a de hoje.
    private var listaOutras: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Ou escolhe outra").rotulo().padding(.top, 8)
            ForEach(outras) { rotina in
                Button { withAnimation(.snappy) { escolhida = rotina.persistentModelID } } label: {
                    HStack(spacing: 10) {
                        RotinaLinha(rotina: rotina)
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Tema.texto2)
                    }
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Rectangle().fill(Tema.linha).frame(height: 1)
            }
        }
        .overlay(alignment: .top) { Rectangle().fill(Tema.linha).frame(height: 1) }
    }

    // MARK: Contas

    private var hoje: String {
        Date.now.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)) + " · hoje"
    }

    /// Só as rotinas com exercícios se podem começar.
    private var comExercicios: [Routine] { rotinas.filter { $0.sortedItems.contains { $0.exercise != nil } } }

    /// A rotina feita há mais tempo (ou nunca feita). Em empate (nunca feitas),
    /// fica a primeira por ordem alfabética, para não saltar de um dia para o outro.
    var proxima: Routine? {
        Self.sugerir(comExercicios, ultimaVez: ultimaVez)
    }

    static func sugerir(_ rotinas: [Routine], ultimaVez: (Routine) -> Date?) -> Routine? {
        rotinas.min {
            let a = ultimaVez($0) ?? .distantPast, b = ultimaVez($1) ?? .distantPast
            return a == b ? $0.name.localizedStandardCompare($1.name) == .orderedAscending : a < b
        }
    }

    /// A que aparece em grande: a que escolheste, ou a sugerida.
    private var deHoje: Routine? {
        comExercicios.first { $0.persistentModelID == escolhida } ?? proxima
    }

    private var outras: [Routine] {
        comExercicios.filter { $0.persistentModelID != deHoje?.persistentModelID }
    }

    /// Pelo uuid da rotina: mudar-lhe o nome já não a "esquece".
    private func ultimaVez(_ rotina: Routine) -> Date? {
        guard let id = rotina.uuid else { return nil }
        return terminados.first { $0.routineID == id }?.startedAt
    }

    private func decorrer(_ treino: Workout) -> String {
        "\(treino.doneSets.count) de \(treino.allSets.count) séries feitas"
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
        mostrarSeparador()
        aConfigurar = false
        if let aberto = abertos.first {
            caminho = NavigationPath([aberto])
        } else {
            iniciar(proxima)
        }
    }

    private func iniciar(_ rotina: Routine?) {
        escolhida = nil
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
    @Environment(\.dynamicTypeSize) private var tamanhoLetra

    var body: some View {
        let itens = rotina.sortedItems
        let grande = tamanhoLetra.isAccessibilitySize
        // Com letra de acessibilidade, o alvo passa para baixo do nome: lado a lado não cabem.
        let nomeEAlvo = grande
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout(spacing: 14))
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(itens.prefix(maximo).enumerated()), id: \.element.id) { i, item in
                if i > 0 { Rectangle().fill(Tema.linha).frame(height: 1).padding(.leading, 62) }
                HStack(spacing: 14) {
                    Pictograma(exercicio: item.exercise)
                    nomeEAlvo {
                        Text(item.exercise?.name ?? "Exercício apagado")
                            .font(.body.weight(.semibold))
                            .lineLimit(grande ? nil : 2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(alvo(item))
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(Tema.texto2)
                    }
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
            : "\(item.targetSets) × \(item.faixa)"
    }
}

// MARK: - Painel (ecrã inicial)

extension TreinarView {
    /// Data pequena e uma saudação grande, com as definições ao lado.
    var saudacaoTopo: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(hoje).rotulo()
                Text(saudacao)
                    .letraPesada(34)
                    .tracking(-0.8)
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer(minLength: 12)
            definicoes
        }
        .padding(.top, 12)
    }

    /// O cartão grande: o treino a decorrer, a rotina de hoje, ou o primeiro passo.
    @ViewBuilder
    var cartaoHoje: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let aberto = abertos.first {
                Text("A decorrer").rotulo()
                Text(aberto.title).letraPesada(34).tracking(-1)
                    .lineLimit(tamanhoLetra.isAccessibilitySize ? 3 : 1).minimumScaleFactor(0.6)
                Text(decorrer(aberto)).font(.subheadline).foregroundStyle(Tema.texto2)
                Button("Continuar treino") { caminho = NavigationPath([aberto]) }
                    .buttonStyle(.principal)
                // Sair do treino com a seta para trás não o termina. Sem isto, quem
                // começava uma rotina por engano ficava preso nela.
                Button("Descartar e escolher outra rotina", role: .destructive) { aDescartar = aberto }
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
            } else if let rotina = deHoje {
                let topo = tamanhoLetra.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
                    : AnyLayout(HStackLayout())
                topo {
                    Text("Treino de hoje").rotulo().frame(maxWidth: .infinity, alignment: .leading)
                    Text(tempoEstimado(rotina)).font(.caption.weight(.semibold)).foregroundStyle(Tema.texto2)
                }
                tituloRotina(rotina.name)
                if let data = ultimaVez(rotina) {
                    Text("Última vez " + data.formatted(.relative(presentation: .named)))
                        .font(.subheadline).foregroundStyle(Tema.texto2)
                }
                ListaExercicios(rotina: rotina, unidade: unidade)
                Button("Começar \(rotina.name)") { iniciar(rotina) }
                    .buttonStyle(.principal)
                Button("Começar treino vazio") { iniciar(nil) }
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
            } else {
                Text("Primeiro passo").rotulo()
                Text("Primeira pedra").letraPesada(34).tracking(-1)
                Text("Cria uma rotina no separador Rotinas, ou começa já e escolhe os exercícios à medida.")
                    .font(.subheadline).foregroundStyle(Tema.texto2)
                Button("Começar treino vazio") { iniciar(nil) }
                    .buttonStyle(.principal)
            }
        }
        .padding(18)
        .background(Tema.superficie, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    /// Quatro cartões pequenos: os últimos 7 dias, a sequência, o mês e o último treino.
    /// Dois a dois; com letra de acessibilidade, um por linha, para o texto caber.
    var grelha: some View {
        let linha = tamanhoLetra.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))
        return VStack(spacing: 12) {
            linha {
                Mosaico(titulo: "Últimos 7 dias") {
                    SorrisoSemana(dias: ultimos7, linha: 9)
                        .frame(width: 112, height: 64)
                        .frame(maxWidth: .infinity)
                    Text(diasTexto).font(.subheadline.weight(.semibold))
                }
                Mosaico(titulo: "Sequência") {
                    Text("\(semanasSeguidas)").letraPesada(44).monospacedDigit()
                    Text(semanasSeguidas == 1 ? "semana a treinar" : "semanas seguidas a treinar")
                        .font(.subheadline).foregroundStyle(Tema.texto2)
                }
            }
            linha {
                Button(action: verHistorico) {
                    Mosaico(titulo: "Este mês") {
                        Text("\(treinosMes)").letraPesada(44).monospacedDigit()
                        Text("\(treinosMes == 1 ? "treino" : "treinos") · \(volumeMes.valor) \(volumeMes.unidade)")
                            .font(.subheadline).foregroundStyle(Tema.texto2)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityHint("Abre o histórico")
                if let ultimo = terminados.first {
                    NavigationLink(value: TreinoAntigo(treino: ultimo)) {
                        Mosaico(titulo: "Último treino") {
                            Text(ultimo.title).font(.title3.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7)
                            Text(ultimo.startedAt.formatted(.relative(presentation: .named)))
                                .font(.subheadline).foregroundStyle(Tema.texto2)
                            Text(unidade.volume(ultimo.volumeKg)).font(.subheadline.weight(.semibold).monospacedDigit())
                        }
                    }
                    .buttonStyle(.plain)
                } else {
                    Mosaico(titulo: "Último treino") {
                        Text("Ainda nenhum").font(.subheadline).foregroundStyle(Tema.texto2)
                    }
                }
            }
        }
        // Os cartões da mesma linha ficam com a altura do mais alto, e não mais.
        .fixedSize(horizontal: false, vertical: true)
    }

    private var diasTexto: String {
        let n = ultimos7.filter(\.treinou).count
        // Conta dias, não treinos: dois treinos no mesmo dia são um troço só do arco.
        return n == 1 ? "1 dia de treino" : "\(n) dias de treino"
    }

    /// Os últimos sete dias, acabando hoje: à segunda-feira o arco não fica vazio.
    private var ultimos7: [(dia: Date, treinou: Bool)] {
        let cal = Calendar.current
        let hoje = cal.startOfDay(for: .now)
        let feitos = Set(terminados.map { cal.startOfDay(for: $0.startedAt) })
        return (0..<7).reversed().compactMap { i in
            cal.date(byAdding: .day, value: -i, to: hoje).map { ($0, feitos.contains($0)) }
        }
    }

    private var saudacao: String {
        let h = Calendar.current.component(.hour, from: .now)
        return h < 6 ? "Boa noite" : h < 13 ? "Bom dia" : h < 20 ? "Boa tarde" : "Boa noite"
    }

    /// Estimativa grosseira: 45 s por série mais o descanso de cada exercício.
    private func tempoEstimado(_ rotina: Routine) -> String {
        let geral = UserDefaults.standard.object(forKey: Preferencias.descanso) as? Int ?? 90
        let s = rotina.sortedItems.reduce(0) { t, i in
            let d = (i.exercise?.restSeconds ?? 0) > 0 ? i.exercise!.restSeconds : geral
            return t + (i.targetSets + i.warmupSets) * (45 + d)
        }
        return "cerca de \(max(s / 60, 1)) min"
    }

    /// O nome da rotina é também um menu: toca para escolher outra.
    private func tituloRotina(_ titulo: String) -> some View {
        Menu {
            Picker("Rotina", selection: Binding(get: { deHoje?.persistentModelID }, set: { escolhida = $0 })) {
                ForEach(comExercicios) { Text($0.name).tag(Optional($0.persistentModelID)) }
            }
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(titulo).letraPesada(34).tracking(-1)
                    .lineLimit(tamanhoLetra.isAccessibilitySize ? 3 : 1).minimumScaleFactor(0.6)
                if comExercicios.count > 1 {
                    Image(systemName: "chevron.down").font(.title3.weight(.bold)).foregroundStyle(Color.accentColor)
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(comExercicios.count < 2)
        .accessibilityLabel("Rotina: \(titulo). Toca para escolher outra.")
    }
}

/// O arco do logo (o Sorriso), dividido em sete dias. A azul, os dias com treino;
/// a pedra fica sempre no fim, em hoje.
struct SorrisoSemana: View {
    let dias: [(dia: Date, treinou: Bool)]
    var linha: CGFloat = 12

    var body: some View {
        Canvas { ctx, size in
            let r = (size.width - linha) / 2
            let c = CGPoint(x: size.width / 2, y: linha / 2)
            let passo = 180.0 / Double(max(dias.count, 1)), folga = 2.2
            func ponto(_ graus: Double, _ raio: CGFloat) -> CGPoint {
                let a = graus * .pi / 180
                return CGPoint(x: c.x + raio * cos(a), y: c.y + raio * sin(a))
            }
            for (i, d) in dias.enumerated() {
                let a0 = 180 - Double(i) * passo - folga, a1 = 180 - Double(i + 1) * passo + folga
                var p = Path()
                for k in 0...16 {
                    let g = a0 + (a1 - a0) * Double(k) / 16
                    if k == 0 { p.move(to: ponto(g, r)) } else { p.addLine(to: ponto(g, r)) }
                }
                ctx.stroke(p, with: .color(d.treinou ? .accentColor : Tema.linha),
                           style: StrokeStyle(lineWidth: linha, lineCap: .round))
            }
            // A pedra, por dentro do arco, junto ao último dia (hoje).
            let g = 180 - (Double(dias.count) - 0.5) * passo
            let raioPedra = linha * 1.05
            let centro = ponto(g, r - linha / 2 - raioPedra - linha * 0.35)
            ctx.fill(Path(ellipseIn: CGRect(x: centro.x - raioPedra, y: centro.y - raioPedra,
                                            width: raioPedra * 2, height: raioPedra * 2)),
                     with: .color(.primary))
        }
        .accessibilityElement()
        .accessibilityLabel("Últimos 7 dias: \(dias.filter(\.treinou).count) com treino")
    }
}

/// Um cartão pequeno da grelha: rótulo em cima, conteúdo em baixo.
private struct Mosaico<Conteudo: View>: View {
    let titulo: String
    @ViewBuilder let conteudo: () -> Conteudo

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(titulo).rotulo()
            Spacer(minLength: 4)
            conteudo()
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 150, maxHeight: .infinity, alignment: .topLeading)
        .background(Tema.superficie, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// Letra grande e pesada que cresce com o tamanho de letra do iPhone.
/// `.system(size: 34)` sozinho fica sempre a 34; @ScaledMetric multiplica-o.
private struct LetraPesada: ViewModifier {
    @ScaledMetric private var tamanho: CGFloat

    init(_ tamanho: CGFloat) {
        _tamanho = ScaledMetric(wrappedValue: tamanho, relativeTo: .largeTitle)
    }

    func body(content: Content) -> some View {
        content.font(.system(size: tamanho, weight: .heavy))
    }
}

private extension View {
    func letraPesada(_ tamanho: CGFloat) -> some View { modifier(LetraPesada(tamanho)) }
}
