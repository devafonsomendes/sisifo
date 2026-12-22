import SwiftUI
import SwiftData

/// Separador "Histórico": treinos terminados, do mais recente para o mais antigo.
struct HistoricoView: View {
    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<Workout> { $0.endedAt != nil }, sort: \Workout.startedAt, order: .reverse)
    private var treinos: [Workout]
    @AppStorage(Preferencias.unidade) private var unidade = UnidadePeso.kg
    @State private var aApagar: Workout?

    /// Treinos agrupados pelo primeiro dia do mês em que aconteceram.
    private var meses: [(mes: Date, treinos: [Workout])] {
        let calendario = Calendar.current
        return Dictionary(grouping: treinos) {
            calendario.dateInterval(of: .month, for: $0.startedAt)?.start ?? $0.startedAt
        }
        .map { (mes: $0.key, treinos: $0.value) }
        .sorted { $0.mes > $1.mes }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(meses, id: \.mes) { grupo in
                    Section {
                        ForEach(grupo.treinos) { treino in
                            NavigationLink(value: treino) { LinhaTreino(treino: treino, unidade: unidade) }
                                .swipeActions(allowsFullSwipe: false) {
                                    Button("Apagar", role: .destructive) { aApagar = treino }
                                }
                                .listRowBackground(Color.clear)
                                .listRowSeparatorTint(Tema.linha)
                        }
                    } header: {
                        Text(grupo.mes.formatted(.dateTime.month(.wide).year())).rotulo()
                    }
                }
            }
            .overlay {
                if treinos.isEmpty {
                    ContentUnavailableView(
                        "Sem treinos",
                        systemImage: "clock",
                        description: Text("Os treinos que terminares aparecem aqui.")
                    )
                }
            }
            .listStyle(.plain)
            .fundoSobrio()
            .navigationTitle("Histórico")
            .navigationDestination(for: Workout.self) { DetalheTreinoView(treino: $0) }
            .confirmarApagarTreino($aApagar)
        }
    }

}

/// Uma linha de treino: dia do mês em grande à esquerda, como numa agenda; volume à direita.
/// Usada no Histórico e nos últimos treinos do separador Treinar.
struct LinhaTreino: View {
    let treino: Workout
    let unidade: UnidadePeso

    var body: some View {
        HStack(spacing: 14) {
            VStack(spacing: 0) {
                Text(treino.startedAt.formatted(.dateTime.day()))
                    .font(.title2.weight(.bold).monospacedDigit())
                // Em pt-PT a abreviatura do sábado e do domingo é a palavra inteira
                // ("sábado"), que não cabe na coluna: ficam sempre três letras.
                Text(String(treino.startedAt.formatted(.dateTime.weekday(.abbreviated)).prefix(3)))
                    .rotulo()
                    .lineLimit(1)
            }
            .frame(width: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(treino.title).font(.headline)
                Text("\(treino.doneSets.count == 1 ? "1 série" : "\(treino.doneSets.count) séries") · \(treino.startedAt.formatted(date: .omitted, time: .shortened))")
                    .font(.subheadline)
                    .foregroundStyle(Tema.texto2)
            }
            Spacer(minLength: 8)
            Text(unidade.volume(treino.volumeKg))
                .font(.subheadline.weight(.semibold).monospacedDigit())
        }
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// Pergunta antes de apagar um treino do histórico. Apagar não tem volta.
    func confirmarApagarTreino(_ treino: Binding<Workout?>, depois: @escaping () -> Void = {}) -> some View {
        modifier(ConfirmarApagarTreino(treino: treino, depois: depois))
    }
}

extension View {
    /// Pergunta antes de apagar uma série já feita, no treino e no histórico.
    func confirmarApagarSerie(_ serie: Binding<WorkoutSet?>, apagar: @escaping (WorkoutSet) -> Void) -> some View {
        confirmationDialog(
            "Apagar esta série?",
            isPresented: Binding(get: { serie.wrappedValue != nil }, set: { if !$0 { serie.wrappedValue = nil } }),
            titleVisibility: .visible, presenting: serie.wrappedValue
        ) { s in
            Button("Apagar série", role: .destructive) { apagar(s) }
        } message: { s in
            Text("Já a fizeste (\(s.exercise?.name ?? s.exerciseName)). Não há forma de a recuperar.")
        }
    }
}

private struct ConfirmarApagarTreino: ViewModifier {
    @Binding var treino: Workout?
    let depois: () -> Void
    @Environment(\.modelContext) private var context

