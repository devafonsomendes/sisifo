import SwiftUI
import SwiftData

/// Separador "Rotinas": lista, criar e apagar.
struct RotinasView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Routine.name) private var rotinas: [Routine]
    @State private var caminho: [Routine] = []
    @State private var erro: String?
    @State private var aApagar: Routine?

    var body: some View {
        NavigationStack(path: $caminho) {
            List {
                ForEach(rotinas) { rotina in
                    NavigationLink(value: rotina) { RotinaLinha(rotina: rotina) }
                        .listRowBackground(Color.clear)
                        .listRowSeparatorTint(Tema.linha)
                }
                .onDelete { indices in
                    aApagar = indices.first.map { rotinas[$0] }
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
            .listStyle(.plain)
            .fundoSobrio()
            .navigationTitle("Rotinas")
            .alertaErro($erro)
            .confirmationDialog(
                "Apagar a rotina \(aApagar?.name ?? "")?",
                isPresented: Binding(get: { aApagar != nil }, set: { if !$0 { aApagar = nil } }),
                titleVisibility: .visible, presenting: aApagar
            ) { rotina in
                Button("Apagar rotina", role: .destructive) {
                    context.delete(rotina)
                    try? context.save()
                }
            } message: { _ in
                Text("Os treinos que já fizeste com ela ficam no histórico.")
            }
            .navigationDestination(for: Routine.self) { EditarRotinaView(rotina: $0) }
            .toolbar {
                Button("Nova rotina", systemImage: "plus") {
                    let nova = Routine(name: "")
                    context.insert(nova)
                    // Guardar já dá à rotina um identificador definitivo antes de navegarmos para ela.
                    do {
                        try context.save()
                        caminho.append(nova)
                    } catch {
                        context.rollback()
                        self.erro = error.localizedDescription
                    }
                }
            }
        }
    }
}

/// Nome da rotina e resumo dos exercícios. Também é usada no separador "Treinar".
struct RotinaLinha: View {
    let rotina: Routine

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(rotina.name).font(.headline)
                Text(resumo)
                    .font(.subheadline)
                    .foregroundStyle(Tema.texto2)
                    .lineLimit(2)
            }
            Spacer(minLength: 8)
            // Os pictogramas dos três primeiros exercícios, sobrepostos.
            HStack(spacing: -10) {
                ForEach(rotina.sortedItems.prefix(3)) { item in
                    Pictograma(exercicio: item.exercise, lado: 34)
                }
            }
        }
    }

    private var resumo: String {
        let nomes = rotina.sortedItems.compactMap { $0.exercise?.name }
        return nomes.isEmpty ? "Sem exercícios" : nomes.joined(separator: ", ")
    }
}
