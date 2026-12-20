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
            ToolbarItem(placement: .topBarTrailing) { EditButton() }
            // O teclado numérico não tem tecla Enter: este botão fecha-o.
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("OK") {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
                .fontWeight(.semibold)
            }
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
                CaixaNumero(valor: $item.targetSets, limites: 1...20, nome: "Séries")
            }
            if porTempo {
                Linha("Segundos") {
                    CaixaNumero(valor: $item.targetSeconds, limites: 1...999, nome: "Segundos")
                }
            } else {
                repeticoes
                Linha("Aquecimento") {
                    CaixaNumero(valor: $item.warmupSets, limites: 0...10, nome: "Séries de aquecimento")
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

    /// Duas caixas: o mínimo e o máximo do intervalo.
    ///
    /// Enquanto escreves, o máximo pode ficar abaixo do mínimo (por exemplo, a meio de
    /// passar de 8 para 12). Aparece um aviso, e ao saíres da caixa o outro valor
    /// acerta-se: a caixa onde acabaste de escrever é a que manda.
    private var repeticoes: some View {
        VStack(alignment: .trailing, spacing: 6) {
            Linha("Repetições") {
                HStack(spacing: 8) {
                    CaixaNumero(valor: $item.targetReps, limites: 1...100, nome: "Mínimo de repetições") {
                        if item.targetRepsMax < item.targetReps { item.targetRepsMax = item.targetReps }
                    }
                    Text("a").font(.subheadline.weight(.semibold)).foregroundStyle(Tema.texto2)
                    CaixaNumero(valor: $item.targetRepsMax, limites: 1...100, nome: "Máximo de repetições") {
                        if item.targetReps > item.targetRepsMax { item.targetReps = item.targetRepsMax }
                    }
                }
            }
            if item.targetRepsMax < item.targetReps {
                Text("O máximo tem de ser igual ou maior que o mínimo.")
                    .font(.footnote)
                    .foregroundStyle(.red)
            } else {
                Text(item.targetReps == item.targetRepsMax
                     ? "Sobe o peso quando fizeres \(item.targetReps) em todas as séries."
                     : "Sobe o peso quando chegares a \(item.targetRepsMax) em todas as séries.")
                    .font(.footnote)
                    .foregroundStyle(Tema.texto2)
            }
        }
    }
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

/// Uma caixa para escrever um número, com o teclado numérico.
///
/// Ao tocar, a caixa fica vazia (o valor antigo fica a cinzento por trás), para não
/// teres de apagar antes de escrever. Se saíres sem escrever nada, fica o que estava;
/// se escreveres um número fora dos limites, fica o limite mais próximo.
struct CaixaNumero: View {
    @Binding var valor: Int
    let limites: ClosedRange<Int>
    let nome: String
    /// Corre quando sais da caixa, depois de o valor estar acertado.
    var aoSair: () -> Void = {}

    @State private var texto = ""
    @FocusState private var focado: Bool

    var body: some View {
        TextField("", text: $texto, prompt: Text("\(valor)"))
            .keyboardType(.numberPad)
            .multilineTextAlignment(.center)
            .font(.body.weight(.semibold).monospacedDigit())
            .frame(width: 64, height: 40)
            .background(Tema.campo, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(focado ? Color.accentColor : .clear, lineWidth: 1.5)
            }
            .focused($focado)
            .accessibilityLabel(nome)
            .onAppear { texto = "\(valor)" }
            .onChange(of: focado) { _, agora in
                if agora {
                    texto = ""
                } else {
                    if let n = Int(texto) { valor = min(max(n, limites.lowerBound), limites.upperBound) }
                    texto = "\(valor)"
                    aoSair()
                }
            }
            .onChange(of: texto) { _, novo in
                // Só algarismos, no máximo três. Os valores válidos entram logo,
                // para o resumo do cartão acompanhar o que escreves.
                let limpo = String(novo.filter(\.isNumber).prefix(3))
                if limpo != novo { texto = limpo; return }
                if let n = Int(limpo), limites.contains(n) { valor = n }
            }
            .onChange(of: valor) { _, novo in if !focado { texto = "\(novo)" } }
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