    func body(content: Content) -> some View {
        content.confirmationDialog(
            "Apagar este treino?",
            isPresented: Binding(get: { treino != nil }, set: { if !$0 { treino = nil } }),
            titleVisibility: .visible, presenting: treino
        ) { t in
            Button("Apagar treino", role: .destructive) {
                context.delete(t)
                try? context.save()
                depois()
            }
        } message: { t in
            Text("\(t.title), \(t.startedAt.formatted(date: .abbreviated, time: .omitted)). Os recordes deste treino também desaparecem, e não há forma de o recuperar.")
        }
    }
}

/// Todas as séries feitas num treino. Com Editar, corriges pesos, repetições e a data.
struct DetalheTreinoView: View {
    @Bindable var treino: Workout
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Preferencias.unidade) private var unidade = UnidadePeso.kg
    @State private var aEditar = false
    @State private var aApagar: Workout?
    @State private var aVer: Exercise?
    @State private var serieAApagar: WorkoutSet?

    var body: some View {
        List {
            Section {
                if aEditar {
                    DatePicker("Início", selection: Binding(
                        get: { treino.startedAt }, set: { treino.mudarInicio(para: $0) }
                    ), in: ...treino.inicioMaximo)
                } else {
                    LabeledContent("Data", value: treino.startedAt.formatted(date: .long, time: .shortened))
                }
                if let fim = treino.endedAt {
                    LabeledContent("Duração", value: duracao(ate: fim))
                }
                LabeledContent("Volume", value: unidade.volume(treino.volumeKg))
            }
            ForEach(treino.groups) { grupo in
                Section {
                    let numeros = TreinoAtivoView.numeros(grupo.sets)
                    ForEach(Array(grupo.sets.enumerated()), id: \.element.id) { i, serie in
                        if aEditar {
                            SerieEditavel(serie: serie, rotulo: numeros[i], porTempo: grupo.isTimed, unidade: unidade)
                                .swipeActions(allowsFullSwipe: false) {
                                    Button("Apagar") { serieAApagar = serie }.tint(.red)
                                }
                        } else {
                            LabeledContent(serie.isWarmup ? "Aquecimento" : "Série \(numeros[i])",
                                           value: descricao(serie, porTempo: grupo.isTimed))
                        }
                    }
                } header: {
                    HStack {
                        Text(grupo.name)
                        Spacer()
                        if let ex = grupo.exercise, !aEditar {
                            Button("Recordes") { aVer = ex }.font(.caption.weight(.semibold)).textCase(nil)
                        }
                    }
                }
            }
            if aEditar {
                Section {
                    Button("Apagar treino", role: .destructive) { aApagar = treino }
                }
            }
        }
        .fundoSobrio()
        .tint(Color.accentColor)
        .navigationTitle(treino.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button(aEditar ? "OK" : "Editar") {
                if aEditar { try? context.save() }
                withAnimation { aEditar.toggle() }
            }
        }
        .sheet(item: $aVer) { ex in NavigationStack { ExercicioView(exercicio: ex, emFolha: true) } }
        .confirmarApagarTreino($aApagar) { dismiss() }
        .confirmarApagarSerie($serieAApagar) {
            context.delete($0)
            try? context.save()
        }
        .onDisappear { if context.hasChanges { try? context.save() } }
    }

    /// Ex.: "60 kg × 10", "12 reps" ou "45 s". O peso só aparece se existir.
    private func descricao(_ serie: WorkoutSet, porTempo: Bool) -> String {
        let feito = porTempo ? "\(serie.durationSeconds) s" : "\(serie.reps)"
        if serie.weightKg > 0 { return "\(unidade.texto(serie.weightKg)) × \(feito)" }
        return porTempo ? feito : "\(feito) reps"
    }

    private func duracao(ate fim: Date) -> String {
        Duration.seconds(fim.timeIntervalSince(treino.startedAt))
            .formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }
}

/// Uma série de um treino antigo, com peso e repetições editáveis.
private struct SerieEditavel: View {
    @Bindable var serie: WorkoutSet
    let rotulo: String
    let porTempo: Bool
    let unidade: UnidadePeso

    var body: some View {
        HStack(spacing: 10) {
            Text(serie.isWarmup ? "A" : rotulo)
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(Tema.texto2)
                .frame(width: 24)
            TextField("Peso", value: Binding(get: { unidade.deKg(serie.weightKg) }, set: { serie.weightKg = unidade.paraKg($0) }),
                      format: .number.precision(.fractionLength(0...2)))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 90)
            Text(unidade.rawValue).foregroundStyle(Tema.texto2)
            Text("×").foregroundStyle(Tema.texto2)
            if porTempo {
                TextField("s", value: $serie.durationSeconds, format: .number).keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                Text("s").foregroundStyle(Tema.texto2)
            } else {
                TextField("reps", value: $serie.reps, format: .number).keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
            }
            // Chama = série de aquecimento (não conta para volume nem recordes).
            Button { serie.isWarmup.toggle() } label: {
                Image(systemName: serie.isWarmup ? "flame.fill" : "flame")
                    .foregroundStyle(serie.isWarmup ? Tema.recorde : Tema.texto2)
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(serie.isWarmup ? "Série de aquecimento" : "Marcar como aquecimento")
        }
        .font(.body.monospacedDigit())
    }
}
