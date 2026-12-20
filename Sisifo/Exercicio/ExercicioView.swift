import SwiftUI
import SwiftData
import Charts

/// Tudo sobre um exercício: recordes, gráfico da evolução, histórico, notas e
/// descanso próprio. Os exercícios criados por ti também se editam e apagam aqui.
struct ExercicioView: View {
    @Bindable var exercicio: Exercise
    /// Aberto numa folha (durante o treino, no histórico): precisa de um botão para fechar.
    var emFolha = false

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Preferencias.unidade) private var unidade = UnidadePeso.kg
    @AppStorage(Preferencias.descanso) private var descansoGeral = 90
    @State private var aApagar = false
    @State private var erro: String?

    /// As séries feitas (sem aquecimento) em treinos terminados, da mais recente para a mais antiga.
    private var series: [WorkoutSet] {
        (exercicio.workoutSets ?? [])
            .filter { $0.isDone && !$0.isWarmup && $0.workout?.endedAt != nil }
            .sorted { ($0.workout?.startedAt ?? .distantPast, -$0.order) > ($1.workout?.startedAt ?? .distantPast, -$1.order) }
    }

    private var simples: [Recordes.Serie] {
        series.map {
            Recordes.Serie(data: $0.workout?.startedAt ?? .distantPast, pesoKg: $0.weightKg,
                           reps: $0.reps, segundos: $0.durationSeconds)
        }
    }

    var body: some View {
        let lista = simples
        let resumo = Recordes.resumo(lista)
        let pontos = Recordes.evolucao(lista)
        List {
            Section {
                HStack(spacing: 16) {
                    Pictograma(exercicio: exercicio, lado: 88)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(exercicio.muscleGroup) · \(exercicio.equipment)").rotulo()
                        Text(exercicio.name).font(.title2.weight(.bold))
                    }
                }
                .listRowBackground(Color.clear)
            }

            if lista.isEmpty {
                Section {
                    Text("Ainda não fizeste este exercício. Os recordes e o gráfico aparecem depois do primeiro treino.")
                        .foregroundStyle(Tema.texto2)
                }
            } else {
                Section("Recordes") { recordes(resumo) }
                if pontos.count >= 2 {
                    Section {
                        grafico(pontos)
                    } header: {
                        Text(exercicio.kind == .time ? "Segundos por treino" : resumo.melhor1RM != nil ? "1RM estimado por treino" : "Repetições por treino")
                    } footer: {
                        if resumo.melhor1RM != nil {
                            Text("O 1RM estimado é o peso que, em teoria, levantavas uma vez. Usa a fórmula de Epley e é uma aproximação.")
                        }
                    }
                }
                Section("Histórico") { historico }
            }

            Section {
                TextField("Ex.: banco no 4, pega neutra", text: $exercicio.notes, axis: .vertical)
                Picker("Descanso", selection: $exercicio.restSeconds) {
                    Text("Igual às Definições (\(DefinicoesView.minutos(descansoGeral)))").tag(0)
                    ForEach(Array(stride(from: 30, through: 300, by: 15)), id: \.self) {
                        Text(DefinicoesView.minutos($0)).tag($0)
                    }
                }
            } header: {
                Text("Notas e descanso")
            } footer: {
                Text("As notas aparecem por baixo do nome durante o treino.")
            }

            if exercicio.isCustom {
                Section("Criado por ti") {
                    TextField("Nome", text: $exercicio.name)
                    Picker("Músculo", selection: $exercicio.muscleGroup) {
                        ForEach(Catalogo.musculos, id: \.self) { Text($0) }
                    }
                    Picker("Equipamento", selection: $exercicio.equipment) {
                        ForEach(Catalogo.equipamentos, id: \.self) { Text($0) }
                    }
                    Button("Apagar exercício", role: .destructive) { aApagar = true }
                }
            }
        }
        .fundoSobrio()
        .tint(Color.accentColor)
        .navigationTitle(exercicio.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if emFolha {
                ToolbarItem(placement: .confirmationAction) { Button("OK") { dismiss() } }
            }
        }
        .onDisappear { try? context.save() }
        .confirmationDialog("Apagar \(exercicio.name)?", isPresented: $aApagar, titleVisibility: .visible) {
            Button("Apagar", role: .destructive) { apagar() }
        } message: {
            Text("Sai das rotinas. Os treinos antigos continuam com o nome dele.")
        }
        .alertaErro($erro)
    }

    @ViewBuilder
    private func recordes(_ r: Recordes.Resumo) -> some View {
        if let s = r.pesoMaximo {
            LabeledContent("Peso máximo", value: "\(unidade.texto(s.pesoKg)) × \(s.reps)")
        }
        if let rm = r.melhor1RM {
            LabeledContent("1RM estimado", value: unidade.texto((rm * 2).rounded() / 2))
        }
        if let s = r.melhorVolume {
            LabeledContent("Melhor série", value: unidade.volume(s.pesoKg * Double(s.reps)))
        }
        if let t = r.maisTempo {
            LabeledContent("Mais tempo", value: "\(t) s")
        }
        LabeledContent("Treinos com este exercício", value: "\(r.treinos)")
    }

    private func grafico(_ pontos: [Recordes.Ponto]) -> some View {
        let emPeso = exercicio.kind != .time && Recordes.resumo(simples).melhor1RM != nil
        return Chart(pontos) { p in
            let y = emPeso ? unidade.deKg(p.valor) : p.valor
            LineMark(x: .value("Data", p.data), y: .value("Valor", y))
                .foregroundStyle(Color.accentColor)
                .interpolationMethod(.monotone)
            PointMark(x: .value("Data", p.data), y: .value("Valor", y))
                .foregroundStyle(Color.accentColor)
                .symbolSize(30)
        }
        .chartYScale(domain: .automatic(includesZero: false))
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) {
                AxisGridLine()
                AxisValueLabel(format: .dateTime.day().month(.abbreviated))
            }
        }
        .frame(height: 180)
        .padding(.vertical, 8)
        .accessibilityLabel("Gráfico da evolução, \(pontos.count) treinos")
    }

    /// As séries agrupadas por treino, do mais recente para o mais antigo (só os últimos 20).
    private var historico: some View {
        let porTreino = Dictionary(grouping: series) { $0.workout?.startedAt ?? .distantPast }
            .sorted { $0.key > $1.key }
            .prefix(20)
        return ForEach(Array(porTreino), id: \.key) { data, doDia in
            VStack(alignment: .leading, spacing: 4) {
                Text(data.formatted(date: .abbreviated, time: .omitted)).font(.subheadline.weight(.semibold))
                Text(doDia.sorted { $0.order < $1.order }.map(descricao).joined(separator: " · "))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Tema.texto2)
            }
        }
    }

    private func descricao(_ s: WorkoutSet) -> String {
        if exercicio.kind == .time { return "\(s.durationSeconds) s" }
        return s.weightKg > 0 ? "\(unidade.numero(s.weightKg))×\(s.reps)" : "\(s.reps)"
    }

    private func apagar() {
        // As séries antigas guardam uma cópia do nome; a ligação passa a nil (.nullify).
        for serie in exercicio.workoutSets ?? [] where serie.exerciseName.isEmpty {
            serie.exerciseName = exercicio.name
        }
        context.delete(exercicio)
        do {
            try context.save()
            dismiss()
        } catch {
            context.rollback()
            erro = error.localizedDescription
        }
    }
}
