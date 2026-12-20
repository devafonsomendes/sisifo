import SwiftUI
import SwiftData

/// Nome, exercícios, ordem e alvos de uma rotina: séries, intervalo de repetições,
/// aquecimento, descanso e uma nota por exercício.
struct EditarRotinaView: View {
    // @Bindable permite ligar campos do ecrã ($rotina.name) diretamente ao modelo.
    @Bindable var rotina: Routine

    @Environment(\.modelContext) private var context
    @State private var aEscolher = false
    @State private var aVer: Exercise?
    @FocusState private var aEscreverNome: Bool

    var body: some View {
        let itens = rotina.sortedItems
        List {
            Section {
                TextField("Ex.: Push, Pull, Pernas", text: $rotina.name)
                    .font(.title3.weight(.semibold))
                    .focused($aEscreverNome)
                    .submitLabel(.done)
            } header: {
                Text("Nome").rotulo()
            } footer: {
                if !itens.isEmpty { Text(resumo(itens)) }
            }

            Section {
                ForEach(itens) { item in
                    ItemRotinaCartao(item: item) { aVer = item.exercise } aoRemover: { remover(item) }
                        .listRowBackground(Tema.superficie)
                        .listRowSeparatorTint(Tema.linha)
                }
                .onMove(perform: mover)
                .onDelete(perform: apagar)
                Button("Adicionar exercício", systemImage: "plus") {
                    // Sem isto, o teclado do nome voltava a abrir ao fechar a lista.
                    aEscreverNome = false
                    aEscolher = true
                }
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
                    .frame(minHeight: 44)
                    .listRowBackground(Tema.superficie)
            } header: {
                Text("Exercícios").rotulo()
            } footer: {
                Text("O intervalo de repetições guia a progressão: quando chegas ao máximo em todas as séries, o peso sobe no treino seguinte e voltas ao mínimo. Para mudar a ordem, toca em Editar.")
            }
        }
        .fundoSobrio()
        .tint(Color.accentColor)
        .navigationTitle(rotina.name.isEmpty ? "Rotina" : rotina.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            EditButton()
        }
        .sheet(isPresented: $aEscolher) {
            EscolherExercicioView { adicionar($0) }
        }
        .sheet(item: $aVer) { ex in NavigationStack { ExercicioView(exercicio: ex, emFolha: true) } }
        // Rotina nova: o cursor já está no nome.
        .onAppear { if rotina.name.isEmpty { aEscreverNome = true } }
        .scrollDismissesKeyboard(.interactively)
        .onDisappear {
            if rotina.name.trimmingCharacters(in: .whitespaces).isEmpty { rotina.name = "Sem nome" }
            try? context.save()
        }
    }

    /// "4 exercícios · 14 séries · cerca de 45 min"
    private func resumo(_ itens: [RoutineItem]) -> String {
        let series = itens.reduce(0) { $0 + $1.targetSets + $1.warmupSets }
        // Estimativa grosseira: 45 s por série mais o descanso de cada exercício.
        let geral = UserDefaults.standard.object(forKey: Preferencias.descanso) as? Int ?? 90
        let segundos = itens.reduce(0) { total, item in
            let descanso = (item.exercise?.restSeconds ?? 0) > 0 ? item.exercise!.restSeconds : geral
            return total + (item.targetSets + item.warmupSets) * (45 + descanso)
        }
        let n = itens.count
        return "\(n == 1 ? "1 exercício" : "\(n) exercícios") · \(series) séries · cerca de \(max(segundos / 60, 1)) min"
    }

    private func adicionar(_ exercicio: Exercise) {
        let ordem = (rotina.sortedItems.last?.order ?? -1) + 1
        // Alvo por defeito: 3 × 8–12, o intervalo mais comum para ganhar músculo.
        let item = RoutineItem(order: ordem, targetSets: 3, targetReps: 8, targetRepsMax: 12, exercise: exercicio)
        context.insert(item)
        item.routine = rotina
    }

    private func remover(_ item: RoutineItem) {
        var items = rotina.sortedItems
        items.removeAll { $0.persistentModelID == item.persistentModelID }
        context.delete(item)
        renumerar(items)
    }

    private func mover(de origem: IndexSet, para destino: Int) {
        var items = rotina.sortedItems
        items.move(fromOffsets: origem, toOffset: destino)
        renumerar(items)
    }

