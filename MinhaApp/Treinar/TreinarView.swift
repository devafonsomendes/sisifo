import SwiftUI
import SwiftData

/// Separador "Treinar": continuar o treino aberto ou começar um novo.
struct TreinarView: View {
    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<Workout> { $0.endedAt == nil }, sort: \Workout.startedAt, order: .reverse)
    private var abertos: [Workout]
    @Query(sort: \Routine.name) private var rotinas: [Routine]

    @AppStorage(Preferencias.unidade) private var unidade = UnidadePeso.kg
    @AppStorage(Preferencias.descanso) private var descanso = 90

    @State private var caminho: [Workout] = []
    @State private var erro: String?

    var body: some View {
        NavigationStack(path: $caminho) {
            List {
                if let aberto = abertos.first {
                    Section("A decorrer") {
                        Button { caminho = [aberto] } label: {
                            Label("Continuar: \(aberto.title)", systemImage: "play.fill")
                                .font(.headline)
                                .frame(minHeight: 44)
                        }
                    }
                } else {
                    Section {
                        Button { iniciar(nil) } label: {
                            Label("Começar treino vazio", systemImage: "plus")
                                .font(.headline)
                                .frame(minHeight: 44)
                        }
                    }
                    Section("Começar a partir de uma rotina") {
                        if rotinas.isEmpty {
                            Text("Cria uma no separador Rotinas.").foregroundStyle(.secondary)
                        }
                        ForEach(rotinas) { rotina in
                            Button { iniciar(rotina) } label: { RotinaLinha(rotina: rotina) }
                                .tint(.primary)
                                .disabled(rotina.sortedItems.isEmpty)
                        }
                    }
                }
            }
            .navigationTitle("Treinar")
            .navigationDestination(for: Workout.self) { TreinoAtivoView(treino: $0) }
            .toolbar {
                Menu("Definições", systemImage: "gearshape") {
                    Picker("Unidade de peso", selection: $unidade) {
                        ForEach(UnidadePeso.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.menu)
                    Picker("Descanso", selection: $descanso) {
                        ForEach([30, 60, 90, 120, 180], id: \.self) { Text("\($0) segundos").tag($0) }
                    }
                    .pickerStyle(.menu)
                }
            }
            .alert("Não foi possível começar o treino", isPresented: .constant(erro != nil)) {
                Button("OK") { erro = nil }
            } message: {
                Text(erro ?? "")
            }
        }
    }

    private func iniciar(_ rotina: Routine?) {
        do {
            caminho = [try GestorTreino(context: context).iniciar(rotina: rotina)]
        } catch {
            erro = error.localizedDescription
        }
    }
}
