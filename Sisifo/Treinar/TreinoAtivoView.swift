import SwiftUI
import SwiftData

/// O ecrã principal da app: séries já preenchidas, um toque em ✓ regista cada uma.
struct TreinoAtivoView: View {
    let treino: Workout
    /// Chamado se guardar falhar ao sair: nessa altura este ecrã já fechou e não pode mostrar o alerta.
    let aoFalharSaida: (Error) -> Void

    private enum Saida { case terminar, descartar }

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Preferencias.unidade) private var unidade = UnidadePeso.kg
    @AppStorage(Preferencias.descanso) private var descanso = 90
    @AppStorage(Preferencias.descansoAutomatico) private var descansoAutomatico = true
    @AppStorage(Preferencias.ecraLigado) private var ecraLigado = true

    @State private var aEscolher = false
    @State private var aConfirmar = false
    @State private var aTrocar: ExerciseGroup?
    @State private var aRemover: ExerciseGroup?
    @State private var aVer: Exercise?
    @State private var serieAApagar: WorkoutSet?
    @State private var saida: Saida?
    @State private var erro: String?
    @FocusState private var campoAtivo: Campo?
    /// O peso que a série tinha ao tocar no campo, para saber quais as seguintes a mudar.
    @State private var pesoAntes = 0.0
    /// A série cujo peso está a ser mudado. O foco perde-se ao sair do ecrã; isto não.
    @State private var aMudarPeso: WorkoutSet?

    private var gestor: GestorTreino { GestorTreino(context: context) }

    var body: some View {
        Group {
            if saida == nil { lista } else { Color.clear }
        }
        .navigationTitle(saida == .descartar ? "" : treino.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Título com o tempo e as séries por baixo, como um subtítulo.
            ToolbarItem(placement: .principal) {
                if saida == nil {
                    VStack(spacing: 0) {
                        Text(treino.title).font(.headline)
                        HStack(spacing: 4) {
                            Text(treino.startedAt, style: .timer)
                            Text("· \(treino.doneSets.count) de \(treino.allSets.count) séries")
                        }
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Tema.texto2)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Button("Terminar") {
                    campoAtivo = nil
                    aConfirmar = true
                }
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("OK") { campoAtivo = nil }
            }
        }
        .alert("Terminar o treino?", isPresented: $aConfirmar) {
            if !treino.doneSets.isEmpty {
                Button("Terminar e guardar") { sair(.terminar) }
            }
            Button("Descartar treino", role: .destructive) { sair(.descartar) }
            Button("Continuar a treinar", role: .cancel) {}
        } message: {
            Text(mensagemFim)
        }
        .sheet(isPresented: $aEscolher) {
            EscolherExercicioView { exercicio in
                tentar { try gestor.adicionar(exercicio, a: treino) }
            }
        }
        .sheet(item: $aTrocar) { grupo in
            EscolherExercicioView { novo in
                tentar { try gestor.trocar(grupo, por: novo, em: treino) }
            }
        }
        .sheet(item: $aVer) { exercicio in
            NavigationStack { ExercicioView(exercicio: exercicio, emFolha: true) }
        }
        .confirmationDialog(
            "Remover \(aRemover?.name ?? "")?", isPresented: Binding(get: { aRemover != nil }, set: { if !$0 { aRemover = nil } }),
            titleVisibility: .visible, presenting: aRemover
        ) { grupo in
            Button("Remover do treino", role: .destructive) { tentar { try gestor.remover(grupo) } }
        } message: { grupo in
            Text(grupo.sets.contains(where: \.isDone)
                 ? "As séries que já marcaste neste exercício também saem."
                 : "Sai deste treino; a rotina não muda.")
        }
        .confirmarApagarSerie($serieAApagar) { s in tentar { try gestor.apagar(s) } }
        .alertaErro($erro)
        .onChange(of: campoAtivo) { _, novo in mudouCampo(para: novo) }
        // Com a opção ligada (Definições), o ecrã não se apaga durante o treino.
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = ecraLigado
            if descansoAutomatico { AvisoDescanso.pedirAutorizacao() }
            AtividadeTreino.atualizar(treino, proxima: proximaSerie)
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            // Saiu pela seta a meio de um campo.
            if saida == nil { acabarPeso() }
            concluirSaida()
        }
    }

    private var lista: some View {
        let grupos = treino.groups
        let atual = serieAtual
        return List {
            ForEach(Array(grupos.enumerated()), id: \.element.id) { posicao, grupo in
                Section {
                    CabecalhoExercicio(
                        grupo: grupo, posicao: posicao + 1, total: grupos.count,
                        unidade: unidade
                    ) {
                        menuExercicio(grupo, posicao: posicao, total: grupos.count)
                    }
                    .linhaSobria(topo: posicao == 0 ? 8 : 28)
                    let numeros = Self.numeros(grupo.sets)
                    ForEach(Array(grupo.sets.enumerated()), id: \.element.id) { i, serie in
                        SerieLinha(
                            numero: numeros[i], serie: serie, porTempo: grupo.isTimed,
                            atual: serie.persistentModelID == atual,
                            unidade: unidade, foco: $campoAtivo
                        ) {
                            marcar(serie, em: grupo)
                        } aoAlternarAquecimento: {
                            tentar { try gestor.alternarAquecimento(serie) }
                        }
                        .linhaSobria()
                        // Uma série por fazer sai logo; uma já feita pede confirmação.
                        .swipeActions(allowsFullSwipe: false) {
                            Button("Apagar") {
                                if serie.isDone { serieAApagar = serie } else { tentar { try gestor.apagar(serie) } }
                            }
                            .tint(.red)
                        }
                    }
                    Button("Adicionar série", systemImage: "plus") {
                        tentar { try gestor.adicionarSerie(a: grupo, em: treino) }
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
                    .padding(.leading, Tema.colunaNumero + 8)
                    .linhaSobria()
                }
            }
            Button("Adicionar exercício", systemImage: "plus") { aEscolher = true }
                .buttonStyle(.principal)
                .linhaSobria(topo: 28)
                .padding(.bottom, 24)
        }
        .listStyle(.plain)
        .fundoSobrio()
        .safeAreaInset(edge: .top, spacing: 0) {
            BarraProgresso(feitas: treino.doneSets.count, total: treino.allSets.count)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            // Com o teclado aberto, a cápsula ficava por baixo do botão OK. A contagem continua.
            if let fim = treino.restEndsAt, campoAtivo == nil {
                DescansoBarra(fim: fim) { mudarDescanso(nil) } ajustar: { ajustarDescanso(fim, por: $0) }
                    .id(fim)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
            }
        }
    }

    private var mensagemFim: String {
        let feitas = treino.doneSets.count
        let porFazer = treino.allSets.count - feitas
        if feitas == 0 { return "Ainda não marcaste nenhuma série, por isso não há nada para guardar." }
        return porFazer == 0
            ? "Séries feitas: \(feitas)."
            : "Séries feitas: \(feitas). As \(porFazer) por fazer não ficam no histórico."
    }

    /// A primeira série por fazer do treino: é a que fica realçada.
    private var serieAtual: PersistentIdentifier? {
        treino.groups.lazy.flatMap(\.sets).first { !$0.isDone }?.persistentModelID
    }

    private func marcar(_ serie: WorkoutSet, em grupo: ExerciseGroup) {
        campoAtivo = nil
        tentar {
            let feita = try gestor.alternar(serie, em: grupo)
            // Descanso do exercício, se tiver um; senão o das Definições.
            let segundos = (grupo.exercise?.restSeconds ?? 0) > 0 ? grupo.exercise!.restSeconds : descanso
            mudarDescanso(feita && descansoAutomatico ? Date.now.addingTimeInterval(Double(segundos)) : nil)
        }
    }

    /// Ao sair de um campo de peso, o peso novo passa às séries seguintes. É só ao
    /// sair, e não a cada tecla: ao escrever 62,5 passava primeiro 6 e depois 62.
    private func mudouCampo(para novo: Campo?) {
        acabarPeso()
        if case .peso(let id) = novo, let serie = treino.allSets.first(where: { $0.persistentModelID == id }) {
            aMudarPeso = serie
            pesoAntes = serie.weightKg
        }
    }

    private func acabarPeso() {
        guard let serie = aMudarPeso else { return }
        aMudarPeso = nil
        guard !serie.isDeleted, serie.modelContext != nil else { return }
        tentar { try gestor.propagarPeso(de: serie, antes: pesoAntes, em: treino) }
        // A notificação e a Live Activity dizem o peso da próxima série.
        if let fim = treino.restEndsAt, fim > .now { mudarDescanso(fim) }
    }

    /// Tira ou acrescenta segundos ao descanso. Tirar mais do que falta acaba-o já.
    private func ajustarDescanso(_ fim: Date, por segundos: Double) {
        let novo = fim.addingTimeInterval(segundos)
        mudarDescanso(novo > .now ? novo : nil)
    }

    /// Muda o fim do descanso no treino (fica guardado), na notificação e na Live Activity.
    private func mudarDescanso(_ fim: Date?) {
        treino.restEndsAt = fim
        try? context.save()
        if let fim {
            AvisoDescanso.agendar(fim: fim, proximo: proximaSerie)
        } else {
            AvisoDescanso.cancelar()
        }
        AtividadeTreino.atualizar(treino, proxima: proximaSerie)
    }

    /// "Supino plano com barra, 62,5 kg × 8", para a notificação.
    private var proximaSerie: String? {
        guard let id = serieAtual,
              let serie = treino.allSets.first(where: { $0.persistentModelID == id }) else { return nil }
        let nome = serie.exercise?.name ?? serie.exerciseName
        if serie.exercise?.kind == .time { return "\(nome), \(serie.durationSeconds) s" }
        return serie.weightKg > 0 ? "\(nome), \(unidade.texto(serie.weightKg)) × \(serie.reps)" : "\(nome), \(serie.reps) reps"
    }

    /// Número que aparece em cada série: "A" no aquecimento, e as outras contam-se sem ele.
    static func numeros(_ series: [WorkoutSet]) -> [String] {
        var n = 0
        return series.map { s in
            if s.isWarmup { return "A" }
            n += 1
            return "\(n)"
        }
    }

    @ViewBuilder
    private func menuExercicio(_ grupo: ExerciseGroup, posicao: Int, total: Int) -> some View {
        if let exercicio = grupo.exercise {
            Button("Ver exercício e recordes", systemImage: "chart.line.uptrend.xyaxis") { aVer = exercicio }
        }
        Button("Mover para cima", systemImage: "arrow.up") { tentar { try gestor.mover(grupo, por: -1, em: treino) } }
            .disabled(posicao == 0)
        Button("Mover para baixo", systemImage: "arrow.down") { tentar { try gestor.mover(grupo, por: 1, em: treino) } }
            .disabled(posicao == total - 1)
        Button("Trocar exercício", systemImage: "arrow.left.arrow.right") { aTrocar = grupo }
        Button("Remover do treino", systemImage: "trash", role: .destructive) { aRemover = grupo }
    }

    private func tentar(_ acao: () throws -> Void) {
        do { try acao() } catch { erro = error.localizedDescription }
    }

    private func sair(_ como: Saida) {
        saida = como
        dismiss()
    }

    /// Só mexe nos dados depois de o ecrã fechar, para a lista nunca
    /// tentar desenhar séries que já foram apagadas.
    private func concluirSaida() {
        do {
            switch saida {
            case .terminar:
                AvisoDescanso.cancelar()
                AtividadeTreino.terminar()
                try gestor.terminar(treino)
            case .descartar:
                AvisoDescanso.cancelar()
                AtividadeTreino.terminar()
                try gestor.descartar(treino)
            case nil: break
            }
        } catch {
            aoFalharSaida(error)
        }
    }
}