    private func apagar(_ indices: IndexSet) {
        var items = rotina.sortedItems
        for i in indices { context.delete(items[i]) }
        items.remove(atOffsets: indices)
        renumerar(items)
    }

    private func renumerar(_ items: [RoutineItem]) {
        for (i, item) in items.enumerated() { item.order = i }
    }
}

/// Um exercício da rotina, como um cartão: cabeçalho com pictograma e as linhas de alvos.
private struct ItemRotinaCartao: View {
    @Bindable var item: RoutineItem
    let aoVer: () -> Void
    let aoRemover: () -> Void

    @AppStorage(Preferencias.descanso) private var descansoGeral = 90
    @State private var nota = false

    private var porTempo: Bool { item.exercise?.kind == .time }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            cabecalho
            Linha("Séries") {
                Contador(valor: $item.targetSets, limites: 1...10, nome: "Séries")
            }
            if porTempo {
                Linha("Segundos") {
                    Contador(valor: $item.targetSeconds, limites: 5...600, passo: 5, nome: "Segundos")
                }
            } else {
                repeticoes
                Linha("Aquecimento") {
                    Contador(valor: $item.warmupSets, limites: 0...5, nome: "Séries de aquecimento", zero: "Não")
                }
            }
            if let exercicio = item.exercise {
                Linha("Descanso") {
                    DescansoMenu(exercicio: exercicio, geral: descansoGeral)
                }
                if nota || !exercicio.notes.isEmpty {
                    NotaCampo(exercicio: exercicio)
                }
            }
        }
        .padding(.vertical, 8)
    }

    private var cabecalho: some View {
        HStack(spacing: 12) {
            Pictograma(exercicio: item.exercise, lado: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.exercise?.name ?? "Exercício apagado")
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                Text(resumo)
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Tema.texto2)
            }
            Spacer(minLength: 4)
            Menu {
                if item.exercise != nil {
                    Button("Ver recordes", systemImage: "chart.line.uptrend.xyaxis", action: aoVer)
                    Button("Adicionar nota", systemImage: "note.text") { nota = true }
                }
                Button("Tirar da rotina", systemImage: "trash", role: .destructive, action: aoRemover)
            } label: {
                Image(systemName: "ellipsis")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Opções de \(item.exercise?.name ?? "exercício")")
        }
    }

    /// "3 × 8–12 + 1 aquecimento"
    private var resumo: String {
        var texto = porTempo ? "\(item.targetSets) × \(item.targetSeconds) s" : "\(item.targetSets) × \(item.faixa)"
        if !porTempo && item.warmupSets > 0 {
            texto += item.warmupSets == 1 ? " + 1 aquecimento" : " + \(item.warmupSets) aquecimento"
        }
        return texto
    }

    /// Mínimo e máximo, e atalhos para os intervalos mais usados.
    private var repeticoes: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Repetições").font(.body)
            HStack(spacing: 10) {
                Contador(
                    valor: Binding(get: { item.targetReps }, set: { novo in
                        item.targetReps = novo
                        if item.targetRepsMax < novo { item.targetRepsMax = novo }
                    }),
                    limites: 1...50, nome: "Mínimo de repetições"
                )
                Text("a").font(.subheadline.weight(.semibold)).foregroundStyle(Tema.texto2)
                Contador(
                    valor: Binding(get: { item.repsMax }, set: { novo in
                        item.targetRepsMax = novo
                        if item.targetReps > novo { item.targetReps = novo }
                    }),
                    limites: 1...50, nome: "Máximo de repetições"
                )
                Spacer(minLength: 0)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Self.atalhos, id: \.self) { par in
                        let escolhido = item.targetReps == par.a && item.repsMax == par.b
                        Button(Faixa.texto(par.a, par.b)) {
                            item.targetReps = par.a
                            item.targetRepsMax = par.b
                        }
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(escolhido ? Tema.sobreDestaque : Color.primary)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 34)
                        .background(escolhido ? Color.accentColor : Tema.campo, in: Capsule())
                        .buttonStyle(.borderless)
                        .accessibilityAddTraits(escolhido ? .isSelected : [])
                    }
                }
            }
        }
    }

    private static let atalhos: [Pair] = [Pair(5, 5), Pair(3, 5), Pair(6, 8), Pair(8, 12), Pair(10, 15), Pair(15, 20)]
}

