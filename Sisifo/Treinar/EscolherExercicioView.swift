import SwiftUI
import SwiftData

/// Lista de exercícios com pesquisa e filtro. Chama `aoEscolher` com o exercício tocado.
struct EscolherExercicioView: View {
    let aoEscolher: (Exercise) -> Void

    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Exercise.name) private var exercicios: [Exercise]
    @State private var pesquisa = ""
    @State private var musculo: String?
    @State private var aCriar = false
    @State private var aVer: Exercise?

    private var filtrados: [Exercise] {
        exercicios.filter { ex in
            (musculo == nil || ex.muscleGroup == musculo)
                && (pesquisa.isEmpty || Sinonimos.corresponde(ex, a: pesquisa))
        }
    }

    var body: some View {
        NavigationStack {
            List(filtrados) { exercicio in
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
            .searchable(text: $pesquisa, prompt: "Procurar exercício")
            .navigationTitle("Exercícios")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItemGroup(placement: .primaryAction) {
                    Menu {
                        Picker("Músculo", selection: $musculo) {
                            Text("Todos").tag(String?.none)
                            ForEach(Catalogo.musculos, id: \.self) { Text($0).tag(String?.some($0)) }
                        }
                    } label: {
                        Label(
                            "Filtrar",
                            systemImage: musculo == nil
                                ? "line.3.horizontal.decrease.circle"
                                : "line.3.horizontal.decrease.circle.fill"
                        )
                    }
                    Button("Criar exercício", systemImage: "plus") { aCriar = true }
                }
            }
            .sheet(isPresented: $aCriar) {
                NovoExercicioView(nomeInicial: pesquisa, musculoInicial: musculo) { escolher($0) }
            }
        }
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
