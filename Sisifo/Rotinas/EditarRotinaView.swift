import SwiftUI
import SwiftData

/// Nome, exercícios, ordem, séries e repetições alvo de uma rotina.
struct EditarRotinaView: View {
    // @Bindable permite ligar campos do ecrã ($rotina.name) diretamente ao modelo.
    @Bindable var rotina: Routine

    @Environment(\.modelContext) private var context
    @State private var aEscolher = false

    var body: some View {
        List {
            Section("Nome") {
                TextField("Ex.: Push, Pull, Pernas", text: $rotina.name)
            }
            Section("Exercícios") {
                ForEach(rotina.sortedItems) { ItemRotinaLinha(item: $0) }
                    .onMove(perform: mover)
                    .onDelete(perform: apagar)
                Button("Adicionar exercício", systemImage: "plus") { aEscolher = true }
            }
        }
        .fundoSobrio()
        .navigationTitle(rotina.name.isEmpty ? "Rotina" : rotina.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { EditButton() }
        .sheet(isPresented: $aEscolher) {
            EscolherExercicioView { adicionar($0) }
        }
        .onDisappear {
            if rotina.name.trimmingCharacters(in: .whitespaces).isEmpty { rotina.name = "Sem nome" }
        }
    }

    private func adicionar(_ exercicio: Exercise) {
        let ordem = (rotina.sortedItems.last?.order ?? -1) + 1
        let item = RoutineItem(order: ordem, exercise: exercicio)
        context.insert(item)
        item.routine = rotina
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

/// Um exercício da rotina, com os alvos: segundos se for de tempo, repetições se não.
private struct ItemRotinaLinha: View {
    @Bindable var item: RoutineItem

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Pictograma(exercicio: item.exercise, lado: 40)
                Text(item.exercise?.name ?? "Exercício apagado").font(.headline)
            }
            Stepper("Séries: \(item.targetSets)", value: $item.targetSets, in: 1...10)
            if item.exercise?.kind == .time {
                Stepper("Segundos: \(item.targetSeconds)", value: $item.targetSeconds, in: 5...600, step: 5)
            } else {
                Stepper("Repetições: \(item.targetReps)", value: $item.targetReps, in: 1...50)
            }
        }
    }
}