/// Um par de inteiros que se pode usar em ForEach (as tuplas não são Hashable).
private struct Pair: Hashable {
    let a: Int
    let b: Int
    init(_ a: Int, _ b: Int) { self.a = a; self.b = b }
}

/// Rótulo à esquerda, controlo à direita.
private struct Linha<Controlo: View>: View {
    let titulo: String
    @ViewBuilder let controlo: () -> Controlo

    init(_ titulo: String, @ViewBuilder controlo: @escaping () -> Controlo) {
        self.titulo = titulo
        self.controlo = controlo
    }

    var body: some View {
        HStack {
            Text(titulo)
            Spacer(minLength: 12)
            controlo()
        }
    }
}

/// − valor +, com os botões afastados e uma área de toque de 44 pt.
/// O Stepper do sistema tem os dois botões colados e o valor longe deles.
struct Contador: View {
    @Binding var valor: Int
    let limites: ClosedRange<Int>
    var passo = 1
    let nome: String
    /// Texto a mostrar quando o valor é 0 ("Não").
    var zero: String? = nil

    var body: some View {
        HStack(spacing: 0) {
            botao("minus", ativo: valor > limites.lowerBound) {
                valor = max(valor - passo, limites.lowerBound)
            }
            Text(valor == 0 && zero != nil ? zero! : "\(valor)")
                .font(.body.weight(.semibold).monospacedDigit())
                .frame(minWidth: 34)
                .contentTransition(.numericText(value: Double(valor)))
                .animation(.snappy, value: valor)
            botao("plus", ativo: valor < limites.upperBound) {
                valor = min(valor + passo, limites.upperBound)
            }
        }
        .background(Tema.campo, in: Capsule())
        .sensoryFeedback(.selection, trigger: valor)
        // Para o VoiceOver é um só controlo: desliza para cima ou para baixo.
        .accessibilityElement()
        .accessibilityLabel(nome)
        .accessibilityValue(valor == 0 && zero != nil ? zero! : "\(valor)")
        .accessibilityAdjustableAction { direcao in
            switch direcao {
            case .increment: valor = min(valor + passo, limites.upperBound)
            case .decrement: valor = max(valor - passo, limites.lowerBound)
            @unknown default: break
            }
        }
    }

    private func botao(_ simbolo: String, ativo: Bool, acao: @escaping () -> Void) -> some View {
        Button(action: acao) {
            Image(systemName: simbolo)
                .font(.footnote.weight(.bold))
                .frame(width: 40, height: 36)
                .contentShape(Rectangle())
        }
        // Dentro de uma List, sem isto um toque num botão ativava todos os botões da linha.
        .buttonStyle(.borderless)
        .foregroundStyle(ativo ? Color.primary : Tema.texto2.opacity(0.4))
        .disabled(!ativo)
        .buttonRepeatBehavior(.enabled)
    }
}

/// O descanso é do exercício (vale em todas as rotinas), não só desta linha.
private struct DescansoMenu: View {
    @Bindable var exercicio: Exercise
    let geral: Int

    var body: some View {
        Menu {
            Picker("Descanso", selection: $exercicio.restSeconds) {
                Text("Igual às Definições (\(DefinicoesView.minutos(geral)))").tag(0)
                ForEach(Array(stride(from: 30, through: 300, by: 15)), id: \.self) {
                    Text(DefinicoesView.minutos($0)).tag($0)
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text(DefinicoesView.minutos(exercicio.restSeconds > 0 ? exercicio.restSeconds : geral))
                    .monospacedDigit()
                Image(systemName: "chevron.up.chevron.down").font(.caption2.weight(.semibold))
            }
            .font(.body.weight(.semibold))
            .foregroundStyle(exercicio.restSeconds > 0 ? Color.accentColor : Color.primary)
            .padding(.horizontal, 14)
            .frame(minHeight: 36)
            .background(Tema.campo, in: Capsule())
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("Descanso")
    }
}

private struct NotaCampo: View {
    @Bindable var exercicio: Exercise

    var body: some View {
        Label {
            TextField("Nota (ex.: banco no 4)", text: $exercicio.notes, axis: .vertical)
        } icon: {
            Image(systemName: "note.text").foregroundStyle(Tema.texto2)
        }
        .font(.subheadline)
    }
}
