import SwiftUI
import SwiftData

/// Lista de exercícios com pesquisa e filtro. Chama `aoEscolher` com o exercício tocado.
struct EscolherExercicioView: View {
    let aoEscolher: (Exercise) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Exercise.name) private var exercicios: [Exercise]
    @State private var pesquisa = ""
    @State private var musculo: String?
    @State private var aCriar = false
    @State private var aVer: Exercise?

    /// Os que fizeste nos últimos treinos, do mais recente para o mais antigo.
    @State private var recentes: [Exercise] = []

    /// Até seis, do músculo escolhido. Durante uma pesquisa saem, para não tapar os resultados.
    private var recentesVisiveis: [Exercise] {
        guard pesquisa.isEmpty else { return [] }
        return Array(recentes.filter { musculo == nil || $0.muscleGroup == musculo }.prefix(6))
    }

    private var filtrados: [Exercise] {
        exercicios.filter { ex in
            (musculo == nil || ex.muscleGroup == musculo)
                && (pesquisa.isEmpty || Sinonimos.corresponde(ex, a: pesquisa))
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if !recentesVisiveis.isEmpty {
                    Section {
                        ForEach(recentesVisiveis) { linha($0) }
                    } header: {
                        Text("Recentes").rotulo()
                    }
                }
                Section {
                    ForEach(filtrados) { linha($0) }
                } header: {
                    if !recentesVisiveis.isEmpty { Text("Todos").rotulo() }
                }
            }
            .onAppear { recentes = (try? GestorTreino.recentes(em: context)) ?? [] }
            .navigationDestination(item: $aVer) { ExercicioView(exercicio: $0) }
            .overlay {
                if filtrados.isEmpty {
                    ContentUnavailableView(
                        "Nenhum exercício encontrado",
                        systemImage: "magnifyingglass",
                        description: Text("Toca em + para criares o teu.")
                    )
                }
            }
            .listStyle(.plain)
            .fundoSobrio()
            // Os músculos sempre à vista, por cima da lista (antes estavam escondidos num menu).
            .safeAreaInset(edge: .top, spacing: 0) { filtroMusculos }
            .searchable(text: $pesquisa, prompt: "Procurar exercício ou músculo")
            .navigationTitle("Exercícios")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Criar exercício", systemImage: "plus") { aCriar = true }
                }
            }
            .sheet(isPresented: $aCriar) {
                NovoExercicioView(nomeInicial: pesquisa, musculoInicial: musculo) { escolher($0) }
            }
        }
    }

    private func linha(_ exercicio: Exercise) -> some View {
        Button {
            escolher(exercicio)
        } label: {
            HStack(spacing: 12) {
                Pictograma(exercicio: exercicio, lado: 44)
                VStack(alignment: .leading) {
                    Text(exercicio.name).foregroundStyle(Color.primary)
                    Text("\(exercicio.muscleGroup) · \(exercicio.equipment)")
                        .font(.caption)
                        .foregroundStyle(Tema.texto2)
                }
            }
        }
        .contextMenu {
            Button(exercicio.isCustom ? "Ver, editar ou apagar" : "Ver recordes e notas", systemImage: "info.circle") {
                aVer = exercicio
            }
        }
        .swipeActions(edge: .leading) {
            Button("Detalhes", systemImage: "info.circle") { aVer = exercicio }.tint(Color.accentColor)
        }
        .listRowBackground(Color.clear)
        .listRowSeparatorTint(Tema.linha)
    }

    /// Uma fila de cápsulas que desliza para o lado: Todos, Peito, Costas, Bíceps...
    private var filtroMusculos: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                capsula("Todos", ativo: musculo == nil) { musculo = nil }
                ForEach(Catalogo.musculos, id: \.self) { m in
                    capsula(m, ativo: musculo == m) { musculo = musculo == m ? nil : m }
                }
            }
            .padding(.horizontal, Tema.margem)
            .padding(.vertical, 8)
        }
        .background(Tema.fundo)
    }

    private func capsula(_ texto: String, ativo: Bool, acao: @escaping () -> Void) -> some View {
        Button(action: { withAnimation(.snappy) { acao() } }) {
            Text(texto)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .foregroundStyle(ativo ? Tema.sobreDestaque : Color.primary)
                .background(ativo ? Color.accentColor : Tema.superficie, in: Capsule())
                .overlay(Capsule().strokeBorder(ativo ? Color.clear : Tema.linha, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(ativo ? .isSelected : [])
    }

    private func escolher(_ exercicio: Exercise) {
        aoEscolher(exercicio)
        dismiss()
    }
}

private struct NovoExercicioView: View {
    let aoCriar: (Exercise) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var nome: String
    @State private var musculo: String
    @State private var equipamento = Catalogo.equipamentos[0]
    @State private var tipo = ExerciseKind.weightReps

    init(nomeInicial: String, musculoInicial: String?, aoCriar: @escaping (Exercise) -> Void) {
        self.aoCriar = aoCriar
        _nome = State(initialValue: nomeInicial)
        _musculo = State(initialValue: musculoInicial ?? Catalogo.musculos[0])
    }

    private var nomeLimpo: String { nome.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nome", text: $nome)
                Picker("Músculo", selection: $musculo) {
                    ForEach(Catalogo.musculos, id: \.self) { Text($0) }
                }
                Picker("Equipamento", selection: $equipamento) {
                    ForEach(Catalogo.equipamentos, id: \.self) { Text($0) }
                }
                Picker("Registo", selection: $tipo) {
                    ForEach(ExerciseKind.allCases) { Text($0.nome).tag($0) }
                }
            }
            .navigationTitle("Novo exercício")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        let novo = Exercise(
                            name: nomeLimpo, muscleGroup: musculo,
                            equipment: equipamento, isCustom: true, kind: tipo
                        )
                        context.insert(novo)
                        dismiss()
                        aoCriar(novo)
                    }
                    .disabled(nomeLimpo.isEmpty)
                }
            }
        }
    }
}
