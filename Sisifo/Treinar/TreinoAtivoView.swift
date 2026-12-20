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

    @State private var aEscolher = false
    @State private var aConfirmar = false
    @State private var fimDescanso: Date?
    @State private var saida: Saida?
    @State private var erro: String?
    @FocusState private var campoAtivo: Campo?

    private var gestor: GestorTreino { GestorTreino(context: context) }

    var body: some View {
        Group {
            if saida == nil { lista } else { Color.clear }
        }
        .navigationTitle(saida == .descartar ? "" : treino.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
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
        .alertaErro($erro)
        // O ecrã do iPhone não se apaga enquanto este ecrã está aberto.
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            concluirSaida()
        }
    }

    private var lista: some View {
        List {
            ForEach(treino.groups) { grupo in
                Section {
                    ForEach(Array(grupo.sets.enumerated()), id: \.element.id) { i, serie in
                        SerieLinha(
                            numero: i + 1, serie: serie, porTempo: grupo.isTimed,
                            unidade: unidade, foco: $campoAtivo
                        ) {
                            marcar(serie, em: grupo)
                        }
                    }
                    .onDelete { indices in
                        for i in indices { context.delete(grupo.sets[i]) }
                    }
                    Button("Adicionar série", systemImage: "plus") {
                        gestor.adicionarSerie(a: grupo, em: treino)
                    }
                } header: {
                    CabecalhoSeries(nome: grupo.name, unidade: unidade.rawValue, porTempo: grupo.isTimed)
                }
            }
            Section {
                Button("Adicionar exercício", systemImage: "plus.circle.fill") { aEscolher = true }
                    .font(.headline)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            if let fim = fimDescanso {
                DescansoBarra(fim: fim) { fimDescanso = nil } mais: { fimDescanso = fim.addingTimeInterval(30) }
                    .id(fim)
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

    private func marcar(_ serie: WorkoutSet, em grupo: ExerciseGroup) {
        campoAtivo = nil
        tentar {
            let feita = try gestor.alternar(serie, em: grupo)
            fimDescanso = feita ? Date.now.addingTimeInterval(Double(descanso)) : nil
        }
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
            case .terminar: try gestor.terminar(treino)
            case .descartar: try gestor.descartar(treino)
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
    let numero: Int
    @Bindable var serie: WorkoutSet
    let porTempo: Bool
    let unidade: UnidadePeso
    var foco: FocusState<Campo?>.Binding
    let aoMarcar: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Text("\(numero)")
                .foregroundStyle(.secondary)
                .frame(width: Tema.colunaNumero)
            CampoNumero(
                nome: "Peso da série \(numero)",
                valor: Binding(
                    get: { unidade.deKg(serie.weightKg) },
                    set: { serie.weightKg = unidade.paraKg($0) }
                ),
                decimais: true, id: .peso(serie.persistentModelID), foco: foco
            )
            CampoNumero(
                nome: "\(porTempo ? "Segundos" : "Repetições") da série \(numero)",
                valor: porTempo
                    ? Binding(get: { Double(serie.durationSeconds) }, set: { serie.durationSeconds = Int($0) })
                    : Binding(get: { Double(serie.reps) }, set: { serie.reps = Int($0) }),
                decimais: false, id: .repeticoes(serie.persistentModelID), foco: foco
            )
            Button(action: aoMarcar) {
                Image(systemName: serie.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 32))
                    .foregroundStyle(serie.isDone ? Tema.feito : Color.secondary)
                    .frame(width: Tema.alvoMarcar, height: Tema.alvoMarcar)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(serie.isDone ? "Desmarcar série \(numero)" : "Marcar série \(numero) como feita")
            .sensoryFeedback(.success, trigger: serie.isDone) { _, feita in feita }
        }
        .listRowBackground(serie.isDone ? Tema.feito.opacity(0.15) : nil)
    }
}

/// Campo numérico que atualiza o valor a cada tecla. O TextField com `format:` só
/// o faz ao perder o foco, e tocar logo em ✓ podia registar o valor antigo.
private struct CampoNumero: View {
    let nome: String
    @Binding var valor: Double
    let decimais: Bool
    let id: Campo
    var foco: FocusState<Campo?>.Binding

    @State private var texto = ""
    @State private var valorAntes = 0.0

    var body: some View {
        TextField("—", text: $texto)
            .keyboardType(decimais ? .decimalPad : .numberPad)
            .multilineTextAlignment(.center)
            .font(.numeroSerie)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(Tema.fundoCampo, in: RoundedRectangle(cornerRadius: Tema.raioCampo))
            .focused(foco, equals: id)
            .accessibilityLabel(nome)
            .onAppear { texto = formatado }
            .onChange(of: texto) { _, novo in
                guard editando else { return }
                valor = min(Self.ler(novo), 9999)
            }
            .onChange(of: editando) { _, agora in
                // Ao entrar limpa o campo, para escrever logo; ao sair vazio, repõe o valor.
                if agora {
                    valorAntes = valor
                    texto = ""
                } else {
                    if texto.isEmpty { valor = valorAntes }
                    texto = formatado
                }
            }
            .onChange(of: valor) { if !editando { texto = formatado } }
    }

    private var editando: Bool { foco.wrappedValue == id }

    /// Zero aparece como campo vazio ("—"), para não parecer um valor registado.
    private var formatado: String {
        valor == 0 ? "" : valor.formatted(.number.precision(.fractionLength(0...(decimais ? 2 : 0))).grouping(.never))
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
    let mais: () -> Void

    @State private var acabou = false

    var body: some View {
        HStack {
            if acabou {
                Label("Próxima série!", systemImage: "bell.fill").font(.headline)
            } else {
                Label {
                    Text(timerInterval: min(Date.now, fim)...fim, countsDown: true)
                        .font(.cronometro)
                } icon: {
                    Image(systemName: "timer")
                }
            }
            Spacer()
            if !acabou { Button("+30 s", action: mais).buttonStyle(.bordered) }
            Button(acabou ? "Fechar" : "Saltar", action: fechar).buttonStyle(.borderedProminent)
        }
        .controlSize(.large)
        .padding()
        .background(.bar)
        .sensoryFeedback(.warning, trigger: acabou)
        .task {
            try? await Task.sleep(for: .seconds(max(0, fim.timeIntervalSinceNow)))
            if !Task.isCancelled { acabou = true }
        }
    }
}
