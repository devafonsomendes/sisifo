import SwiftUI
import SwiftData

/// Separador "Rotinas": lista, criar e apagar.
struct RotinasView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Routine.name) private var rotinas: [Routine]
    @State private var caminho: [Routine] = []

    var body: some View {
        NavigationStack(path: $caminho) {
            List {
                ForEach(rotinas) { rotina in
                    NavigationLink(value: rotina) { RotinaLinha(rotina: rotina) }
                }
                .onDelete { indices in
                    for i in indices { context.delete(rotinas[i]) }
                }
            }
            .overlay {
                if rotinas.isEmpty {
                    ContentUnavailableView(
                        "Ainda não tens rotinas",
                        systemImage: "list.bullet.rectangle",
                        description: Text("Toca em + e cria a primeira, por exemplo Push, Pull ou Pernas.")
                    )
                }
            }
            .navigationTitle("Rotinas")
            .navigationDestination(for: Routine.self) { EditarRotinaView(rotina: $0) }
            .toolbar {
                Button("Nova rotina", systemImage: "plus") {
                    let nova = Routine(name: "Nova rotina")
                    context.insert(nova)
                    // Guardar já dá à rotina um identificador definitivo antes de navegarmos para ela.
                    try? context.save()
                    caminho.append(nova)
                }
            }
        }
    }
}

/// Nome da rotina e resumo dos exercícios. Também é usada no separador "Treinar".
struct RotinaLinha: View {
    let rotina: Routine

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(rotina.name).font(.headline)
            Text(resumo)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
    }

    private var resumo: String {
        let nomes = rotina.sortedItems.compactMap { $0.exercise?.name }
        return nomes.isEmpty ? "Sem exercícios" : nomes.joined(separator: ", ")
    }
}