/// Identifica que campo tem o teclado. Cada campo precisa de um valor só seu.
private enum Campo: Hashable {
    case peso(PersistentIdentifier)
    case repeticoes(PersistentIdentifier)
}

/// Uma série: número, peso, repetições (ou segundos) e o botão ✓.
private struct SerieLinha: View {
    let numero: String
    @Bindable var serie: WorkoutSet
    let porTempo: Bool
    /// A próxima série a fazer: campos com aro na cor de destaque.
    let atual: Bool
    let unidade: UnidadePeso
    var foco: FocusState<Campo?>.Binding
    let aoMarcar: () -> Void
    let aoAlternarAquecimento: () -> Void

    private var estilo: CampoNumero.Estilo { serie.isDone ? .feito : (atual ? .atual : .normal) }

    var body: some View {
        HStack(spacing: 8) {
            // Toque longo no número: passa a série a aquecimento (ou volta a normal).
            Menu {
                Button(serie.isWarmup ? "Série normal" : "Série de aquecimento", systemImage: "flame", action: aoAlternarAquecimento)
            } label: {
                Text(numero)
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(serie.isWarmup ? Tema.recorde : Tema.texto2)
                    .frame(width: Tema.colunaNumero, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(serie.isWarmup ? "Série de aquecimento" : "Série \(numero)")
            CampoNumero(
                nome: "Peso da série \(numero)",
                valor: Binding(
                    get: { unidade.deKg(serie.weightKg) },
                    set: { serie.weightKg = unidade.paraKg($0) }
                ),
                decimais: true, estilo: estilo, id: .peso(serie.persistentModelID), foco: foco
            )
            CampoNumero(
                nome: "\(porTempo ? "Segundos" : "Repetições") da série \(numero)",
                valor: porTempo
                    ? Binding(get: { Double(serie.durationSeconds) }, set: { serie.durationSeconds = Int($0) })
                    : Binding(get: { Double(serie.reps) }, set: { serie.reps = Int($0) }),
                decimais: false, estilo: estilo, id: .repeticoes(serie.persistentModelID), foco: foco
            )
            Button(action: aoMarcar) {
                MarcaSerie(feita: serie.isDone, atual: atual)
                    .frame(width: Tema.alvoMarcar, height: Tema.alvoMarcar)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(serie.isDone ? "Desmarcar série \(numero)" : "Marcar série \(numero) como feita")
            .sensoryFeedback(.success, trigger: serie.isDone) { _, feita in feita }
        }
        // Quatro colunas lado a lado: acima disto, um peso de três algarismos já não cabe.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}

/// Campo numérico que atualiza o valor a cada tecla. O TextField com `format:` só
/// o faz ao perder o foco, e tocar logo em ✓ podia registar o valor antigo.
private struct CampoNumero: View {
    let nome: String
    @Binding var valor: Double
    let decimais: Bool
    let estilo: Estilo
    let id: Campo

    /// Feito: número esbatido, sem fundo. Atual: fundo claro e aro de destaque.
    enum Estilo { case normal, atual, feito }
    var foco: FocusState<Campo?>.Binding

    @State private var texto = ""
    @State private var valorAntes = 0.0

    var body: some View {
        // A escrever, o valor antigo fica esbatido por trás.
        TextField("", text: $texto, prompt: Text(editando ? Self.formatar(valorAntes, decimais) : "—"))
            .keyboardType(decimais ? .decimalPad : .numberPad)
            .multilineTextAlignment(.center)
            .font(.numeroSerie)
            .foregroundStyle(estilo == .feito ? Tema.texto2 : Color.primary)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(fundo, in: RoundedRectangle(cornerRadius: Tema.raioCampo, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Tema.raioCampo, style: .continuous)
                    .strokeBorder(Color.accentColor, lineWidth: estilo == .atual || editando ? 1.5 : 0)
            }
            .focused(foco, equals: id)
            .accessibilityLabel(nome)
            .onAppear { texto = formatado }
            .onChange(of: texto) { _, novo in
                // Campo vazio não é zero: é "ainda não escrevi nada", e fica o valor antigo.
                // Antes gravava 0, e sair pela seta sem escrever deixava a série a 0 kg.
                guard editando else { return }
                valor = novo.isEmpty ? valorAntes : min(Self.ler(novo), 9999)
            }
            .onChange(of: editando) { _, agora in
                // Ao entrar limpa o campo, para escrever logo; ao sair vazio, repõe o valor.
                if agora {
                    valorAntes = valor
                    texto = ""
                } else {
                    texto = formatado
                }
            }
            .onChange(of: valor) { if !editando { texto = formatado } }
    }

    private var editando: Bool { foco.wrappedValue == id }

    private var fundo: Color {
        switch estilo {
        case .normal: Tema.campo
        case .atual: Tema.superficie
        case .feito: .clear
        }
    }

    /// Zero aparece como campo vazio ("—"), para não parecer um valor registado.
    private var formatado: String { valor == 0 ? "" : Self.formatar(valor, decimais) }

    private static func formatar(_ valor: Double, _ decimais: Bool) -> String {
        valor == 0 ? "—" : valor.formatted(.number.precision(.fractionLength(0...(decimais ? 2 : 0))).grouping(.never))
    }

    private static func ler(_ texto: String) -> Double {
        max(0, Double(texto.replacingOccurrences(of: ",", with: ".")) ?? 0)
    }
}

/// Contagem decrescente do descanso. Guarda a hora do fim e não os segundos que
/// faltam: assim continua certa mesmo que a app vá para segundo plano.
private struct DescansoBarra: View {
    let fim: Date
    let fechar: () -> Void
    let ajustar: (Double) -> Void

    @State private var acabou = false
    @AppStorage(Preferencias.vibrar) private var vibrar = true

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                Text(acabou ? "Descanso acabou" : "Descanso").rotulo()
                if acabou {
                    Text("Próxima série").font(.title3.weight(.bold))
                } else {
                    Text(timerInterval: min(Date.now, fim)...fim, countsDown: true)
                        .font(.cronometro)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if !acabou {
                botao("−30", nome: "Menos 30 segundos") { ajustar(-30) }
                botao("+30", nome: "Mais 30 segundos") { ajustar(30) }
            }
            Button(acabou ? "Fechar" : "Saltar", action: fechar)
                .font(.headline)
                .foregroundStyle(Tema.sobreDestaque)
                .frame(minWidth: 84, minHeight: 52)
                .background(Color.accentColor, in: Capsule())
        }
        .buttonStyle(.plain)
        .padding(.leading, 24)
        .padding(.trailing, 10)
        .frame(minHeight: 72)
        // Sem limite, com o texto no máximo a cápsula tapava meio ecrã.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .vidroCapsula()
        .sensoryFeedback(.warning, trigger: acabou) { _, agora in agora && vibrar }
        .task {
            try? await Task.sleep(for: .seconds(max(0, fim.timeIntervalSinceNow)))
            if !Task.isCancelled { acabou = true }
        }
    }

    private func botao(_ texto: String, nome: String, acao: @escaping () -> Void) -> some View {
        Button(action: acao) {
            Text(texto)
                .font(.headline.monospacedDigit())
                .foregroundStyle(Color.primary)
                .frame(minWidth: 54, minHeight: 52)
                .overlay(Capsule().strokeBorder(Tema.linha, lineWidth: 1))
                .contentShape(Capsule())
        }
        .accessibilityLabel(nome)
    }
}

// MARK: - Peças

/// Pictograma grande, posição no treino, músculo e nome do exercício, e as colunas.
private struct CabecalhoExercicio<Acoes: View>: View {
    let grupo: ExerciseGroup
    let posicao: Int
    let total: Int
    let unidade: UnidadePeso
    @ViewBuilder let acoes: () -> Acoes

    @State private var discos = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 16) {
                Pictograma(exercicio: grupo.exercise, lado: 88)
                VStack(alignment: .leading, spacing: 4) {
                    Text(subtitulo).rotulo()
                    Text(grupo.name)
                        .font(.title2.weight(.bold))
                        .tracking(-0.4)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Menu {
                    acoes()
                    if grupo.exercise?.equipment == "Barra" && !grupo.isTimed {
                        Button("Calculadora de discos", systemImage: "circle.circle") { discos = true }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Opções de \(grupo.name)")
            }
            if let notas = grupo.exercise?.notes, !notas.isEmpty {
                Label(notas, systemImage: "note.text")
                    .font(.subheadline)
                    .foregroundStyle(Tema.texto2)
            }
            if let subiu = grupo.sets.first(where: { $0.progressionKg > 0 && !$0.isDone })?.progressionKg {
                Label("Sobe \(unidade.texto(subiu)): da última vez chegaste ao topo do intervalo em todas as séries.", systemImage: "arrow.up.right")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
            }
            CabecalhoColunas(unidade: unidade.rawValue, porTempo: grupo.isTimed, faixa: grupo.faixa)
        }
        .sheet(isPresented: $discos) {
            CalculadoraDiscosView(pesoKg: grupo.sets.first(where: { !$0.isDone && !$0.isWarmup })?.weightKg
                                  ?? grupo.sets.last?.weightKg ?? 20)
                .presentationDetents([.medium])
        }
    }

    private var subtitulo: String {
        let musculo = grupo.exercise?.muscleGroup ?? ""
        return musculo.isEmpty ? "Exercício \(posicao) de \(total)" : "Exercício \(posicao) de \(total) · \(musculo)"
    }
}

/// O círculo da série: cheio com ✓ se feita, aro de destaque se é a atual.
private struct MarcaSerie: View {
    let feita: Bool
    let atual: Bool

    var body: some View {
        ZStack {
            if feita {
                Circle().fill(Color.accentColor)
                Image(systemName: "checkmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Tema.sobreDestaque)
            } else {
                Circle().strokeBorder(atual ? Color.accentColor : Tema.linha, lineWidth: atual ? 2.5 : 2)
            }
        }
        .frame(width: 34, height: 34)
        .animation(.snappy(duration: 0.2), value: feita)
    }
}

/// Linha fina de 2 pt por baixo da barra de navegação: séries feitas / total.
private struct BarraProgresso: View {
    let feitas: Int
    let total: Int

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Rectangle().fill(Tema.linha)
                Rectangle()
                    .fill(Color.accentColor)
                    .frame(width: total == 0 ? 0 : geo.size.width * CGFloat(feitas) / CGFloat(total))
            }
        }
        .frame(height: 2)
        .padding(.horizontal, Tema.margem)
        .animation(.snappy, value: feitas)
        .accessibilityHidden(true)
    }
}

private extension View {
    /// Linha de List sem fundo nem separador, com as margens do ecrã.
    func linhaSobria(topo: CGFloat = 2) -> some View {
        listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: topo, leading: Tema.margem, bottom: 2, trailing: Tema.margem - 8))
    }
}
