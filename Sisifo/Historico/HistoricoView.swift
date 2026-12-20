import SwiftUI
import SwiftData

/// Separador "Histórico": treinos terminados, do mais recente para o mais antigo.
struct HistoricoView: View {
    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<Workout> { $0.endedAt != nil }, sort: \Workout.startedAt, order: .reverse)
    private var treinos: [Workout]
    @AppStorage(Preferencias.unidade) private var unidade = UnidadePeso.kg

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
                                    Button("Apagar", role: .destructive) { context.delete(treino) }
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
                Text(treino.startedAt.formatted(.dateTime.weekday(.abbreviated)))
                    .rotulo()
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

/// Todas as séries feitas num treino.
struct DetalheTreinoView: View {
    let treino: Workout
    @AppStorage(Preferencias.unidade) private var unidade = UnidadePeso.kg

    var body: some View {
        List {
            Section {
                LabeledContent("Data", value: treino.startedAt.formatted(date: .long, time: .shortened))
                if let fim = treino.endedAt {
                    LabeledContent("Duração", value: duracao(ate: fim))
                }
                LabeledContent("Volume", value: unidade.volume(treino.volumeKg))
            }
            ForEach(treino.groups) { grupo in
                Section(grupo.name) {
                    ForEach(Array(grupo.sets.enumerated()), id: \.element.id) { i, serie in
                        LabeledContent("Série \(i + 1)", value: descricao(serie, porTempo: grupo.isTimed))
                    }
                }
            }
        }
        .fundoSobrio()
        .navigationTitle(treino.title)
        .navigationBarTitleDisplayMode(.inline)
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
