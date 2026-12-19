import Foundation
import SwiftData

/// Lê o ficheiro exercicios.json e guarda os exercícios no primeiro arranque.
enum ExerciciosIniciais {
    private struct Item: Decodable {
        let name: String
        let muscleGroup: String
        let equipment: String
    }

    static func carregarSeNecessario(em context: ModelContext) throws {
        let jaExistem = try context.fetchCount(
            FetchDescriptor<Exercise>(predicate: #Predicate { !$0.isCustom })
        )
        guard jaExistem == 0 else { return }

        guard let url = Bundle.main.url(forResource: "exercicios", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        let items = try JSONDecoder().decode([Item].self, from: Data(contentsOf: url))
        for item in items {
            context.insert(Exercise(name: item.name, muscleGroup: item.muscleGroup, equipment: item.equipment))
        }
        try context.save()
    }
}

enum Catalogo {
    static let musculos = ["Peito", "Costas", "Pernas", "Ombros", "Bíceps", "Tríceps", "Core"]
    static let equipamentos = ["Barra", "Halteres", "Máquina", "Cabo", "Peso do corpo", "Outro"]
}
